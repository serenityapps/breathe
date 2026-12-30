import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

import '../../../testing/fakes/fake_dependencies.dart';

/// BRE-10 with a fake clock and store: PLATFORM §7.5 seen through breathe's
/// idle rule (Home on top, no tap for 2 s, no session or sheet over it) and
/// slot (below Start). breathe.md §5: never while a session runs, is
/// paused, stopped or shows its end state.
void main() {
  final card = find.byType(SupportCard);
  final cardAnywhere = find.byType(SupportCard, skipOffstage: false);
  late FakeSupporterStore store;

  setUp(() => store = FakeSupporterStore());

  /// The app over prefs that are eligible today (10 minutes, three
  /// sessions on two days, installed yesterday), without a lead-in.
  Future<AppDependencies> eligibleApp(
    WidgetTester tester, {
    FakeClock? clock,
  }) async {
    final c = clock ?? FakeClock(start: DateTime(2026, 6, 15, 12));
    final d = fakeDependencies(
      clock: c,
      store: store,
      prefs: await eligiblePrefs(c),
    );
    await d.settings.save(const BreatheSettings(leadIn: false));
    await tester.pumpWidget(
      BreatheApp(locale: const Locale('en'), dependencies: d),
    );
    await tester.pumpAndSettle();
    return d;
  }

  FakeClock clockOf(AppDependencies d) => d.clock as FakeClock;

  /// Moves the fake clock by [by] and pumps frames (a running session's
  /// guide never settles).
  Future<void> elapse(
    WidgetTester tester,
    AppDependencies d,
    Duration by,
  ) async {
    clockOf(d).elapse(by);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
  }

  /// Lets a route transition finish (frames, not the fake clock).
  Future<void> transition(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('shows on the 3rd session, 2nd day, 10+ min of use, once Home '
      'is idle 2 s; below Start, with the price, "once", Rate and No '
      'thanks', (tester) async {
    late AppDependencies d;
    Widget compose(TestLaunch launch) {
      d = AppDependencies.create(
        prefs: Prefs(appKey: appKey, stores: launch.stores),
        clock: launch.clock,
        store: store,
        launcher: SafeLauncher(port: FakeUrlLauncherPort()),
        clipboard: FakeClipboardService(),
        haptics: FakeHaptics(),
        screenAwake: FakeScreenAwake(),
        audio: FakeAudioEngineFactory(clock: launch.clock),
        audible: FakeAudibleSession(),
        ids: SeededIdGenerator(),
      );
      final usage = d.usage;
      launch.onDispose(usage.stop);
      unawaited(usage.start());
      return BreatheApp(locale: const Locale('en'), dependencies: d);
    }

    final clock = (await launchApp(
      tester,
      compose,
      clock: FakeClock(start: DateTime(2026, 6, 15, 12)),
    )).clock;
    await tester.pumpAndSettle();
    clock.elapse(const Duration(minutes: 6));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing, reason: 'install day, 1st session');
    await relaunch(tester, advance: const Duration(days: 1));
    await tester.pumpAndSettle();
    clock.elapse(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing, reason: '2nd session');
    await relaunch(tester);
    await tester.pumpAndSettle();
    expect(d.supportPolicy.usage, const Duration(minutes: 11));
    expect(d.supportPolicy.sessions, 3);
    expect(d.supportPolicy.days, 2);
    expect(cardAnywhere, findsNothing, reason: 'Home shown under 2 s ago');

    clock.elapse(const Duration(milliseconds: 1999));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
    clock.elapse(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
    await tester.ensureVisible(cardAnywhere);
    await tester.pumpAndSettle();
    expect(find.text('Support this app'), findsOneWidget);
    expect(find.text(r'Support · US$ 2.99 once'), findsOneWidget);
    expect(find.text('Rate on Google Play'), findsOneWidget);
    expect(find.text('No thanks'), findsOneWidget);
    expect(
      tester.getTopLeft(card).dy,
      greaterThan(tester.getBottomLeft(find.text('Start')).dy),
    );
    await expectAccessible(tester);

    await tester.ensureVisible(find.text('No thanks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No thanks'));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
    expect(d.supportPolicy.choice, SupportChoice.declined);
  });

  testWidgets('a tap on Home starts the 2 s again', (tester) async {
    final d = await eligibleApp(tester);
    await elapse(tester, d, const Duration(milliseconds: 1500));
    await tester.tap(find.text('Resonant'));
    await tester.pumpAndSettle();
    await elapse(tester, d, const Duration(milliseconds: 1500));
    expect(cardAnywhere, findsNothing);
    await elapse(tester, d, const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
  });

  testWidgets('never while a session runs, is paused, stopped or shows its '
      'end state; after Close, once Home is idle again', (tester) async {
    final d = await eligibleApp(tester);
    await tester.tap(find.text('Start'));
    await transition(tester);

    await elapse(tester, d, const Duration(seconds: 30));
    expect(cardAnywhere, findsNothing, reason: 'running');

    await tester.tap(find.bySemanticsLabel('Pause').last);
    await tester.pump();
    await elapse(tester, d, const Duration(seconds: 30));
    expect(cardAnywhere, findsNothing, reason: 'paused');
    await tester.tap(find.bySemanticsLabel('Resume').last);
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump();
    await elapse(tester, d, const Duration(seconds: 3));
    expect(find.text('Undo'), findsOneWidget);
    expect(cardAnywhere, findsNothing, reason: 'stopped, Undo showing');

    await tester.tap(find.text('Again'));
    await tester.pump();
    await elapse(tester, d, const Duration(minutes: 4));
    await elapse(tester, d, const Duration(seconds: 30));
    expect(find.text('Done · 3:56 · 15 cycles'), findsOneWidget);
    expect(cardAnywhere, findsNothing, reason: 'end state');
    expect(d.supportPolicy.shown, isFalse);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await elapse(tester, d, const Duration(milliseconds: 1999));
    expect(cardAnywhere, findsNothing);
    await elapse(tester, d, const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
  });

  testWidgets('never while the editor or the custom list covers Home', (
    tester,
  ) async {
    final d = await eligibleApp(tester);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('New pattern'), findsOneWidget);
    await elapse(tester, d, const Duration(minutes: 1));
    expect(cardAnywhere, findsNothing, reason: 'editor open');
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Your patterns'), findsOneWidget);
    await elapse(tester, d, const Duration(minutes: 1));
    expect(cardAnywhere, findsNothing, reason: 'custom list open');
    expect(d.supportPolicy.shown, isFalse);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    await elapse(tester, d, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
  });

  testWidgets('never while Settings is on top', (tester) async {
    final d = await eligibleApp(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    await elapse(tester, d, const Duration(minutes: 1));
    expect(cardAnywhere, findsNothing);
    expect(d.supportPolicy.shown, isFalse);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing, reason: 'Home is back under 2 s ago');
    await elapse(tester, d, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
  });

  testWidgets('never behind a session that comes back at launch (F14)', (
    tester,
  ) async {
    final clock = FakeClock(start: DateTime(2026, 6, 15, 12));
    final prefs = await eligiblePrefs(clock);
    final first = fakeDependencies(clock: clock, prefs: prefs, store: store);
    final killed = first.sessions.start(
      Presets.box,
      const SessionLength.minutes(4),
    );
    clock.elapse(const Duration(seconds: 20));
    await killed.checkpoint();
    killed.dispose();
    final d = fakeDependencies(clock: clock, prefs: prefs, store: store);
    await tester.pumpWidget(
      BreatheApp(locale: const Locale('en'), dependencies: d),
    );
    await tester.pumpAndSettle();
    expect(find.text('Picked up where you left off'), findsOneWidget);
    clock.elapse(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
    expect(d.supportPolicy.shown, isFalse);
  });

  testWidgets('ignored in one session = No thanks: never again', (
    tester,
  ) async {
    final clock = FakeClock(start: DateTime(2026, 6, 15, 12));
    final prefs = await eligiblePrefs(clock);
    Future<AppDependencies> open() async {
      final d = fakeDependencies(clock: clock, prefs: prefs, store: store);
      await tester.pumpWidget(
        BreatheApp(locale: const Locale('en'), dependencies: d),
      );
      await tester.pumpAndSettle();
      return d;
    }

    final d = await open();
    await elapse(tester, d, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsOneWidget);
    expect(d.supportPolicy.shown, isTrue);
    expect(d.supportPolicy.choice, SupportChoice.declined);

    // Closed without an answer; opened again days later on the same prefs.
    await tester.pumpWidget(const SizedBox.shrink());
    clock.elapse(const Duration(days: 3));
    final again = await open();
    await elapse(tester, again, const Duration(minutes: 30));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
  });

  testWidgets('never to a supporter', (tester) async {
    final d = await eligibleApp(tester);
    store.emit(PurchaseUpdate.restored);
    await tester.pumpAndSettle();
    await elapse(tester, d, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
  });

  testWidgets('waits while the store has no price (offline)', (tester) async {
    store.product = null;
    final d = await eligibleApp(tester);
    await elapse(tester, d, const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(cardAnywhere, findsNothing);
    expect(d.supportPolicy.shown, isFalse);
  });

  testWidgets('Support buys through the store and closes the card', (
    tester,
  ) async {
    final d = await eligibleApp(tester);
    await elapse(tester, d, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.ensureVisible(cardAnywhere);
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'Support · US$ 2.99 once'));
    await tester.pumpAndSettle();
    expect(store.calls, contains('buy'));
    expect(cardAnywhere, findsNothing);
    expect(d.supportPolicy.choice, SupportChoice.support);
  });
}

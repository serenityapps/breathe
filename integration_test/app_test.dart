import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_core/testing.dart';

import '../testing/fakes/fake_cue_player.dart';

/// Runs on a device or emulator (integration-test.yml): real storage, real
/// app, the fake cue player and serenity_audio's fake background session
/// (no sound on the CI emulator). Each feature item adds the integration
/// test for its own ACs here.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<AppDependencies> open(
    FakeCuePlayer cues, {
    FakeAudibleSession? audible,
  }) async {
    const clock = SystemClock();
    final stores = await KeyValueStoreOpener(now: clock.now).open();
    final prefs = Prefs(
      appKey: appKey,
      stores: (stores as Ok<KeyValueStores>).value,
    );
    // The real store needs a Play or App Store account; the fake has a
    // price, so the Settings rows and the card can be reached.
    return AppDependencies.create(
      prefs: prefs,
      clock: clock,
      store: FakeSupporterStore(),
      cues: cues,
      audio: FakeAudioEngineFactory(clock: clock),
      audible: audible ?? FakeAudibleSession(),
    );
  }

  testWidgets('BRE-5: cold start shows Box at 4 min; Start in one tap '
      'plans the cues (D01, D02, F1)', (tester) async {
    final cues = FakeCuePlayer(const SystemClock());
    final d = await open(cues);
    await d.snapshots.clear();
    await tester.pumpWidget(
      BreatheApp(dependencies: d, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Box breathing'), findsOneWidget);
    expect(find.text('15 cycles · 3:56'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(cues.schedules, isNotEmpty);
    // The lead-in is silent; the first breath in is cued 3 s after Start.
    expect(cues.schedules.first.first.sound, BreathCueSound.rise);
    // Offsets count from the clock's position when the cues are planned, and
    // on the real clock that is a few milliseconds after Start, so this check
    // allows 50 ms (the exact offset is checked on a fake clock in the widget
    // tests).
    final first = cues.schedules.first.first.offset;
    expect(first, lessThanOrEqualTo(const Duration(seconds: 3)));
    expect(first, greaterThan(const Duration(milliseconds: 2950)));

    // BRE-6: the session screen (F4, F6, F12). Real time, so only coarse
    // checks; the exact timing is in the widget tests on a fake clock.
    expect(find.text('Get ready'), findsOneWidget);
    // The session runs on the real clock: wait out the 3 s lead-in.
    await Future<void>.delayed(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pause').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Stopped ·'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('BRE-7: Start with sound runs the background session with '
      'Pause, Play and Stop, kept alive; the lock screen pauses and stops '
      'it (F9)', (tester) async {
    final audible = FakeAudibleSession();
    final d = await open(FakeCuePlayer(const SystemClock()), audible: audible);
    await d.snapshots.clear();
    await tester.pumpWidget(
      BreatheApp(dependencies: d, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    final start = audible.starts.single;
    expect(start.controls, {
      MediaControl.pause,
      MediaControl.play,
      MediaControl.stop,
    });
    expect(start.keepAlive, isTrue);
    expect(start.info.title, 'Box breathing · Get ready');
    audible.emit(SessionEvent.pause);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paused'), findsOneWidget);
    expect(audible.info!.playing, isFalse);
    audible.emit(SessionEvent.stop);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Stopped ·'), findsOneWidget);
    expect(audible.running, isFalse);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('BRE-8: Customize Resonant to 6-0-6-0 → relaunch → still '
      'there with 12 s cycles; Delete → Undo puts it back (F15)', (
    tester,
  ) async {
    final cues = FakeCuePlayer(const SystemClock());
    final d = await open(cues);
    await d.snapshots.clear();
    await d.patterns.replaceCustom(const []);
    await tester.pumpWidget(
      BreatheApp(dependencies: d, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resonant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Increase Breathe in'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Increase Breathe out'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Relaunch on the same storage.
    await tester.pumpWidget(const SizedBox());
    final again = await open(cues);
    await tester.pumpWidget(
      BreatheApp(dependencies: again, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('In 6 · Out 6'), findsOneWidget);
    expect(again.patterns.custom.value.single.cycleMs, 12000);

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Options for In 6 · Out 6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(again.patterns.custom.value, isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(again.patterns.custom.value, hasLength(1));
    await again.patterns.replaceCustom(const []);
  });

  testWidgets('BRE-9: the gear opens Settings with the Session rows and '
      'the safety line in Help; Back returns', (tester) async {
    await tester.pumpWidget(
      BreatheApp(
        dependencies: await open(FakeCuePlayer(const SystemClock())),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    // BRE-9: the Session rows, then core's (F18 in Help and tips).
    for (final row in ['Sound cues', 'Guide', 'Lead-in', 'Keep screen on']) {
      expect(find.text(row), findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.text('Help and about'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Support and rate'), findsOneWidget);
    await tester.tap(find.text('Help and about'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help and tips'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'If you feel dizzy or short of breath, stop and breathe normally. '
        'Breathe is a timer, not medical advice.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });
}

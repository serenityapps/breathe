import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

import '../../../testing/fakes/fake_cue_player.dart';
import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/goldens.dart';
import '../../../testing/pseudo/pseudo.dart';

BreathPattern _custom(String id, int inMs) => BreathPattern.custom(
  id: id,
  name: '',
  inMs: inMs,
  holdFullMs: 0,
  outMs: 6000,
  holdEmptyMs: 0,
);

Future<AppDependencies> _pumpApp(
  WidgetTester tester, {
  AppDependencies? dependencies,
  Locale locale = const Locale('en'),
}) async {
  final d = dependencies ?? fakeDependencies();
  await tester.pumpWidget(BreatheApp(locale: locale, dependencies: d));
  await tester.pumpAndSettle();
  return d;
}

void main() {
  testWidgets('first launch: Box at 4 min, ready to Start (D01, F1)', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.text('Breathe'), findsOneWidget);
    for (final chip in ['Box', '4-7-8', 'Resonant', 'Sigh', 'Custom']) {
      expect(find.text(chip), findsOneWidget);
    }
    expect(find.text('Box breathing'), findsOneWidget);
    expect(find.text('In 4 · Hold 4 · Out 4 · Hold 4'), findsOneWidget);
    expect(find.text('3.75 breaths per minute'), findsOneWidget);
    expect(find.text('4 min'), findsOneWidget);
    expect(find.text('15 cycles · 3:56'), findsOneWidget);
    expect(
      find.bySemanticsLabel('15 cycles, 3 minutes 56 seconds'),
      findsOneWidget,
    );
    await expectAccessible(tester);
  });

  testWidgets('a preset chip picks it; Cycles keeps 27; + adds one (F2)', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Resonant'));
    await tester.pumpAndSettle();
    expect(find.text('Resonant breathing'), findsOneWidget);
    expect(find.text('In 5.5 · Out 5.5'), findsOneWidget);
    expect(find.text('27 cycles · 4:57'), findsOneWidget);
    await tester.tap(find.text('Cycles'));
    await tester.pumpAndSettle();
    expect(find.text('27 cycles'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Increase Length'));
    await tester.pumpAndSettle();
    expect(find.text('28 cycles'), findsOneWidget);
    expect(find.text('28 cycles · 5:08'), findsOneWidget);
    await tester.tap(find.text('Sigh'));
    await tester.pumpAndSettle();
    expect(find.text('In 2 · In again 1 · Out 6'), findsOneWidget);
    await tester.tap(find.text('4-7-8'));
    await tester.pumpAndSettle();
    expect(find.text('4 cycles · 1:16'), findsOneWidget);
  });

  testWidgets('Start opens the session in one tap with its cues (D02)', (
    tester,
  ) async {
    final clock = FakeClock();
    final cues = FakeCuePlayer(clock);
    await _pumpApp(
      tester,
      dependencies: fakeDependencies(clock: clock, cues: cues),
    );
    await tester.tap(find.text('Start'));
    // The guide animates while the session runs: pump, don't settle.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Start'), findsNothing);
    expect(find.text('Get ready'), findsOneWidget);
    expect(cues.schedules.single.first.offset, const Duration(seconds: 3));
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('Custom with no pattern opens the editor; Save picks it (F15)', (
    tester,
  ) async {
    final d = await _pumpApp(tester);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('New pattern'), findsOneWidget);
    expect(find.text('Cycle 16 s · 3.75 breaths per minute'), findsOneWidget);
    // Box minus its holds: In 4, Hold 0, Out 4, Hold 0.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.bySemanticsLabel('Decrease Hold (full)'));
      await tester.pump();
    }
    expect(find.bySemanticsLabel('Decrease Hold (full)'), findsOneWidget);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.bySemanticsLabel('Decrease Hold (empty)'));
      await tester.pump();
    }
    expect(find.text('Cycle 8 s · 7.5 breaths per minute'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('My pattern'), findsOneWidget);
    expect(find.text('In 4 · Out 4'), findsOneWidget);
    expect(d.patterns.custom.value, hasLength(1));
  });

  testWidgets('a named pattern shows its name on Home, in the list and '
      'after a relaunch (BRE-8)', (tester) async {
    final prefs = memoryPrefs(appKey: appKey);
    final d = await _pumpApp(
      tester,
      dependencies: fakeDependencies(prefs: prefs),
    );
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '  Slow 6 ');
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(d.patterns.custom.value.single.name, 'Slow 6');
    expect(find.text('Slow 6'), findsOneWidget);
    expect(find.text('My pattern'), findsNothing);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Slow 6'), findsWidgets, reason: 'the list row');
    expect(find.text('In 4 · Hold 4 · Out 4 · Hold 4'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();

    // Relaunch on the same storage.
    await tester.pumpWidget(const SizedBox());
    await _pumpApp(tester, dependencies: fakeDependencies(prefs: prefs));
    expect(find.text('Slow 6'), findsOneWidget);
  });

  testWidgets('Cancel saves nothing', (tester) async {
    final d = await _pumpApp(tester);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(d.patterns.custom.value, isEmpty);
    expect(find.text('Box breathing'), findsOneWidget);
  });

  testWidgets('In and Out never go under 1 s, holds stop at 0', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.bySemanticsLabel('Decrease Breathe in'));
      await tester.pump();
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Breathe in')),
      isSemantics(label: 'Breathe in', value: '1 seconds'),
    );
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.bySemanticsLabel('Decrease Hold (full)'));
      await tester.pump();
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Hold (full)')),
      isSemantics(label: 'Hold (full)', value: '0 seconds'),
    );
  });

  testWidgets('with saved patterns, Custom lists them; one is picked', (
    tester,
  ) async {
    final d = fakeDependencies();
    await d.patterns.replaceCustom([
      _custom('a', 5000).copyWith(name: 'Calm'),
      _custom('b', 7000),
    ]);
    await _pumpApp(tester, dependencies: d);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Your patterns'), findsOneWidget);
    // A named pattern shows its name over its phase text.
    expect(find.text('Calm'), findsOneWidget);
    expect(find.text('In 5 · Out 6'), findsOneWidget);
    expect(find.text('In 7 · Out 6'), findsOneWidget);
    await tester.tap(find.text('In 7 · Out 6'));
    await tester.pumpAndSettle();
    expect(find.text('Your patterns'), findsNothing);
    expect(find.text('In 7 · Out 6'), findsOneWidget);
    expect(d.patterns.last, _custom('b', 7000));

    // New pattern from the list opens the editor.
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New pattern'));
    await tester.pumpAndSettle();
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(d.patterns.custom.value, hasLength(3));
  });

  testWidgets('at 10 patterns the list explains the limit', (tester) async {
    final d = fakeDependencies();
    await d.patterns.replaceCustom([
      for (var i = 0; i < 10; i++) _custom('p$i', 1000 + 500 * i),
    ]);
    await _pumpApp(tester, dependencies: d);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('You have 10 patterns, the most there is room for.'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('New pattern'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('Your patterns'), findsNothing);
  });

  testWidgets('a failed save says so', (tester) async {
    final stores = memoryKeyValueStores();
    await _pumpApp(
      tester,
      dependencies: fakeDependencies(
        prefs: Prefs(appKey: appKey, stores: stores),
      ),
    );
    (stores.backedUp as MemoryKeyValueStore).writeError = Exception('full');
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t save the pattern.'), findsOneWidget);
  });

  testWidgets('a session the app was killed in comes back on top (F14)', (
    tester,
  ) async {
    final d = fakeDependencies();
    final session = d.sessions.start(
      Presets.resonant,
      const SessionLength.minutes(5),
    );
    await tester.pump();
    session.dispose();
    await _pumpApp(tester, dependencies: d);
    expect(find.text('Resonant breathing'), findsOneWidget);
    expect(find.bySemanticsLabel('Resume'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
  });

  testWidgets('the gear opens Settings and Back returns', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('the supporter card shows below Start once Home is idle, and '
      'never while a session covers it', (tester) async {
    final clock = FakeClock(start: DateTime(2026, 6, 15, 12));
    final d = fakeDependencies(clock: clock, prefs: await eligiblePrefs(clock));
    await _pumpApp(tester, dependencies: d);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    clock.elapse(const Duration(seconds: 10));
    await tester.pump();
    expect(d.supportPolicy.shown, isFalse);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    clock.elapse(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Support this app'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Support this app')).dy,
      greaterThan(tester.getBottomLeft(find.text('Start')).dy),
    );
  });

  for (final (locale, chip, start, summary) in [
    ('pt', 'Quadrada', 'Começar', '15 ciclos · 3:56'),
    ('es', 'Cuadrada', 'Empezar', '15 ciclos · 3:56'),
  ]) {
    testWidgets('speaks $locale, with its decimal mark', (tester) async {
      await _pumpApp(tester, locale: Locale(locale));
      expect(find.text(chip), findsOneWidget);
      expect(find.text(start), findsOneWidget);
      expect(find.text(summary), findsOneWidget);
      await tester.tap(find.text(locale == 'pt' ? 'Ressonante' : 'Resonante'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          locale == 'pt'
              ? 'Inspire 5,5 · Expire 5,5'
              : 'Inhala 5,5 · Exhala 5,5',
        ),
        findsOneWidget,
      );
    });
  }

  testAppGoldens('home', file: 'home');
  testAppGoldens('home tablet', file: 'home', variants: tabletVariant());
  testAppGoldens(
    'pattern editor',
    file: 'editor',
    act: (tester) async {
      await tester.tap(find.text('Custom'));
    },
  );
  // D33: the pseudo-locales, en-XA (accented, about 40 % longer) and ar-XB
  // (the same text right to left), core's strings too.
  testAppGoldens(
    'home: pseudo-locale en-XA',
    file: 'home_pseudo',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.light2x}),
    localizationsDelegates: pseudoDelegates(rtl: false),
  );
  testAppGoldens(
    'home: pseudo-RTL ar-XB',
    file: 'home_pseudo_rtl',
    variants: ValueVariant({GoldenVariant.light}),
    localizationsDelegates: pseudoDelegates(rtl: true),
  );
  testAppGoldens(
    'home: the length row at 2× text, label above its buttons',
    file: 'home_length',
    variants: ValueVariant({GoldenVariant.light2x}),
    act: (tester) async {
      await tester.scrollUntilVisible(
        find.text('Start'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
    },
  );
  testAppGoldens(
    'home: the supporter card below Start',
    file: 'home_support',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: () {
      final clock = FakeClock(start: DateTime(2026, 6, 15, 12));
      final prefs = memoryPrefs(appKey: appKey);
      final d = fakeDependencies(clock: clock, prefs: prefs);
      // Memory prefs write at once: eligible before the app builds.
      eligibleOn(prefs, clock).ignore();
      return d;
    },
    act: (tester) async {
      final d = tester.widget<BreatheApp>(find.byType(BreatheApp));
      (d.dependencies.clock as FakeClock).elapse(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byType(SupportCard, skipOffstage: false),
      );
    },
  );
  testAppGoldens(
    'pattern editor: pseudo-locale en-XA',
    file: 'editor_pseudo',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.light2x}),
    localizationsDelegates: pseudoDelegates(rtl: false),
    act: (tester) async {
      await tester.tap(find.byType(SerenityChip).last);
    },
  );
  testAppGoldens(
    'pattern editor: pseudo-RTL ar-XB',
    file: 'editor_pseudo_rtl',
    variants: ValueVariant({GoldenVariant.light}),
    localizationsDelegates: pseudoDelegates(rtl: true),
    act: (tester) async {
      await tester.tap(find.byType(SerenityChip).last);
    },
  );
  testAppGoldens(
    'custom list',
    file: 'custom_list',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: () {
      final d = fakeDependencies();
      // Memory prefs: the list is there before the app builds.
      unawaited(
        d.patterns.replaceCustom([_custom('a', 5000), _custom('b', 7000)]),
      );
      return d;
    },
    act: (tester) async {
      await tester.tap(find.text('Custom'));
    },
  );
}

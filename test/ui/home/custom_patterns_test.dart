import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/goldens.dart';

BreathPattern _custom(String id, int inMs, {String name = ''}) =>
    BreathPattern.custom(
      id: id,
      name: name,
      inMs: inMs,
      holdFullMs: 0,
      outMs: 6000,
      holdEmptyMs: 0,
    );

Future<AppDependencies> _pumpApp(
  WidgetTester tester, {
  AppDependencies? dependencies,
  List<BreathPattern> custom = const [],
}) async {
  final d = dependencies ?? fakeDependencies();
  await d.patterns.replaceCustom(custom);
  await tester.pumpWidget(
    BreatheApp(locale: const Locale('en'), dependencies: d),
  );
  await tester.pumpAndSettle();
  return d;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens Custom, then the menu of the row titled [title].
Future<void> _openMenu(WidgetTester tester, String title) async {
  await _tap(tester, find.text('Custom'));
  await _tap(tester, find.bySemanticsLabel('Options for $title'));
}

void main() {
  testWidgets('each row has a menu: Edit, Rename, Delete; closing it keeps '
      'the list (F15)', (tester) async {
    await _pumpApp(
      tester,
      custom: [
        _custom('a', 5000, name: 'Calm'),
        _custom('b', 7000),
      ],
    );
    await _openMenu(tester, 'In 7 · Out 6');
    for (final entry in ['Edit', 'Rename', 'Delete']) {
      expect(find.text(entry), findsOneWidget);
    }
    await expectAccessible(tester);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Your patterns'), findsOneWidget);
    expect(find.bySemanticsLabel('Options for Calm'), findsOneWidget);
    await expectAccessible(tester);
  });

  testWidgets('Edit opens the editor on its steps and saves it in place', (
    tester,
  ) async {
    final d = await _pumpApp(
      tester,
      custom: [
        _custom('a', 5000, name: 'Calm'),
        _custom('b', 7000),
      ],
    );
    await _openMenu(tester, 'Calm');
    await _tap(tester, find.text('Edit'));
    expect(find.text('Edit pattern'), findsOneWidget);
    expect(find.text('Cycle 11 s · 5.45 breaths per minute'), findsOneWidget);
    expect(find.text('Calm'), findsOneWidget, reason: 'the name field');
    await tester.tap(find.bySemanticsLabel('Increase Hold (full)'));
    await tester.pump();
    await _tap(tester, find.text('Save'));
    final saved = d.patterns.custom.value;
    expect(saved.map((p) => p.id), ['a', 'b']);
    expect(saved.first.msOf(BreathStepKind.holdFull), 500);
    expect(saved.first.name, 'Calm');
    // The edited pattern is selected.
    expect(find.text('Calm'), findsOneWidget);
    expect(find.text('In 5 · Hold 0.5 · Out 6'), findsOneWidget);
  });

  testWidgets('Rename changes only the name; Cancel keeps it', (tester) async {
    final d = await _pumpApp(
      tester,
      custom: [
        _custom('a', 5000, name: 'Calm'),
        _custom('b', 7000),
      ],
    );
    await _openMenu(tester, 'Calm');
    await _tap(tester, find.text('Rename'));
    expect(find.text('Rename'), findsOneWidget, reason: 'the sheet title');
    expect(find.text('Optional'), findsOneWidget);
    await expectAccessible(tester);
    await _tap(tester, find.text('Cancel'));
    expect(d.patterns.custom.value.first.name, 'Calm');

    await _openMenu(tester, 'Calm');
    await _tap(tester, find.text('Rename'));
    await tester.enterText(find.byType(EditableText), ' Evening ');
    await _tap(tester, find.text('Save'));
    expect(d.patterns.custom.value.first, _custom('a', 5000, name: 'Evening'));
    expect(
      find.text('Box breathing'),
      findsOneWidget,
      reason: 'the selection stays',
    );

    // The keyboard's Done saves too; an empty name shows the phase text.
    await _openMenu(tester, 'Evening');
    await _tap(tester, find.text('Rename'));
    await tester.enterText(find.byType(EditableText), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(d.patterns.custom.value.first.name, '');
    await _tap(tester, find.text('Custom'));
    expect(find.text('In 5 · Out 6'), findsOneWidget);
  });

  testWidgets('Delete removes it at once with Undo, which puts it back in '
      'its place and survives a relaunch (F15)', (tester) async {
    final prefs = memoryPrefs(appKey: appKey);
    final clock = FakeClock();
    final d = await _pumpApp(
      tester,
      dependencies: fakeDependencies(prefs: prefs, clock: clock),
      custom: [
        _custom('a', 5000, name: 'Calm'),
        _custom('b', 6000),
        _custom('c', 7000),
      ],
    );
    await _openMenu(tester, 'Calm');
    await _tap(tester, find.text('Delete'));
    expect(d.patterns.custom.value.map((p) => p.id), ['b', 'c']);
    expect(find.text('Your patterns'), findsOneWidget, reason: 'list stays');
    expect(find.bySemanticsLabel('Options for Calm'), findsNothing);
    expect(find.text('Deleted Calm'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted Calm'), findsNothing);
    expect(d.patterns.custom.value.map((p) => p.id), ['a', 'b', 'c']);
    expect(find.bySemanticsLabel('Options for Calm'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();

    // Relaunch on the same storage: all three, in order.
    await tester.pumpWidget(const SizedBox());
    final again = fakeDependencies(prefs: prefs);
    await tester.pumpWidget(
      BreatheApp(locale: const Locale('en'), dependencies: again),
    );
    await tester.pumpAndSettle();
    expect(again.patterns.custom.value.map((p) => p.id), ['a', 'b', 'c']);
  });

  testWidgets('the toast times out; deleting the selected one goes back to '
      'Box; deleting the last one says "Make your own pattern"', (
    tester,
  ) async {
    final clock = FakeClock();
    final d = await _pumpApp(
      tester,
      dependencies: fakeDependencies(clock: clock),
      custom: [_custom('a', 5000)],
    );
    // Select it first.
    await _tap(tester, find.text('Custom'));
    await _tap(tester, find.text('In 5 · Out 6'));
    expect(find.text('My pattern'), findsOneWidget);
    await _openMenu(tester, 'In 5 · Out 6');
    await _tap(tester, find.text('Delete'));
    expect(d.patterns.custom.value, isEmpty);
    expect(find.text('Make your own pattern'), findsOneWidget);
    expect(find.text('Deleted In 5 · Out 6'), findsOneWidget);
    clock.elapse(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Deleted In 5 · Out 6'), findsNothing);
    // New pattern from the empty list opens the editor.
    await _tap(tester, find.text('New pattern'));
    expect(find.text('Cycle 16 s · 3.75 breaths per minute'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(find.text('Box breathing'), findsOneWidget);
  });

  testWidgets('a new pattern (here from Customize) ends a deleted '
      'pattern’s Undo', (tester) async {
    final d = await _pumpApp(tester, custom: [_custom('a', 5000)]);
    await _openMenu(tester, 'In 5 · Out 6');
    await _tap(tester, find.text('Delete'));
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close').first);
    await tester.pumpAndSettle();
    expect(find.text('Your patterns'), findsNothing);
    await _tap(tester, find.text('Customize'));
    expect(find.text('Undo'), findsNothing);
    await _tap(tester, find.text('Save'));
    expect(d.patterns.custom.value, hasLength(1));
  });

  testWidgets('Customize on Box opens the editor on its steps and saves a new '
      'pattern; the sigh and custom patterns have none (F15)', (tester) async {
    final d = await _pumpApp(tester);
    expect(find.text('Customize'), findsOneWidget);
    expect(find.bySemanticsLabel('Customize Box breathing'), findsOneWidget);
    await expectAccessible(tester);
    await _tap(tester, find.text('Customize'));
    expect(find.text('New pattern'), findsOneWidget);
    expect(find.text('Cycle 16 s · 3.75 breaths per minute'), findsOneWidget);
    await _tap(tester, find.text('Save'));
    final copy = d.patterns.custom.value.single;
    expect(copy.isPreset, isFalse);
    expect(copy.id, isNot(Presets.box.id));
    expect(copy.steps, Presets.box.steps);
    expect(find.text('My pattern'), findsOneWidget, reason: 'selected');
    expect(
      find.text('Customize'),
      findsNothing,
      reason: 'custom: no Customize',
    );

    await _tap(tester, find.text('Sigh'));
    expect(find.text('Customize'), findsNothing);
    await _tap(tester, find.text('4-7-8'));
    await _tap(tester, find.text('Customize'));
    expect(find.text('Cycle 19 s · 3.16 breaths per minute'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(d.patterns.custom.value, hasLength(1));
    expect(find.text('4-7-8 breathing'), findsOneWidget);

    await _tap(tester, find.text('Resonant'));
    expect(find.bySemanticsLabel('Customize Resonant breathing'), findsOne);
  });

  testWidgets('Save 6-0-6-0 from Customize → relaunch → still there, 12 s '
      'cycles (F15 AC)', (tester) async {
    final prefs = memoryPrefs(appKey: appKey);
    final d = await _pumpApp(
      tester,
      dependencies: fakeDependencies(prefs: prefs),
    );
    await _tap(tester, find.text('Resonant'));
    await _tap(tester, find.text('Customize'));
    await tester.tap(find.bySemanticsLabel('Increase Breathe in'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Increase Breathe out'));
    await tester.pump();
    expect(find.text('Cycle 12 s · 5 breaths per minute'), findsOneWidget);
    await _tap(tester, find.text('Save'));
    final saved = d.patterns.custom.value.single;

    await tester.pumpWidget(const SizedBox());
    final again = fakeDependencies(prefs: prefs);
    await tester.pumpWidget(
      BreatheApp(locale: const Locale('en'), dependencies: again),
    );
    await tester.pumpAndSettle();
    expect(find.text('In 6 · Out 6'), findsOneWidget, reason: 'still picked');
    final plan = SessionPlanner.plan(
      again.patterns.byId(saved.id)!,
      const SessionLength.cycles(2),
    );
    expect(plan.segments.map((s) => s.duration), [
      for (var i = 0; i < 4; i++) const Duration(seconds: 6),
    ]);
    expect(saved.cycleMs, 12000);
  });

  testWidgets('at 10 patterns, Customize says there is no room', (
    tester,
  ) async {
    final d = await _pumpApp(
      tester,
      custom: [for (var i = 0; i < 10; i++) _custom('p$i', 1000 + 500 * i)],
    );
    await _tap(tester, find.text('Customize'));
    expect(
      find.text('You have 10 patterns, the most there is room for.'),
      findsOneWidget,
    );
    expect(find.text('New pattern'), findsNothing);
    expect(d.patterns.custom.value, hasLength(10));
  });

  testAppGoldens(
    'a custom pattern’s menu',
    file: 'custom_menu',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: () {
      final d = fakeDependencies();
      // Memory prefs: the list is there before the app builds.
      d.patterns.replaceCustom([_custom('a', 5000, name: 'Calm')]).ignore();
      return d;
    },
    act: (tester) async {
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Options for Calm'));
    },
  );
  testAppGoldens(
    'rename sheet',
    file: 'rename',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: () {
      final d = fakeDependencies();
      d.patterns.replaceCustom([_custom('a', 5000, name: 'Calm')]).ignore();
      return d;
    },
    act: (tester) async {
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Options for Calm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
    },
  );
}

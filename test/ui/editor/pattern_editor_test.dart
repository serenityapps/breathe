import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/editor/view_models/editor_view_model.dart';
import 'package:breathe/ui/editor/widgets/pattern_editor_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

Future<void> _pump(
  WidgetTester tester,
  EditorViewModel vm, {
  Locale locale = const Locale('en'),
}) async {
  await pumpSerenity(
    tester,
    PatternEditor(viewModel: vm),
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      CoreLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
  );
  await tester.pumpAndSettle();
}

void main() {
  group('EditorViewModel', () {
    test('starts as box breathing, or from a pattern', () {
      final fresh = EditorViewModel(id: 'n');
      expect(fresh.pattern.steps.map((s) => s.ms), [4000, 4000, 4000, 4000]);
      expect(fresh.pattern.id, 'n');
      expect(fresh.pattern.validate(), isNull);
      final from = EditorViewModel(id: 'c', from: Presets.fourSevenEight);
      expect(from.pattern.steps.map((s) => s.ms), [4000, 7000, 8000, 0]);
      expect(fresh.name.text, '');
      expect(fresh.pattern.name, '');
      fresh.dispose();
      from.dispose();
    });

    test(
      'the name: prefilled from a custom pattern, saved trimmed (BRE-8)',
      () {
        final saved = BreathPattern.custom(
          id: 'c',
          name: 'Slow 6',
          inMs: 6000,
          holdFullMs: 0,
          outMs: 6000,
          holdEmptyMs: 0,
        );
        final vm = EditorViewModel(id: 'c', from: saved);
        addTearDown(vm.dispose);
        expect(vm.name.text, 'Slow 6');
        vm.name.text = '  Evening  ';
        expect(vm.pattern.name, 'Evening');
        vm.name.text = '   ';
        expect(vm.pattern.name, '');
      },
    );

    test('keeps In and Out at 1 s or more, holds at 0 or more, all ≤ 20 s', () {
      final vm = EditorViewModel(id: 'n');
      addTearDown(vm.dispose);
      var notified = 0;
      vm
        ..addListener(() => notified++)
        ..set(BreathStepKind.inhale, 0)
        ..set(BreathStepKind.exhale, 500)
        ..set(BreathStepKind.holdFull, -500)
        ..set(BreathStepKind.holdEmpty, 25000);
      expect(vm.pattern.steps.map((s) => s.ms), [1000, 0, 1000, 20000]);
      expect(notified, 4);
      vm.set(BreathStepKind.inhale, 1000);
      expect(notified, 4);
      expect(EditorViewModel.minOf(BreathStepKind.inhale), 1000);
      expect(EditorViewModel.minOf(BreathStepKind.holdEmpty), 0);
    });
  });

  testWidgets('rows, live line and the accessibility suite', (tester) async {
    final vm = EditorViewModel(id: 'n');
    addTearDown(vm.dispose);
    await _pump(tester, vm);
    for (final label in [
      'Breathe in',
      'Hold (full)',
      'Breathe out',
      'Hold (empty)',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Cycle 16 s · 3.75 breaths per minute'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Increase Breathe out'));
    await tester.pump();
    expect(find.text('4.5 s'), findsWidgets);
    expect(find.text('Cycle 16.5 s · 3.64 breaths per minute'), findsOneWidget);
    await expectAccessible(tester);
  });

  testWidgets('the name field: optional, 40 characters with a counter, a '
      'clear button (BRE-8)', (tester) async {
    final vm = EditorViewModel(id: 'n');
    addTearDown(vm.dispose);
    await _pump(tester, vm);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
    expect(find.text('0/40'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Evening wind-down');
    await tester.pump();
    expect(find.text('17/40'), findsOneWidget);
    expect(vm.pattern.name, 'Evening wind-down');
    await tester.enterText(find.byType(EditableText), 'x' * 45);
    await tester.pump();
    expect(vm.name.text, 'x' * 40);
    expect(find.text('40/40'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear Name'));
    await tester.pump();
    expect(vm.name.text, isEmpty);
    expect(vm.pattern.validate(), isNull);
    await expectAccessible(tester);
  });

  testWidgets('pt uses the decimal comma', (tester) async {
    final vm = EditorViewModel(id: 'n', from: Presets.resonant);
    addTearDown(vm.dispose);
    await _pump(tester, vm, locale: const Locale('pt'));
    expect(find.text('Inspirar'), findsOneWidget);
    expect(find.text('5,5 s'), findsWidgets);
    expect(
      find.text('Ciclo de 11 s · 5,45 respirações por minuto'),
      findsOneWidget,
    );
  });
}

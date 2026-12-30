import 'package:breathe/ui/core/word_safe_stepper.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_time/serenity_time.dart' show Clock;
import 'package:serenity_ui/serenity_ui.dart';

/// Seconds in 0.5 s steps, as the pattern editor shows them.
String _seconds(int ms) {
  final s = ms / 1000;
  return '${s == s.roundToDouble() ? s.toInt() : s} s';
}

/// A [WordSafeStepper] labelled [label] in a box [width] wide: 288 leaves
/// room for "In" beside the buttons, 150 doesn't.
class _Harness extends StatefulWidget {
  const _Harness({
    this.label = 'In',
    this.width = 150,
    this.initial = 4000,
    this.max = 20000,
    this.step = 500,
    this.spoken = true,
    this.siblings = const [],
    this.valueText = _seconds,
    this.clock,
    this.onValue,
  });

  final String label;
  final double width;
  final int initial;
  final int max;
  final int step;
  final bool spoken;
  final List<String> siblings;
  final String Function(int) valueText;
  final Clock? clock;
  final ValueChanged<int>? onValue;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late int value = widget.initial;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: WordSafeStepper(
      label: widget.label,
      value: value,
      max: widget.max,
      step: widget.step,
      valueText: widget.valueText,
      spokenValue: widget.spoken
          ? (v) => '${_seconds(v).replaceAll(' s', '')} seconds'
          : null,
      decreaseLabel: 'Decrease ${widget.label}',
      increaseLabel: 'Increase ${widget.label}',
      siblingLabels: widget.siblings,
      clock: widget.clock ?? FakeClock(),
      onChanged: (v) {
        widget.onValue?.call(v);
        setState(() => value = v);
      },
    ),
  );
}

String _whole(int v) => '$v';

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is SerenityIconButton && w.label == label);

/// The value the stepper labelled 'In' reads to screen readers.
String _value(WidgetTester tester) {
  final handle = tester.ensureSemantics();
  final value = tester.getSemantics(find.bySemanticsLabel('In')).value;
  handle.dispose();
  return value;
}

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<SerenityIconButton>(_button(label)).onPressed != null;

Future<void> _hold(WidgetTester tester, String label) async {
  await tester.startGesture(tester.getCenter(_button(label)));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
}

void main() {
  setUpAll(loadSerenityFonts);

  testWidgets('room beside the buttons: the kit Stepper as it is', (
    tester,
  ) async {
    await pumpSerenity(tester, const _Harness(width: 288));
    expect(find.byType(Stepper), findsOneWidget);
    expect(
      tester.getCenter(find.text('In')).dy,
      tester.getCenter(find.text('4 s')).dy,
    );
  });

  testWidgets('no room: the label on its own line, the buttons below at the '
      'end', (tester) async {
    await pumpSerenity(tester, const _Harness());
    expect(find.byType(Stepper), findsNothing);
    final label = tester.getRect(find.text('In'));
    final plus = tester.getRect(_button('Increase In'));
    expect(plus.top, greaterThanOrEqualTo(label.bottom));
    expect(
      plus.right,
      tester.getRect(find.byType(WordSafeStepper)).right,
    );
    await expectAccessible(tester);
  });

  testWidgets('a sibling label that has no room stacks this one too', (
    tester,
  ) async {
    await pumpSerenity(
      tester,
      const _Harness(width: 288, siblings: ['Breathe in for a while']),
    );
    // "Breathe in for a while" fits word by word; one long word doesn't.
    expect(find.byType(Stepper), findsOneWidget);
    await pumpSerenity(
      tester,
      const _Harness(width: 288, siblings: ['Unbreakablelongword']),
    );
    expect(find.byType(Stepper), findsNothing);
  });

  testWidgets('2× text on a 320 dp phone: "Breathe in" stacks, "In" '
      'stays beside', (tester) async {
    const width = 320.0 - 2 * 16;
    await pumpSerenity(
      tester,
      const _Harness(label: 'Breathe in', width: width),
      variant: GoldenVariant.light2x,
    );
    expect(find.byType(Stepper), findsNothing);
    await pumpSerenity(
      tester,
      const _Harness(width: width),
      variant: GoldenVariant.light2x,
    );
    expect(find.byType(Stepper), findsOneWidget);
  });

  testWidgets('a range too long to measure value by value uses min and max', (
    tester,
  ) async {
    await pumpSerenity(
      tester,
      const _Harness(width: 288, initial: 1, max: 1000, step: 1),
    );
    expect(find.byType(Stepper), findsOneWidget);
  });

  group('stacked', () {
    testWidgets('+ and - step, each disabled at its bound', (tester) async {
      await pumpSerenity(tester, const _Harness(initial: 500, max: 1000));
      expect(_value(tester), '0.5 seconds');
      await tester.tap(_button('Decrease In'));
      await tester.pump();
      expect(_value(tester), '0 seconds');
      expect(_enabled(tester, 'Decrease In'), isFalse);
      await tester.tap(_button('Increase In'));
      await tester.tap(_button('Increase In'));
      await tester.pump();
      expect(_value(tester), '1 seconds');
      expect(_enabled(tester, 'Increase In'), isFalse);
      await expectAccessible(tester);
    });

    testWidgets('one adjustable node with value, increase and decrease', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSerenity(tester, const _Harness(initial: 5500));
      final finder = find.bySemanticsLabel('In');
      var node = tester.getSemantics(finder);
      expect(node.value, '5.5 seconds');
      expect(node.increasedValue, '6 seconds');
      expect(node.decreasedValue, '5 seconds');
      final semantics = find.semantics.byLabel('In');
      tester.semantics.increase(semantics);
      await tester.pump();
      node = tester.getSemantics(finder);
      expect(node.value, '6 seconds');
      tester.semantics.decrease(semantics);
      await tester.pump();
      tester.semantics.decrease(semantics);
      await tester.pump();
      expect(tester.getSemantics(finder).value, '5 seconds');
      expect(find.bySemanticsLabel('Increase In'), findsOneWidget);
      expect(find.bySemanticsLabel('Decrease In'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('no actions past a bound; valueText spoken by default', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpSerenity(
        tester,
        const _Harness(initial: 0, max: 0, spoken: false),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('In'));
      expect(node.value, '0 s');
      final data = node.getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      expect(data.hasAction(SemanticsAction.decrease), isFalse);
      handle.dispose();
    });

    testWidgets('hold repeats on the clock, faster later, stops on release', (
      tester,
    ) async {
      final clock = FakeClock();
      final values = <int>[];
      await pumpSerenity(
        tester,
        _Harness(
          initial: 0,
          max: 100,
          step: 1,
          valueText: _whole,
          width: 120,
          clock: clock,
          onValue: values.add,
        ),
      );
      expect(find.byType(Stepper), findsNothing);
      final gesture = await tester.startGesture(
        tester.getCenter(_button('Increase In')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      expect(values, [1], reason: 'the long press steps once');
      clock.elapse(Stepper.repeatInterval);
      expect(values.last, 2);
      clock.elapse(Stepper.repeatInterval * (Stepper.repeatsBeforeFast - 1));
      expect(values.last, 1 + Stepper.repeatsBeforeFast);
      clock.elapse(Stepper.fastRepeatInterval * 2);
      expect(values.last, 3 + Stepper.repeatsBeforeFast);
      await gesture.up();
      await tester.pump();
      final last = values.last;
      clock.elapse(const Duration(seconds: 5));
      expect(values.last, last);
      expect(clock.pendingTimers, 0);
    });

    testWidgets('hold stops at the bound and on pointer cancel', (
      tester,
    ) async {
      final clock = FakeClock();
      final values = <int>[];
      await pumpSerenity(
        tester,
        _Harness(
          initial: 2,
          max: 5,
          step: 1,
          valueText: _whole,
          width: 120,
          clock: clock,
          onValue: values.add,
        ),
      );
      expect(find.byType(Stepper), findsNothing);
      var gesture = await tester.startGesture(
        tester.getCenter(_button('Increase In')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      clock.elapse(const Duration(seconds: 2));
      expect(values, [3, 4, 5]);
      expect(clock.pendingTimers, 0);
      await gesture.up();
      await tester.pump();

      gesture = await tester.startGesture(
        tester.getCenter(_button('Decrease In')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      clock.elapse(Stepper.repeatInterval);
      expect(values.sublist(3), [4, 3]);
      await gesture.cancel();
      await tester.pump();
      clock.elapse(const Duration(seconds: 2));
      expect(values.sublist(3), [4, 3]);
      expect(clock.pendingTimers, 0);
    });

    testWidgets('a hold one step from the bound does not repeat', (
      tester,
    ) async {
      final clock = FakeClock();
      final values = <int>[];
      await pumpSerenity(
        tester,
        _Harness(
          initial: 4,
          max: 5,
          step: 1,
          valueText: _whole,
          width: 120,
          clock: clock,
          onValue: values.add,
        ),
      );
      expect(find.byType(Stepper), findsNothing);
      await _hold(tester, 'Increase In');
      expect(values, [5]);
      expect(clock.pendingTimers, 0);
    });

    testWidgets('the repeat ends when disabled or removed', (tester) async {
      final clock = FakeClock();
      final values = <int>[];
      Widget harness({required bool enabled}) => SizedBox(
        width: 150,
        child: WordSafeStepper(
          label: 'Rounds',
          value: values.isEmpty ? 1 : values.last,
          max: 99,
          valueText: (v) => '$v',
          decreaseLabel: 'Fewer rounds',
          increaseLabel: 'More rounds',
          clock: clock,
          onChanged: enabled ? values.add : null,
        ),
      );
      await pumpSerenity(tester, harness(enabled: true));
      expect(find.byType(Stepper), findsNothing);
      final gesture = await tester.startGesture(
        tester.getCenter(_button('More rounds')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      clock.elapse(Stepper.repeatInterval);
      // The parent never rebuilt with the new value: steps still go on from
      // the last one.
      expect(values, [2, 3]);
      await pumpSerenity(tester, harness(enabled: false));
      expect(clock.pendingTimers, 0);
      expect(_enabled(tester, 'More rounds'), isFalse);
      expect(_enabled(tester, 'Fewer rounds'), isFalse);
      await gesture.up();

      await pumpSerenity(tester, harness(enabled: true));
      final again = await tester.startGesture(
        tester.getCenter(_button('More rounds')),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      expect(clock.pendingTimers, 1);
      await pumpSerenity(tester, const SizedBox());
      expect(clock.pendingTimers, 0);
      await again.up();
    });
  });
}

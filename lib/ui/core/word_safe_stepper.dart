import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// serenity_ui's [Stepper] whose label never breaks inside a word.
///
/// The kit's Stepper keeps its label beside the − and + buttons, so at 2×
/// text on a 320 dp phone a long word wraps mid-word ("Breath / e in").
/// When the longest word of [label], or of any of [siblingLabels] (rows
/// shown together, which switch together), doesn't fit beside the buttons
/// and the widest value, the label goes on its own line above them, with
/// the same semantics and the same hold-to-repeat as the kit's. Otherwise
/// it is the kit's [Stepper] unchanged.
///
/// A kit fix would put this layout in serenity_ui's Stepper; this widget
/// then goes away.
class WordSafeStepper extends StatelessWidget {
  const WordSafeStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.valueText,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.max,
    this.min = 0,
    this.step = 1,
    this.spokenValue,
    this.siblingLabels = const [],
    this.clock = const SystemClock(),
  }) : assert(min <= max, 'min must not be above max'),
       assert(step > 0, 'step must be positive');

  final String label;
  final int value;
  final ValueChanged<int>? onChanged;
  final String Function(int value) valueText;
  final String Function(int value)? spokenValue;
  final String decreaseLabel;
  final String increaseLabel;
  final int min;
  final int max;
  final int step;

  /// The labels of the steppers shown with this one: if one of them has to
  /// go above its buttons, this one does too, so the rows line up.
  final List<String> siblingLabels;
  final Clock clock;

  /// The most values measured to find the widest; beyond it, only [min]
  /// and [max] (as the kit's Stepper does).
  static const _measuredValues = 400;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (_labelsFit(context, constraints.maxWidth)) {
        return Stepper(
          label: label,
          value: value,
          onChanged: onChanged,
          valueText: valueText,
          spokenValue: spokenValue,
          decreaseLabel: decreaseLabel,
          increaseLabel: increaseLabel,
          min: min,
          max: max,
          step: step,
          clock: clock,
        );
      }
      return _StackedStepper(stepper: this);
    },
  );

  /// Whether every word of every label fits beside the buttons and the
  /// widest value, measured as the kit's Stepper lays them out.
  bool _labelsFit(BuildContext context, double width) {
    final theme = SerenityTheme.of(context);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _maxTextScale);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    double widthOf(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    final count = (max - min) ~/ step + 1;
    final values = count <= _measuredValues
        ? [for (var i = 0; i < count; i++) min + i * step]
        : [min, max];
    final widest = values
        .map((v) => widthOf(valueText(v), _valueStyle(theme, enabled: true)))
        .fold<double>(0, math.max);
    final room =
        width - SerenitySpacing.s - 2 * serenityMinTouchTarget - widest;
    final longestWord = [label, ...siblingLabels]
        .expand((l) => l.split(RegExp(r'\s+')))
        .map((w) => widthOf(w, theme.typography.label))
        .fold<double>(0, math.max);
    return longestWord <= room;
  }
}

/// The kit's Stepper clamps its text at 2×.
const _maxTextScale = 2.0;

TextStyle _valueStyle(SerenityThemeData theme, {required bool enabled}) =>
    theme.typography.title.copyWith(
      color: enabled ? theme.colors.onSurface : theme.colors.onSurfaceMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// The label on its own line, the − value + row below it, aligned to the
/// end as in the kit's layout. Semantics and repeat as the kit's Stepper.
class _StackedStepper extends StatefulWidget {
  const _StackedStepper({required this.stepper});

  final WordSafeStepper stepper;

  @override
  State<_StackedStepper> createState() => _StackedStepperState();
}

class _StackedStepperState extends State<_StackedStepper> {
  WordSafeStepper get _s => widget.stepper;
  Timer? _repeat;
  int _repeats = 0;

  /// The value the next step starts from: the parent may not have rebuilt
  /// between two repeats.
  late int _value = _s.value;

  @override
  void didUpdateWidget(_StackedStepper old) {
    super.didUpdateWidget(old);
    _value = _s.value;
    if (_s.onChanged == null) _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  int? _next(int direction) {
    if (_s.onChanged == null) return null;
    final next = (_value + direction * _s.step).clamp(_s.min, _s.max);
    return next == _value ? null : next;
  }

  /// Steps once; false when the bound is reached.
  bool _stepBy(int direction) {
    final next = _next(direction);
    if (next == null) return false;
    _value = next;
    _s.onChanged!(next);
    return _next(direction) != null;
  }

  void _startRepeat(int direction) {
    _stop();
    if (!_stepBy(direction)) return;
    _schedule(direction, Stepper.repeatInterval);
  }

  void _schedule(int direction, Duration interval) {
    _repeat = _s.clock.periodic(interval, (timer) {
      if (!_stepBy(direction)) {
        _stop();
        return;
      }
      _repeats++;
      if (_repeats == Stepper.repeatsBeforeFast) {
        timer.cancel();
        _schedule(direction, Stepper.fastRepeatInterval);
      }
    });
  }

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
    _repeats = 0;
  }

  Widget _button(int direction, IconData icon, String label) {
    final enabled = _next(direction) != null;
    return Listener(
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: SerenityIconButton(
        icon: icon,
        label: label,
        onPressed: enabled ? () => _stepBy(direction) : null,
        onLongPress: enabled ? () => _startRepeat(direction) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SerenityTheme.of(context);
    final enabled = _s.onChanged != null;
    final spoken = _s.spokenValue ?? _s.valueText;
    final up = _next(1);
    final down = _next(-1);
    final valueStyle = _valueStyle(theme, enabled: enabled);
    Widget hidden(int v) => Visibility(
      visible: false,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Text(_s.valueText(v), style: valueStyle),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: _s.label,
            value: spoken(_s.value),
            increasedValue: up == null ? null : spoken(up),
            decreasedValue: down == null ? null : spoken(down),
            onIncrease: up == null ? null : () => _stepBy(1),
            onDecrease: down == null ? null : () => _stepBy(-1),
            excludeSemantics: true,
            child: Text(
              _s.label,
              style: theme.typography.label.copyWith(
                color: enabled
                    ? theme.colors.onSurface
                    : theme.colors.onSurfaceMuted,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _button(-1, SerenityIcons.minus, _s.decreaseLabel),
              // Read by the label's node; as wide as the widest of min, max
              // and the value, so the buttons don't move. Scaled down only if
              // even the row alone is too narrow for it.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ExcludeSemantics(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        hidden(_s.min),
                        hidden(_s.max),
                        Text(_s.valueText(_s.value), style: valueStyle),
                      ],
                    ),
                  ),
                ),
              ),
              _button(1, SerenityIcons.plus, _s.increaseLabel),
            ],
          ),
        ],
      ),
    );
  }
}

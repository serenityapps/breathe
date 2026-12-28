import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:flutter/foundation.dart';

/// The pattern editor (breathe.md §6, F15): four steps in 0.5 s steps, In and
/// Out at least 1 s, holds may be 0. The steppers' bounds keep every value
/// valid, so Save is never disabled. Names come with a text field in BRE-8.
class EditorViewModel extends ChangeNotifier {
  EditorViewModel({required this.id, BreathPattern? from})
    : _ms = {
        for (final kind in editable) kind: from?.msOf(kind) ?? _defaults[kind]!,
      };

  /// The steps the editor shows, in order.
  static const List<BreathStepKind> editable = [
    BreathStepKind.inhale,
    BreathStepKind.holdFull,
    BreathStepKind.exhale,
    BreathStepKind.holdEmpty,
  ];

  /// A new pattern starts as box breathing.
  static const Map<BreathStepKind, int> _defaults = {
    BreathStepKind.inhale: 4000,
    BreathStepKind.holdFull: 4000,
    BreathStepKind.exhale: 4000,
    BreathStepKind.holdEmpty: 4000,
  };

  /// The id the saved pattern gets.
  final String id;
  final Map<BreathStepKind, int> _ms;

  int msOf(BreathStepKind kind) => _ms[kind]!;

  /// The shortest [kind] may be: 1 s for In and Out, 0 for holds.
  static int minOf(BreathStepKind kind) =>
      kind == BreathStepKind.inhale || kind == BreathStepKind.exhale
      ? BreathPattern.minBreathMs
      : 0;

  void set(BreathStepKind kind, int ms) {
    final value = ms.clamp(minOf(kind), BreathPattern.maxStepMs);
    if (_ms[kind] == value) return;
    _ms[kind] = value;
    notifyListeners();
  }

  /// The pattern as it stands.
  BreathPattern get pattern => BreathPattern.custom(
    id: id,
    name: '',
    inMs: msOf(BreathStepKind.inhale),
    holdFullMs: msOf(BreathStepKind.holdFull),
    outMs: msOf(BreathStepKind.exhale),
    holdEmptyMs: msOf(BreathStepKind.holdEmpty),
  );
}

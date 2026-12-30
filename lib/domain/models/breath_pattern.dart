import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter/widgets.dart' show StringCharacters;

/// What one step of a breathing pattern asks you to do.
enum BreathStepKind {
  /// Breathe in; the guide grows from small to full.
  inhale,

  /// A short second breath in on top of a full one (the sigh); the guide
  /// grows its last 20 % (breathe.md F4).
  topUp,

  /// Hold with the lungs full; the guide rests full.
  holdFull,

  /// Breathe out; the guide shrinks from full to small.
  exhale,

  /// Hold with the lungs empty; the guide rests small.
  holdEmpty;

  /// Whether the guide's size changes during this step.
  bool get moves => this == inhale || this == topUp || this == exhale;
}

/// One step of a [BreathPattern]: what to do and for how long, in whole
/// milliseconds so 0.5 s steps add up exactly (breathe.md §8.1).
@immutable
final class BreathStep {
  const BreathStep(this.kind, this.ms);

  final BreathStepKind kind;

  /// How long the step lasts; 0 for a step the pattern skips.
  final int ms;

  Duration get duration => Duration(milliseconds: ms);

  @override
  bool operator ==(Object other) =>
      other is BreathStep && other.kind == kind && other.ms == ms;

  @override
  int get hashCode => Object.hash(kind, ms);

  @override
  String toString() => 'BreathStep(${kind.name}, $ms ms)';
}

/// The four presets of breathe.md F1. Their names are localized in the UI.
enum PresetId {
  box('box'),
  fourSevenEight('478'),
  resonant('resonant'),
  sigh('sigh');

  const PresetId(this.id);

  /// The pattern id stored in preferences (`breathe.v1.last`, lengths).
  final String id;

  /// The preset with pattern id [id], or null.
  static PresetId? byId(String id) {
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// A breathing pattern: one cycle of steps, repeated.
///
/// A preset has a [preset] and no [name] (the UI names it in the current
/// language); a custom pattern has a [name] and the four steps In, Hold,
/// Out, Hold, which [validate] checks against the editor's ranges
/// (breathe.md §8.5).
@immutable
final class BreathPattern {
  BreathPattern({
    required this.id,
    required List<BreathStep> steps,
    this.name,
    this.preset,
  }) : steps = List.unmodifiable(steps) {
    if (steps.isEmpty || steps.every((s) => s.ms == 0)) {
      throw ArgumentError.value(steps, 'steps', 'need at least one length');
    }
    if (steps.any((s) => s.ms < 0)) {
      throw ArgumentError.value(steps, 'steps', 'must not be negative');
    }
  }

  /// A custom pattern of In, Hold (full), Out, Hold (empty).
  factory BreathPattern.custom({
    required String id,
    required String name,
    required int inMs,
    required int holdFullMs,
    required int outMs,
    required int holdEmptyMs,
  }) => BreathPattern(
    id: id,
    name: name,
    steps: [
      BreathStep(BreathStepKind.inhale, inMs),
      BreathStep(BreathStepKind.holdFull, holdFullMs),
      BreathStep(BreathStepKind.exhale, outMs),
      BreathStep(BreathStepKind.holdEmpty, holdEmptyMs),
    ],
  );

  /// The editor's step: 0.5 s.
  static const stepMs = 500;

  /// The longest a step may last: 20 s.
  static const maxStepMs = 20000;

  /// The shortest In or Out: 1 s.
  static const minBreathMs = 1000;

  /// The shortest cycle: 2 s, implied by [minBreathMs] for In and Out.
  static const minCycleMs = 2000;

  /// The longest custom pattern name, in user-perceived characters (an
  /// emoji with a skin tone is one), as `SerenityTextField` counts them.
  static const maxNameLength = 40;

  final String id;

  /// The user's name for a custom pattern; null for a preset. May be empty
  /// (the UI then shows the phase text).
  final String? name;

  /// Which preset this is; null for a custom pattern.
  final PresetId? preset;

  /// One cycle, in order; steps of 0 ms are skipped when planned (F3).
  final List<BreathStep> steps;

  bool get isPreset => preset != null;

  /// One cycle's length in milliseconds.
  int get cycleMs => steps.fold(0, (sum, s) => sum + s.ms);

  /// Breaths (cycles) per minute: 60 / cycle seconds.
  double get breathsPerMinute => 60000 / cycleMs;

  /// The steps that have a length, in order.
  Iterable<BreathStep> get activeSteps => steps.where((s) => s.ms > 0);

  /// The length of [kind]'s step, or 0 when the pattern has none.
  int msOf(BreathStepKind kind) {
    for (final s in steps) {
      if (s.kind == kind) return s.ms;
    }
    return 0;
  }

  /// Why this custom pattern breaks the editor's ranges, or null when it
  /// fits them (or is a preset, which isn't checked).
  PatternProblem? validate() {
    if (isPreset) return null;
    const custom = [
      BreathStepKind.inhale,
      BreathStepKind.holdFull,
      BreathStepKind.exhale,
      BreathStepKind.holdEmpty,
    ];
    if (steps.length != 4 ||
        !listEquals([for (final s in steps) s.kind], custom)) {
      return PatternProblem.shape;
    }
    if ((name?.characters.length ?? 0) > maxNameLength) {
      return PatternProblem.nameTooLong;
    }
    for (final s in steps) {
      if (s.ms > maxStepMs || s.ms % stepMs != 0) {
        return PatternProblem.stepOutOfRange;
      }
    }
    if (msOf(BreathStepKind.inhale) < minBreathMs) {
      return PatternProblem.inTooShort;
    }
    if (msOf(BreathStepKind.exhale) < minBreathMs) {
      return PatternProblem.outTooShort;
    }
    // In and Out of at least 1 s each make the cycle at least
    // [minCycleMs]: the spec's "cycle < 2 s" can't happen on its own.
    return null;
  }

  BreathPattern copyWith({String? name, List<BreathStep>? steps}) =>
      BreathPattern(
        id: id,
        name: name ?? this.name,
        preset: preset,
        steps: steps ?? this.steps,
      );

  @override
  bool operator ==(Object other) =>
      other is BreathPattern &&
      other.id == id &&
      other.name == name &&
      other.preset == preset &&
      listEquals(other.steps, steps);

  @override
  int get hashCode => Object.hash(id, name, preset, Object.hashAll(steps));

  @override
  String toString() =>
      'BreathPattern($id, ${name ?? preset?.name}, '
      '${steps.map((s) => s.ms).join('-')})';
}

/// Why a custom pattern can't be saved.
enum PatternProblem {
  /// Not the four steps In, Hold, Out, Hold.
  shape,

  /// A step over 20 s or off the 0.5 s grid.
  stepOutOfRange,

  /// In is under 1 s.
  inTooShort,

  /// Out is under 1 s.
  outTooShort,

  /// The name is over 40 characters.
  nameTooLong,
}

import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:flutter/foundation.dart' show immutable;

/// How a session's length is set (breathe.md F2).
enum LengthMode { minutes, cycles }

/// A session's length: a number of minutes or of cycles.
///
/// Minutes become whole cycles ([cyclesFor]); the timeline never passes
/// [maxTimeline] (breathe.md §8.5).
@immutable
final class SessionLength {
  const SessionLength(this.mode, this.value);

  const SessionLength.minutes(this.value) : mode = LengthMode.minutes;

  const SessionLength.cycles(this.value) : mode = LengthMode.cycles;

  static const minMinutes = 1;
  static const maxMinutes = 60;
  static const minCycles = 1;
  static const maxCycles = 200;

  /// The longest session, of any pattern.
  static const maxTimeline = Duration(hours: 2);

  final LengthMode mode;
  final int value;

  /// Whether [value] is within its mode's range.
  bool get isValid => switch (mode) {
    LengthMode.minutes => value >= minMinutes && value <= maxMinutes,
    LengthMode.cycles => value >= minCycles && value <= maxCycles,
  };

  /// The most cycles [pattern] may run: 200, or fewer where 200 cycles
  /// would pass [maxTimeline].
  static int maxCyclesFor(BreathPattern pattern) {
    final fit = maxTimeline.inMilliseconds ~/ pattern.cycleMs;
    return fit < maxCycles ? fit : maxCycles;
  }

  /// The number of cycles this length means for [pattern]: minutes round to
  /// the nearest whole cycle (half up), at least 1 (F2); both modes are
  /// capped by [maxCyclesFor].
  int cyclesFor(BreathPattern pattern) {
    final cycles = switch (mode) {
      LengthMode.cycles => value,
      LengthMode.minutes =>
        (value * 60000 + pattern.cycleMs ~/ 2) ~/ pattern.cycleMs,
    };
    final max = maxCyclesFor(pattern);
    if (cycles < 1) return 1;
    return cycles > max ? max : cycles;
  }

  /// The same session in cycles, for the Minutes → Cycles switch (F2:
  /// "switching to Cycles keeps 27").
  SessionLength inCycles(BreathPattern pattern) =>
      SessionLength.cycles(cyclesFor(pattern));

  /// The same session in whole minutes (at least 1, at most 60), for the
  /// Cycles → Minutes switch.
  SessionLength inMinutes(BreathPattern pattern) {
    if (mode == LengthMode.minutes) return this;
    final ms = value * pattern.cycleMs;
    final minutes = (ms + 30000) ~/ 60000;
    return SessionLength.minutes(minutes.clamp(minMinutes, maxMinutes));
  }

  @override
  bool operator ==(Object other) =>
      other is SessionLength && other.mode == mode && other.value == value;

  @override
  int get hashCode => Object.hash(mode, value);

  @override
  String toString() => 'SessionLength(${mode.name}, $value)';
}

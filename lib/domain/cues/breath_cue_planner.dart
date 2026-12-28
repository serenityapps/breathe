import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:serenity_time/serenity_time.dart';

/// The sounds of a session (breathe.md F7).
enum BreathCueSound {
  /// A soft rising tone: breathe in (and the sigh's top-up).
  rise,

  /// A soft falling tone: breathe out.
  fall,

  /// A quiet tick: hold.
  tick,

  /// The end of the session.
  chime,
}

/// One sound to play [offset] after the position it was planned from.
@immutable
final class PlannedCue {
  const PlannedCue({
    required this.offset,
    required this.sound,
    required this.volume,
  });

  final Duration offset;
  final BreathCueSound sound;

  /// 0 to 1.
  final double volume;

  @override
  bool operator ==(Object other) =>
      other is PlannedCue &&
      other.offset == offset &&
      other.sound == sound &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(offset, sound, volume);

  @override
  String toString() => 'PlannedCue(+$offset, ${sound.name}, $volume)';
}

/// Plans the session's sounds from a position (breathe.md §8.1): one cue
/// where each breathing step starts, by its kind, and the chime where the
/// run ends. The lead-in itself is silent. Pure.
///
/// Offsets come straight from [SegmentClock.boundariesFrom], measured from
/// the position every time and never summed, so nothing drifts; on resume
/// the session plans again from the new position.
abstract final class BreathCuePlanner {
  /// The sound that marks the start of a segment tagged [tag]; null for the
  /// lead-in.
  static BreathCueSound? soundFor(Object tag) => switch (tag) {
    PhaseTag(kind: BreathStepKind.inhale || BreathStepKind.topUp) =>
      BreathCueSound.rise,
    PhaseTag(kind: BreathStepKind.exhale) => BreathCueSound.fall,
    PhaseTag(
      kind: BreathStepKind.holdFull || BreathStepKind.holdEmpty,
    ) =>
      BreathCueSound.tick,
    _ => null,
  };

  /// Every cue after [from] on [clock] at [volume]; a cue at [from] itself
  /// when it is exactly the start of a step (a fresh start). Empty at volume
  /// 0 (F7: nothing is scheduled) or once [from] is finished.
  static List<PlannedCue> plan(
    SegmentClock clock,
    ClockPosition from, {
    required double volume,
  }) {
    if (volume <= 0 || from.finished) return const [];
    final segments = clock.segments;
    final cues = <PlannedCue>[];
    void add(Duration offset, BreathCueSound? sound) {
      if (sound != null) {
        cues.add(PlannedCue(offset: offset, sound: sound, volume: volume));
      }
    }

    if (from.elapsedInSegment == Duration.zero) {
      add(Duration.zero, soundFor(segments[from.index].tag));
    }
    for (final b in clock.boundariesFrom(from)) {
      final to = b.toIndex;
      add(
        b.offset,
        to == null ? BreathCueSound.chime : soundFor(segments[to].tag),
      );
    }
    return List.unmodifiable(cues);
  }
}

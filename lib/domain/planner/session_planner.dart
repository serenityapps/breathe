import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:serenity_time/serenity_time.dart';

/// What a session segment is: its [Segment.tag].
@immutable
sealed class BreathSegmentTag {
  const BreathSegmentTag();
}

/// The optional "Get ready" before the first breath (F3).
final class LeadInTag extends BreathSegmentTag {
  const LeadInTag();

  @override
  bool operator ==(Object other) => other is LeadInTag;

  @override
  int get hashCode => (LeadInTag).hashCode;

  @override
  String toString() => 'LeadInTag()';
}

/// One step of one cycle: [kind] in cycle [cycle] (from 1) of [cycles].
final class PhaseTag extends BreathSegmentTag {
  const PhaseTag({
    required this.kind,
    required this.cycle,
    required this.cycles,
  });

  final BreathStepKind kind;
  final int cycle;
  final int cycles;

  @override
  bool operator ==(Object other) =>
      other is PhaseTag &&
      other.kind == kind &&
      other.cycle == cycle &&
      other.cycles == cycles;

  @override
  int get hashCode => Object.hash(kind, cycle, cycles);

  @override
  String toString() => 'PhaseTag(${kind.name}, $cycle/$cycles)';
}

/// A session ready to run: its segments and what to show before Start.
@immutable
final class SessionPlan {
  SessionPlan({
    required this.pattern,
    required this.length,
    required this.cycles,
    required this.leadIn,
    required List<Segment> segments,
  }) : segments = List.unmodifiable(segments);

  final BreathPattern pattern;
  final SessionLength length;

  /// Whole cycles the session runs.
  final int cycles;

  /// The "Get ready" time before the first breath; zero when off.
  final Duration leadIn;

  /// Every segment in order, lead-in first; each tagged with a
  /// [BreathSegmentTag]. No zero-length segment.
  final List<Segment> segments;

  /// The whole run, lead-in included.
  Duration get total => segments.fold(Duration.zero, (t, s) => t + s.duration);

  /// The breathing time shown before Start ("15 cycles · 3:56"): the run
  /// without the lead-in.
  Duration get breathing => total - leadIn;

  @override
  bool operator ==(Object other) =>
      other is SessionPlan &&
      other.pattern == pattern &&
      other.length == length &&
      other.cycles == cycles &&
      other.leadIn == leadIn &&
      listEquals(other.segments, segments);

  @override
  int get hashCode => Object.hash(
    pattern,
    length,
    cycles,
    leadIn,
    Object.hashAll(segments),
  );
}

/// Turns a pattern and a length into segments (breathe.md F2, F3, §8.1).
/// Pure.
///
/// Rules: steps of 0 s are dropped; the last cycle ends after its exhale
/// (no trailing hold); an optional 3 s lead-in comes first. Durations are
/// whole milliseconds, so 0.5 s steps never drift over 200 cycles.
abstract final class SessionPlanner {
  /// The lead-in's length.
  static const leadInDuration = Duration(seconds: 3);

  static SessionPlan plan(
    BreathPattern pattern,
    SessionLength length, {
    bool leadIn = false,
  }) {
    final cycles = length.cyclesFor(pattern);
    final active = pattern.activeSteps.toList();
    // The last cycle stops after its final exhale: the holds after it are
    // dropped. A pattern with no exhale (not one we build) keeps every step.
    final lastExhale = active.lastIndexWhere(
      (s) => s.kind == BreathStepKind.exhale,
    );
    final segments = <Segment>[
      if (leadIn) const Segment(duration: leadInDuration, tag: LeadInTag()),
      for (var cycle = 1; cycle <= cycles; cycle++)
        for (var i = 0; i < active.length; i++)
          if (cycle < cycles || lastExhale < 0 || i <= lastExhale)
            Segment(
              duration: active[i].duration,
              tag: PhaseTag(kind: active[i].kind, cycle: cycle, cycles: cycles),
            ),
    ];
    return SessionPlan(
      pattern: pattern,
      length: length,
      cycles: cycles,
      leadIn: leadIn ? leadInDuration : Duration.zero,
      segments: segments,
    );
  }
}

import 'dart:math' as math;

import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:serenity_time/serenity_time.dart';

/// How full the breathing guide is at a position, from 0 (small) to 1
/// (full) (breathe.md F4). Pure: the guide samples it from
/// `SegmentClock.position` on every frame, so motion is never accumulated.
///
/// Inhale and exhale ease in and out over the whole phase; holds rest. An
/// inhale followed by a top-up grows to [topUpFrom] and the top-up grows the
/// last 20 %. The lead-in rests small.
abstract final class BreathLevel {
  /// Where a sigh's first inhale stops and its top-up starts.
  static const topUpFrom = 0.8;

  /// Ease-in-out (sine) on 0–1: 0.5 at the midpoint.
  static double ease(double t) => 0.5 - math.cos(math.pi * t.clamp(0, 1)) / 2;

  /// The level at [position] of a run over [segments]. With [linear] the
  /// inhale and exhale change at one steady rate instead of easing (the
  /// colour guide with Reduce Motion on, ADR 0005).
  static double at(
    List<Segment> segments,
    ClockPosition position, {
    bool linear = false,
  }) {
    final segment = segments[position.index];
    final tag = segment.tag;
    if (tag is! PhaseTag) return 0;
    final total = segment.duration.inMicroseconds;
    final t = position.finished || total == 0
        ? 1.0
        : position.elapsedInSegment.inMicroseconds / total;
    final next = position.index + 1 < segments.length
        ? segments[position.index + 1].tag
        : null;
    final toppedUp =
        next is PhaseTag &&
        next.kind == BreathStepKind.topUp &&
        next.cycle == tag.cycle;
    final e = linear ? t.clamp(0.0, 1.0) : ease(t);
    return switch (tag.kind) {
      BreathStepKind.inhale => e * (toppedUp ? topUpFrom : 1),
      BreathStepKind.topUp => topUpFrom + e * (1 - topUpFrom),
      BreathStepKind.holdFull => 1,
      BreathStepKind.exhale => 1 - e,
      BreathStepKind.holdEmpty => 0,
    };
  }

  /// How far through its phase [position] is, 0–1: the bar guide (F5).
  static double progress(List<Segment> segments, ClockPosition position) {
    if (position.finished) return 1;
    final total = segments[position.index].duration.inMicroseconds;
    return total == 0 ? 1 : position.elapsedInSegment.inMicroseconds / total;
  }
}

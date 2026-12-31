import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/ui/core/breath_level.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_time/testing.dart';

/// The level after [ms] of a run of [plan], from a real SegmentClock.
double _levelAt(
  SessionPlan plan,
  int ms, {
  bool progress = false,
  bool linear = false,
}) {
  final fake = FakeClock();
  final clock = SegmentClock(clock: fake, segments: plan.segments)..start();
  fake.elapse(Duration(milliseconds: ms));
  clock.pause();
  final p = clock.position;
  final value = progress
      ? BreathLevel.progress(plan.segments, p)
      : BreathLevel.at(plan.segments, p, linear: linear);
  clock.dispose();
  return value;
}

void main() {
  final box = SessionPlanner.plan(Presets.box, const SessionLength.cycles(2));

  test('ease-in-out: 0, the midpoint at half, 1', () {
    expect(BreathLevel.ease(0), 0);
    expect(BreathLevel.ease(0.5), closeTo(0.5, 1e-12));
    expect(BreathLevel.ease(1), 1);
    expect(BreathLevel.ease(-1), 0);
    expect(BreathLevel.ease(0.25), lessThan(0.25));
  });

  test('Box: grows on the inhale (eased midpoint at 2 s), rests full, shrinks, '
      'rests small (F4)', () {
    expect(_levelAt(box, 0), 0);
    expect(_levelAt(box, 2000), closeTo(0.5, 1e-9));
    expect(_levelAt(box, 1000), closeTo(BreathLevel.ease(0.25), 1e-9));
    expect(_levelAt(box, 6000), 1);
    expect(_levelAt(box, 10000), closeTo(0.5, 1e-9));
    expect(_levelAt(box, 14000), 0);
    // The run's end: the last exhale is over.
    expect(_levelAt(box, 28000), 0);
  });

  test('the sigh: in to 80 %, the top-up to 100 %, out', () {
    final sigh = SessionPlanner.plan(
      Presets.sigh,
      const SessionLength.cycles(2),
    );
    expect(_levelAt(sigh, 1000), closeTo(0.4, 1e-9));
    expect(_levelAt(sigh, 2000), closeTo(BreathLevel.topUpFrom, 1e-9));
    expect(_levelAt(sigh, 2500), closeTo(0.9, 1e-9));
    expect(_levelAt(sigh, 6000), closeTo(0.5, 1e-9));
  });

  test('a plain inhale at the end of a cycle grows to full', () {
    final resonant = SessionPlanner.plan(
      Presets.resonant,
      const SessionLength.cycles(2),
    );
    expect(_levelAt(resonant, 5499), closeTo(1, 1e-3));
  });

  test('the lead-in rests small', () {
    final withLeadIn = SessionPlanner.plan(
      Presets.box,
      const SessionLength.cycles(1),
      leadIn: true,
    );
    expect(_levelAt(withLeadIn, 1500), 0);
    expect(_levelAt(withLeadIn, 5000), closeTo(0.5, 1e-9));
  });

  test('linear (the colour guide with Reduce Motion): a steady rate, the '
      'same ends and rests', () {
    expect(_levelAt(box, 0, linear: true), 0);
    expect(_levelAt(box, 1000, linear: true), closeTo(0.25, 1e-9));
    expect(_levelAt(box, 3000, linear: true), closeTo(0.75, 1e-9));
    expect(_levelAt(box, 6000, linear: true), 1);
    expect(_levelAt(box, 9000, linear: true), closeTo(0.75, 1e-9));
    expect(_levelAt(box, 14000, linear: true), 0);
    final sigh = SessionPlanner.plan(
      Presets.sigh,
      const SessionLength.cycles(2),
    );
    expect(_levelAt(sigh, 1000, linear: true), closeTo(0.4, 1e-9));
    expect(_levelAt(sigh, 2500, linear: true), closeTo(0.9, 1e-9));
  });

  test('the bar fills once per phase (F5)', () {
    expect(_levelAt(box, 2000, progress: true), closeTo(0.5, 1e-9));
    expect(_levelAt(box, 4000, progress: true), 0);
    expect(_levelAt(box, 7000, progress: true), closeTo(0.75, 1e-9));
    expect(_levelAt(box, 28000, progress: true), 1);
  });

  test('a zero-length segment is full', () {
    const segments = [
      Segment(duration: Duration.zero, tag: LeadInTag()),
      Segment(duration: Duration(seconds: 1), tag: LeadInTag()),
    ];
    const p = ClockPosition(
      index: 0,
      elapsedInSegment: Duration.zero,
      remainingInSegment: Duration.zero,
      elapsedTotal: Duration.zero,
      remainingTotal: Duration(seconds: 1),
      finished: false,
    );
    expect(BreathLevel.progress(segments, p), 1);
    expect(BreathLevel.at(segments, p), 0);
  });
}

import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_time/testing.dart';

List<BreathStepKind?> _kinds(SessionPlan plan) => [
  for (final s in plan.segments)
    switch (s.tag) {
      PhaseTag(:final kind) => kind,
      _ => null,
    },
];

void main() {
  test('Box at 4 min, lead-in off: 15 cycles, 59 segments, 3:56 (F1)', () {
    final plan = SessionPlanner.plan(
      Presets.box,
      const SessionLength.minutes(4),
    );
    expect(plan.cycles, 15);
    expect(plan.segments, hasLength(59));
    expect(plan.total, const Duration(minutes: 3, seconds: 56));
    expect(plan.breathing, plan.total);
    expect(plan.leadIn, Duration.zero);
    expect(
      plan.segments.last.tag,
      const PhaseTag(
        kind: BreathStepKind.exhale,
        cycle: 15,
        cycles: 15,
      ),
    );
  });

  test('Box × 2 cycles = 7 segments + lead-in (F3)', () {
    final plan = SessionPlanner.plan(
      Presets.box,
      const SessionLength.cycles(2),
      leadIn: true,
    );
    expect(plan.segments, hasLength(8));
    expect(
      plan.segments.first,
      const Segment(
        duration: Duration(seconds: 3),
        tag: LeadInTag(),
      ),
    );
    expect(_kinds(plan), [
      null,
      BreathStepKind.inhale,
      BreathStepKind.holdFull,
      BreathStepKind.exhale,
      BreathStepKind.holdEmpty,
      BreathStepKind.inhale,
      BreathStepKind.holdFull,
      BreathStepKind.exhale,
    ]);
    expect(plan.leadIn, SessionPlanner.leadInDuration);
    expect(plan.total, const Duration(seconds: 3 + 16 + 12));
    expect(plan.breathing, const Duration(seconds: 28));
    expect(
      [for (final s in plan.segments.skip(1)) (s.tag as PhaseTag).cycle],
      [1, 1, 1, 1, 2, 2, 2],
    );
  });

  test('4-7-8 has no hold-after-exhale segment at all (F3)', () {
    final plan = SessionPlanner.plan(
      Presets.fourSevenEight,
      const SessionLength.cycles(4),
    );
    expect(plan.segments, hasLength(12));
    expect(_kinds(plan), isNot(contains(BreathStepKind.holdEmpty)));
    expect(plan.total, const Duration(seconds: 76));
  });

  test('Resonant 5 min: 27 cycles, 4:57 (F2)', () {
    final plan = SessionPlanner.plan(
      Presets.resonant,
      const SessionLength.minutes(5),
    );
    expect(plan.cycles, 27);
    expect(plan.segments, hasLength(54));
    expect(plan.total, const Duration(minutes: 4, seconds: 57));
  });

  test('Sigh 5 min: in, top-up, out × 33', () {
    final plan = SessionPlanner.plan(
      Presets.sigh,
      const SessionLength.minutes(5),
    );
    expect(plan.cycles, 33);
    expect(plan.segments, hasLength(99));
    expect(_kinds(plan).take(3), [
      BreathStepKind.inhale,
      BreathStepKind.topUp,
      BreathStepKind.exhale,
    ]);
    expect(plan.total, const Duration(seconds: 297));
  });

  test('0.5 s steps stay exact over 200 cycles', () {
    final pattern = BreathPattern.custom(
      id: 'c',
      name: '',
      inMs: 5500,
      holdFullMs: 500,
      outMs: 6500,
      holdEmptyMs: 1500,
    );
    final plan = SessionPlanner.plan(pattern, const SessionLength.cycles(200));
    expect(plan.segments, hasLength(799));
    expect(
      plan.total,
      const Duration(milliseconds: 200 * 14000 - 1500),
    );
    expect(
      plan.segments.every((s) => s.duration.inMicroseconds % 500000 == 0),
      isTrue,
    );
  });

  test('a pattern without an exhale keeps every step of the last cycle', () {
    final pattern = BreathPattern(
      id: 'x',
      steps: const [
        BreathStep(BreathStepKind.inhale, 1000),
        BreathStep(BreathStepKind.holdFull, 1000),
      ],
    );
    final plan = SessionPlanner.plan(pattern, const SessionLength.cycles(2));
    expect(plan.segments, hasLength(4));
  });

  test('every segment has a length and a phase tag after the lead-in', () {
    for (final p in Presets.all) {
      final plan = SessionPlanner.plan(
        p,
        Presets.defaultLength(p),
        leadIn: true,
      );
      expect(plan.segments.every((s) => s.duration > Duration.zero), isTrue);
      expect(plan.segments.skip(1).every((s) => s.tag is PhaseTag), isTrue);
      // A SegmentClock accepts the plan as it is.
      final clock = SegmentClock(
        clock: FakeClock(),
        segments: plan.segments,
      );
      expect(clock.total, plan.total);
      clock.dispose();
    }
  });

  test('plans and tags compare by value', () {
    SessionPlan make() => SessionPlanner.plan(
      Presets.box,
      const SessionLength.cycles(2),
      leadIn: true,
    );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(
      make(),
      isNot(SessionPlanner.plan(Presets.box, const SessionLength.cycles(2))),
    );
    expect(() => make().segments.clear(), throwsUnsupportedError);
    const tag = PhaseTag(kind: BreathStepKind.inhale, cycle: 1, cycles: 2);
    expect(
      tag.hashCode,
      const PhaseTag(
        kind: BreathStepKind.inhale,
        cycle: 1,
        cycles: 2,
      ).hashCode,
    );
    expect(
      tag,
      isNot(
        const PhaseTag(
          kind: BreathStepKind.inhale,
          cycle: 2,
          cycles: 2,
        ),
      ),
    );
    expect(tag.toString(), 'PhaseTag(inhale, 1/2)');
    expect(const LeadInTag(), const LeadInTag());
    expect(const LeadInTag().hashCode, const LeadInTag().hashCode);
    expect(const LeadInTag().toString(), 'LeadInTag()');
  });
}

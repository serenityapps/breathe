import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_time/testing.dart';

SegmentClock _clock(
  BreathPattern p,
  SessionLength l, {
  bool leadIn = false,
  FakeClock? fake,
}) {
  final c = SegmentClock(
    clock: fake ?? FakeClock(),
    segments: SessionPlanner.plan(p, l, leadIn: leadIn).segments,
  );
  addTearDown(c.dispose);
  return c;
}

List<(int, BreathCueSound)> _seconds(List<PlannedCue> cues) => [
  for (final c in cues) (c.offset.inMilliseconds, c.sound),
];

void main() {
  test('Box 4-4-4-4 cues at 0, 4, 8, 12, 16 s… and a chime (F7)', () {
    final clock = _clock(Presets.box, const SessionLength.cycles(2));
    final cues = BreathCuePlanner.plan(clock, clock.position, volume: 0.6);
    expect(_seconds(cues), [
      (0, BreathCueSound.rise),
      (4000, BreathCueSound.tick),
      (8000, BreathCueSound.fall),
      (12000, BreathCueSound.tick),
      (16000, BreathCueSound.rise),
      (20000, BreathCueSound.tick),
      (24000, BreathCueSound.fall),
      (28000, BreathCueSound.chime),
    ]);
    expect(cues.every((c) => c.volume == 0.6), isTrue);
  });

  test('the lead-in is silent; the first breath is cued after it', () {
    final clock = _clock(
      Presets.resonant,
      const SessionLength.cycles(1),
      leadIn: true,
    );
    expect(_seconds(BreathCuePlanner.plan(clock, clock.position, volume: 1)), [
      (3000, BreathCueSound.rise),
      (8500, BreathCueSound.fall),
      (14000, BreathCueSound.chime),
    ]);
  });

  test('the sigh top-up rises too', () {
    final clock = _clock(Presets.sigh, const SessionLength.cycles(1));
    expect(
      _seconds(BreathCuePlanner.plan(clock, clock.position, volume: 1)),
      [
        (0, BreathCueSound.rise),
        (2000, BreathCueSound.rise),
        (3000, BreathCueSound.fall),
        (9000, BreathCueSound.chime),
      ],
    );
  });

  test('from mid-step: no cue now, offsets from the position', () {
    final fake = FakeClock();
    final clock = _clock(Presets.box, const SessionLength.cycles(1), fake: fake)
      ..start();
    fake.elapse(const Duration(milliseconds: 5500));
    clock.pause();
    expect(_seconds(BreathCuePlanner.plan(clock, clock.position, volume: 1)), [
      (2500, BreathCueSound.fall),
      (6500, BreathCueSound.chime),
    ]);
  });

  test('volume 0 schedules nothing (F7); nothing once finished', () {
    final clock = _clock(Presets.box, const SessionLength.cycles(1));
    expect(BreathCuePlanner.plan(clock, clock.position, volume: 0), isEmpty);
    clock
      ..start()
      ..skip()
      ..skip()
      ..skip();
    expect(clock.position.finished, isTrue);
    expect(BreathCuePlanner.plan(clock, clock.position, volume: 1), isEmpty);
  });

  test('sounds by tag', () {
    PhaseTag tag(BreathStepKind k) => PhaseTag(kind: k, cycle: 1, cycles: 1);
    expect(
      BreathCuePlanner.soundFor(tag(BreathStepKind.inhale)),
      BreathCueSound.rise,
    );
    expect(
      BreathCuePlanner.soundFor(tag(BreathStepKind.topUp)),
      BreathCueSound.rise,
    );
    expect(
      BreathCuePlanner.soundFor(tag(BreathStepKind.exhale)),
      BreathCueSound.fall,
    );
    expect(
      BreathCuePlanner.soundFor(tag(BreathStepKind.holdFull)),
      BreathCueSound.tick,
    );
    expect(
      BreathCuePlanner.soundFor(tag(BreathStepKind.holdEmpty)),
      BreathCueSound.tick,
    );
    expect(BreathCuePlanner.soundFor(const LeadInTag()), isNull);
    expect(BreathCuePlanner.soundFor('other'), isNull);
  });

  test('cues compare by value', () {
    const a = PlannedCue(
      offset: Duration(seconds: 4),
      sound: BreathCueSound.tick,
      volume: 0.5,
    );
    expect(
      a,
      const PlannedCue(
        offset: Duration(seconds: 4),
        sound: BreathCueSound.tick,
        volume: 0.5,
      ),
    );
    expect(
      a.hashCode,
      const PlannedCue(
        offset: Duration(seconds: 4),
        sound: BreathCueSound.tick,
        volume: 0.5,
      ).hashCode,
    );
    expect(
      a,
      isNot(
        const PlannedCue(
          offset: Duration(seconds: 4),
          sound: BreathCueSound.fall,
          volume: 0.5,
        ),
      ),
    );
    expect(a.toString(), 'PlannedCue(+0:00:04.000000, tick, 0.5)');
  });
}

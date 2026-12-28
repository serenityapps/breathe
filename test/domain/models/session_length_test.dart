import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter_test/flutter_test.dart';

BreathPattern _cycle(int inMs, int outMs) => BreathPattern.custom(
  id: 'c',
  name: '',
  inMs: inMs,
  holdFullMs: 0,
  outMs: outMs,
  holdEmptyMs: 0,
);

void main() {
  test('ranges per mode', () {
    expect(const SessionLength.minutes(1).isValid, isTrue);
    expect(const SessionLength.minutes(60).isValid, isTrue);
    expect(const SessionLength.minutes(0).isValid, isFalse);
    expect(const SessionLength.minutes(61).isValid, isFalse);
    expect(const SessionLength.cycles(1).isValid, isTrue);
    expect(const SessionLength.cycles(200).isValid, isTrue);
    expect(const SessionLength.cycles(0).isValid, isFalse);
    expect(const SessionLength.cycles(201).isValid, isFalse);
  });

  test('minutes round to the nearest whole cycle (F2)', () {
    // Resonant: 11 s cycles; 300 / 11 = 27.3.
    expect(const SessionLength.minutes(5).cyclesFor(Presets.resonant), 27);
    // Box: 16 s cycles; 240 / 16 = 15.
    expect(const SessionLength.minutes(4).cyclesFor(Presets.box), 15);
    // 4-7-8: 19 s; 60 / 19 = 3.16.
    expect(const SessionLength.minutes(1).cyclesFor(Presets.fourSevenEight), 3);
    // Halves round up: 60 / 24 = 2.5 → 3.
    expect(const SessionLength.minutes(1).cyclesFor(_cycle(12000, 12000)), 3);
    // Just under a half rounds down: 60 / 24.5 = 2.45 → 2.
    expect(const SessionLength.minutes(1).cyclesFor(_cycle(12000, 12500)), 2);
  });

  test('at least one cycle, even when a cycle is longer than the time', () {
    final long = _cycle(20000, 20000); // 40 s, 1 min = 1.5 → 2
    expect(const SessionLength.minutes(1).cyclesFor(long), 2);
    final custom80 = BreathPattern.custom(
      id: 'l',
      name: '',
      inMs: 20000,
      holdFullMs: 20000,
      outMs: 20000,
      holdEmptyMs: 20000,
    ); // 80 s: 60 / 80 = 0.75 → 1
    expect(const SessionLength.minutes(1).cyclesFor(custom80), 1);
    expect(const SessionLength.cycles(0).cyclesFor(Presets.box), 1);
  });

  test('cycles are capped at 200 and at a 2 h timeline', () {
    expect(SessionLength.maxCyclesFor(Presets.box), 200); // 200 × 16 s < 2 h
    final custom80 = BreathPattern.custom(
      id: 'l',
      name: '',
      inMs: 20000,
      holdFullMs: 20000,
      outMs: 20000,
      holdEmptyMs: 20000,
    );
    expect(SessionLength.maxCyclesFor(custom80), 90); // 7200 / 80
    expect(const SessionLength.cycles(200).cyclesFor(custom80), 90);
    expect(const SessionLength.cycles(250).cyclesFor(Presets.box), 200);
    expect(const SessionLength.minutes(60).cyclesFor(custom80), 45);
  });

  test('switching modes keeps the session (F2)', () {
    const five = SessionLength.minutes(5);
    expect(five.inCycles(Presets.resonant), const SessionLength.cycles(27));
    expect(
      const SessionLength.cycles(27).inMinutes(Presets.resonant),
      const SessionLength.minutes(5),
    );
    expect(five.inMinutes(Presets.resonant), same(five));
    expect(
      const SessionLength.cycles(1).inMinutes(Presets.box),
      const SessionLength.minutes(1),
    );
    expect(
      const SessionLength.cycles(200).inMinutes(
        BreathPattern.custom(
          id: 'l',
          name: '',
          inMs: 20000,
          holdFullMs: 20000,
          outMs: 20000,
          holdEmptyMs: 20000,
        ),
      ),
      const SessionLength.minutes(60),
    );
  });

  test('equality', () {
    expect(
      const SessionLength.minutes(4),
      const SessionLength(LengthMode.minutes, 4),
    );
    expect(
      const SessionLength.minutes(4).hashCode,
      const SessionLength(LengthMode.minutes, 4).hashCode,
    );
    expect(
      const SessionLength.minutes(4),
      isNot(const SessionLength.cycles(4)),
    );
    expect(
      const SessionLength.cycles(4).toString(),
      'SessionLength(cycles, 4)',
    );
  });
}

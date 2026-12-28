import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('four presets in chip order, each with its own id', () {
    expect(Presets.all.map((p) => p.preset), PresetId.values);
    for (final p in Presets.all) {
      expect(p.id, p.preset!.id);
      expect(p.name, isNull);
      expect(Presets.byId(p.id), same(p));
    }
    expect(Presets.byId('custom'), isNull);
  });

  test('preset patterns (F1)', () {
    List<int> ms(BreathPattern p) => [for (final s in p.steps) s.ms];
    expect(ms(Presets.box), [4000, 4000, 4000, 4000]);
    expect(ms(Presets.fourSevenEight), [4000, 7000, 8000, 0]);
    expect(ms(Presets.resonant), [5500, 0, 5500, 0]);
    expect(ms(Presets.sigh), [2000, 1000, 6000]);
    expect(Presets.sigh.steps.map((s) => s.kind), [
      BreathStepKind.inhale,
      BreathStepKind.topUp,
      BreathStepKind.exhale,
    ]);
  });

  test('default lengths (F1)', () {
    expect(Presets.defaultLength(Presets.box), const SessionLength.minutes(4));
    expect(
      Presets.defaultLength(Presets.fourSevenEight),
      const SessionLength.cycles(4),
    );
    expect(
      Presets.defaultLength(Presets.resonant),
      const SessionLength.minutes(5),
    );
    expect(Presets.defaultLength(Presets.sigh), const SessionLength.minutes(5));
    final custom = BreathPattern.custom(
      id: 'c',
      name: '',
      inMs: 6000,
      holdFullMs: 0,
      outMs: 6000,
      holdEmptyMs: 0,
    );
    expect(Presets.defaultLength(custom), const SessionLength.minutes(4));
  });

  test('Customize on Box, 4-7-8 and Resonant, not on Sigh or custom (F15)', () {
    expect(Presets.all.map(Presets.canCustomize), [true, true, true, false]);
    final custom = BreathPattern.custom(
      id: 'c',
      name: '',
      inMs: 6000,
      holdFullMs: 0,
      outMs: 6000,
      holdEmptyMs: 0,
    );
    expect(Presets.canCustomize(custom), isFalse);
  });
}

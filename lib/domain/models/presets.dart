import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';

/// The four presets and their default lengths (breathe.md F1).
abstract final class Presets {
  /// Box breathing 4-4-4-4, 4 minutes: the first-launch default (D01).
  static final box = BreathPattern(
    id: PresetId.box.id,
    preset: PresetId.box,
    steps: const [
      BreathStep(BreathStepKind.inhale, 4000),
      BreathStep(BreathStepKind.holdFull, 4000),
      BreathStep(BreathStepKind.exhale, 4000),
      BreathStep(BreathStepKind.holdEmpty, 4000),
    ],
  );

  /// 4-7-8: in 4, hold 7, out 8, no hold after the exhale; 4 cycles.
  static final fourSevenEight = BreathPattern(
    id: PresetId.fourSevenEight.id,
    preset: PresetId.fourSevenEight,
    steps: const [
      BreathStep(BreathStepKind.inhale, 4000),
      BreathStep(BreathStepKind.holdFull, 7000),
      BreathStep(BreathStepKind.exhale, 8000),
      BreathStep(BreathStepKind.holdEmpty, 0),
    ],
  );

  /// Resonant 5.5-5.5, no holds; 5 minutes. Named "Resonant", not
  /// "Coherent" (breathe.md R4).
  static final resonant = BreathPattern(
    id: PresetId.resonant.id,
    preset: PresetId.resonant,
    steps: const [
      BreathStep(BreathStepKind.inhale, 5500),
      BreathStep(BreathStepKind.holdFull, 0),
      BreathStep(BreathStepKind.exhale, 5500),
      BreathStep(BreathStepKind.holdEmpty, 0),
    ],
  );

  /// The physiological sigh: in 2, top-up in 1, out 6; 5 minutes. Not
  /// customizable in 1.0 (its top-up step is preset-only, F15).
  static final sigh = BreathPattern(
    id: PresetId.sigh.id,
    preset: PresetId.sigh,
    steps: const [
      BreathStep(BreathStepKind.inhale, 2000),
      BreathStep(BreathStepKind.topUp, 1000),
      BreathStep(BreathStepKind.exhale, 6000),
    ],
  );

  /// In the order the Home chips show them.
  static final all = List<BreathPattern>.unmodifiable([
    box,
    fourSevenEight,
    resonant,
    sigh,
  ]);

  /// The preset with pattern id [id], or null.
  static BreathPattern? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// A preset's own default length; 4 minutes for a custom pattern (the
  /// same as Box, the pattern people customize most).
  static SessionLength defaultLength(BreathPattern pattern) =>
      switch (pattern.preset) {
        PresetId.box || null => const SessionLength.minutes(4),
        PresetId.fourSevenEight => const SessionLength.cycles(4),
        PresetId.resonant || PresetId.sigh => const SessionLength.minutes(5),
      };

  /// Whether the pattern editor can start from [pattern] ("Customize"):
  /// Box, 4-7-8 and Resonant; not Sigh (F15).
  static bool canCustomize(BreathPattern pattern) =>
      pattern.preset != null && pattern.preset != PresetId.sigh;
}

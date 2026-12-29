import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// What the session shows as its phase label (breathe.md F4), and the lock
/// screen in its title (F9).
enum PhaseLabel { getReady, breatheIn, aLittleMore, hold, breatheOut }

/// The label of a segment tagged [tag]; the lead-in is "Get ready".
PhaseLabel phaseLabelOf(Object tag) => switch (tag) {
  PhaseTag(kind: BreathStepKind.inhale) => PhaseLabel.breatheIn,
  PhaseTag(kind: BreathStepKind.topUp) => PhaseLabel.aLittleMore,
  PhaseTag(kind: BreathStepKind.holdFull || BreathStepKind.holdEmpty) =>
    PhaseLabel.hold,
  PhaseTag(kind: BreathStepKind.exhale) => PhaseLabel.breatheOut,
  _ => PhaseLabel.getReady,
};

/// Breathe's words for patterns and lengths, in the current language
/// (breathe.md F1, F2, D03: the locale's decimal mark, "5,5" in pt and es).
extension PatternLabels on AppLocalizations {
  /// [ms] as seconds with at most one decimal: "4", "5.5" (pt, es "5,5").
  String seconds(int ms) => NumberFormat(
    '0.#',
    localeName,
  ).format(ms / Duration.millisecondsPerSecond);

  /// A breaths-per-minute value with at most two decimals: "3.75".
  String decimal(double value) =>
      NumberFormat('0.##', localeName).format(value);

  /// "Breathe in", "Hold"…
  String phaseLabel(PhaseLabel label) => switch (label) {
    PhaseLabel.getReady => phaseGetReady,
    PhaseLabel.breatheIn => phaseIn,
    PhaseLabel.aLittleMore => phaseTopUp,
    PhaseLabel.hold => phaseHold,
    PhaseLabel.breatheOut => phaseOut,
  };

  /// The short chip label of a preset.
  String presetChip(PresetId id) => switch (id) {
    PresetId.box => presetBox,
    PresetId.fourSevenEight => preset478,
    PresetId.resonant => presetResonant,
    PresetId.sigh => presetSigh,
  };

  /// A pattern's name: the preset's, or the user's, or "My pattern".
  String patternName(BreathPattern p) => switch (p.preset) {
    PresetId.box => patternBox,
    PresetId.fourSevenEight => pattern478,
    PresetId.resonant => patternResonant,
    PresetId.sigh => patternSigh,
    null => (p.name?.isNotEmpty ?? false) ? p.name! : patternCustomUnnamed,
  };

  /// "In 4 · Hold 4 · Out 4 · Hold 4"; steps of 0 s are left out.
  String phaseText(BreathPattern p) => [
    for (final s in p.activeSteps)
      switch (s.kind) {
        BreathStepKind.inhale => phaseTextIn(seconds(s.ms)),
        BreathStepKind.topUp => phaseTextTopUp(seconds(s.ms)),
        BreathStepKind.holdFull ||
        BreathStepKind.holdEmpty => phaseTextHold(seconds(s.ms)),
        BreathStepKind.exhale => phaseTextOut(seconds(s.ms)),
      },
  ].join(phaseTextSeparator);

  /// "3.75 breaths per minute".
  String breathsPerMinuteOf(BreathPattern p) =>
      breathsPerMinute(decimal(p.breathsPerMinute));

  /// A length's stepper value: "4 min" or "15 cycles".
  String lengthValue(LengthMode mode, int value) => switch (mode) {
    LengthMode.minutes => minutesValue(value),
    LengthMode.cycles => cyclesValue(value),
  };

  /// What Start runs: "15 cycles · 3:56".
  String planSummaryOf(SessionPlan plan) => planSummary(
    cyclesValue(plan.cycles),
    TimerReadout.format(plan.breathing),
  );

  /// The same for screen readers: "15 cycles, 3 minutes 56 seconds".
  String planSummarySpokenOf(SessionPlan plan, CoreLocalizations core) =>
      planSummarySpoken(
        cyclesValue(plan.cycles),
        core.spokenDuration(plan.breathing),
      );
}

import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:breathe/ui/core/word_safe_stepper.dart';
import 'package:breathe/ui/editor/view_models/editor_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Opens the pattern editor (breathe.md §6 Pattern editor, F15) over
/// [viewModel]; completes with the pattern to save, or null. [title]
/// defaults to "New pattern" (New pattern and Customize); Edit passes
/// "Edit pattern".
Future<BreathPattern?> showPatternEditor(
  BuildContext context,
  EditorViewModel viewModel, {
  String? title,
}) async {
  final l = AppLocalizations.of(context);
  try {
    return await SerenitySheet.show<BreathPattern>(
      context,
      title: title ?? l.editorTitle,
      closeLabel: CoreLocalizations.of(context).close,
      builder: (context) => PatternEditor(viewModel: viewModel),
    );
  } finally {
    viewModel.dispose();
  }
}

/// The editor's rows: the name field, In, Hold, Out, Hold with 0.5 s
/// steppers (labels above the buttons when a word wouldn't fit beside
/// them), the live cycle line, Save and Cancel.
class PatternEditor extends StatelessWidget {
  const PatternEditor({super.key, required this.viewModel});

  final EditorViewModel viewModel;

  String _label(AppLocalizations l, BreathStepKind kind) => switch (kind) {
    BreathStepKind.inhale => l.stepIn,
    BreathStepKind.holdFull => l.stepHoldFull,
    BreathStepKind.exhale => l.stepOut,
    BreathStepKind.holdEmpty || BreathStepKind.topUp => l.stepHoldEmpty,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final pattern = viewModel.pattern;
        final column = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: SerenitySpacing.m),
              child: SerenityTextField(
                label: l.editorName,
                controller: viewModel.name,
                helperText: l.editorNameHelper,
                maxLength: BreathPattern.maxNameLength,
                counter: core.textFieldCounter,
                clearLabel: core.textFieldClear(l.editorName),
              ),
            ),
            for (final kind in EditorViewModel.editable)
              Padding(
                padding: const EdgeInsets.only(bottom: SerenitySpacing.s),
                child: WordSafeStepper(
                  label: _label(l, kind),
                  siblingLabels: [
                    for (final k in EditorViewModel.editable) _label(l, k),
                  ],
                  value: viewModel.msOf(kind),
                  min: EditorViewModel.minOf(kind),
                  max: BreathPattern.maxStepMs,
                  step: BreathPattern.stepMs,
                  onChanged: (ms) => viewModel.set(kind, ms),
                  valueText: (ms) => l.secondsValue(l.seconds(ms)),
                  spokenValue: (ms) => l.secondsSpoken(l.seconds(ms)),
                  decreaseLabel: core.stepperDecrease(_label(l, kind)),
                  increaseLabel: core.stepperIncrease(_label(l, kind)),
                ),
              ),
            const SizedBox(height: SerenitySpacing.s),
            Semantics(
              liveRegion: true,
              child: Text(
                l.editorPreview(
                  l.seconds(pattern.cycleMs),
                  l.decimal(pattern.breathsPerMinute),
                ),
                style: theme.typography.body.copyWith(
                  color: theme.colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: SerenitySpacing.m),
            SerenityButton(
              label: l.editorSave,
              // Read now: typing in the name field doesn't rebuild this.
              onPressed: () => Navigator.of(context).pop(viewModel.pattern),
            ),
            const SizedBox(height: SerenitySpacing.s),
            SerenityButton(
              label: l.editorCancel,
              variant: SerenityButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: SerenitySpacing.m),
          child: column,
        );
      },
    );
  }
}

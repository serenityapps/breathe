import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/settings/view_models/sound_cues_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Settings › Sound cues (breathe.md §6): a [VolumeSlider] with Test
/// beside its label; at 0 % a line says the screen stays on instead (F10),
/// and a Test that couldn't play says so.
class SoundCuesRow extends StatelessWidget {
  const SoundCuesRow({super.key, required this.viewModel});

  final SoundCuesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final note = viewModel.off
            ? l.soundCuesOffNote
            : viewModel.testFailed
            ? l.soundUnavailableNote
            : null;
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SerenitySpacing.m,
            vertical: SerenitySpacing.s,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VolumeSlider(
                label: l.soundCues,
                value: viewModel.volume,
                onChanged: viewModel.preview,
                onChangeEnd: viewModel.save,
                labels: core.volumeLabels(l.soundCues),
                trailing: SerenityButton(
                  label: core.volumeTest,
                  semanticLabel: l.soundCuesTestLabel,
                  variant: SerenityButtonVariant.secondary,
                  onPressed: viewModel.off ? null : viewModel.testNow,
                ),
              ),
              if (note != null)
                Text(
                  note,
                  style: theme.typography.caption.copyWith(
                    color: theme.colors.onSurfaceMuted,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

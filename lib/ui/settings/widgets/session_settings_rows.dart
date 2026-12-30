import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/settings/view_models/session_settings_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Settings › Session › Guide (breathe.md §6, F5): Shape or Bar, picked in a
/// sheet. With the system's Reduce Motion on the session shows the bar
/// whatever is picked, and the row says so: "Bar (Reduce Motion is on)".
class GuideRow extends StatelessWidget {
  const GuideRow({super.key, required this.viewModel});

  final SessionSettingsViewModel viewModel;

  static String label(AppLocalizations l, GuideStyle guide) => switch (guide) {
    GuideStyle.shape => l.guideShape,
    GuideStyle.bar => l.guideBar,
  };

  Future<void> _pick(BuildContext context, {required bool forced}) async {
    final l = AppLocalizations.of(context);
    final picked = await SerenitySheet.show<GuideStyle>(
      context,
      title: l.settingsGuide,
      closeLabel: CoreLocalizations.of(context).close,
      builder: (context) {
        final theme = SerenityTheme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final g in GuideStyle.values)
              SerenityRadioRow(
                label: label(l, g),
                checked: g == viewModel.guide,
                onTap: () => Navigator.of(context).pop(g),
              ),
            if (forced)
              Padding(
                padding: const EdgeInsets.all(SerenitySpacing.m),
                child: Text(
                  l.guideForcedNote,
                  style: theme.typography.caption.copyWith(
                    color: theme.colors.onSurfaceMuted,
                  ),
                ),
              ),
          ],
        );
      },
    );
    if (picked != null) viewModel.setGuide(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final forced = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => SettingsRow.choice(
        title: l.settingsGuide,
        value: forced ? l.guideBarForced : label(l, viewModel.guide),
        onTap: () => _pick(context, forced: forced),
      ),
    );
  }
}

/// Settings › Session › Lead-in (F3): the 3 s "Get ready".
class LeadInRow extends StatelessWidget {
  const LeadInRow({super.key, required this.viewModel});

  final SessionSettingsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => SettingsRow.toggle(
        title: l.settingsLeadIn,
        subtitle: l.settingsLeadInSubtitle,
        on: viewModel.leadIn,
        onChanged: viewModel.setLeadIn,
      ),
    );
  }
}

/// Settings › Session › Keep screen on (F11; F10 keeps it on with sounds
/// off, which the subtitle says).
class KeepScreenOnRow extends StatelessWidget {
  const KeepScreenOnRow({super.key, required this.viewModel});

  final SessionSettingsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => SettingsRow.toggle(
        title: l.settingsKeepScreenOn,
        subtitle: l.settingsKeepScreenOnSubtitle,
        on: viewModel.keepScreenOn,
        onChanged: viewModel.setKeepScreenOn,
      ),
    );
  }
}

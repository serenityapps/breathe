import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/settings/view_models/session_settings_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Settings › Session › Guide (breathe.md §6, F5): Shape, Bar or Color,
/// picked in a sheet. With the system's Reduce Motion on, the session shows
/// the bar in place of the shape and the row says so: "Bar (Reduce Motion
/// is on)". The colour guide stays with Reduce Motion, changing at a steady
/// pace (ADR 0005): "Color (Reduce Motion is on)".
class GuideRow extends StatelessWidget {
  const GuideRow({super.key, required this.viewModel});

  final SessionSettingsViewModel viewModel;

  static String label(AppLocalizations l, GuideStyle guide) => switch (guide) {
    GuideStyle.shape => l.guideShape,
    GuideStyle.bar => l.guideBar,
    GuideStyle.color => l.guideColor,
  };

  /// The row's value: the pick, or what Reduce Motion makes of it.
  static String value(
    AppLocalizations l,
    GuideStyle guide, {
    required bool reduceMotion,
  }) => switch (guide) {
    _ when !reduceMotion => label(l, guide),
    GuideStyle.color => l.guideColorReduceMotion,
    GuideStyle.shape || GuideStyle.bar => l.guideBarForced,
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
        value: value(l, viewModel.guide, reduceMotion: forced),
        onTap: () => _pick(context, forced: forced),
      ),
    );
  }
}

/// Settings › Session › Guide color, shown only with Guide = Color: the
/// colour's name ("Ocean", "Custom (blue)"); a tap opens a sheet with
/// serenity_ui's [SerenityColorPicker] over core's calm presets. The colour
/// is saved when a tap, a step or a drag ends.
class GuideColorRow extends StatelessWidget {
  const GuideColorRow({super.key, required this.viewModel});

  final SessionSettingsViewModel viewModel;

  /// The preset's name, or "Custom (blue)".
  static String nameOf(CoreLocalizations core, Color color) {
    final argb = color.toARGB32() | 0xFF000000;
    for (final preset in core.calmColors) {
      if ((preset.color.toARGB32() | 0xFF000000) == argb) return preset.name;
    }
    final labels = core.colorPickerLabels;
    return labels.customName(labels.family(ColorFamily.of(color)));
  }

  Future<void> _pick(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SerenitySheet.show<void>(
      context,
      title: l.settingsGuideColor,
      closeLabel: CoreLocalizations.of(context).close,
      builder: (context) => _GuideColorSheet(viewModel: viewModel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => viewModel.guide != GuideStyle.color
          ? const SizedBox.shrink()
          : SettingsRow.choice(
              title: l.settingsGuideColor,
              value: nameOf(core, viewModel.guideColor),
              onTap: () => _pick(context),
            ),
    );
  }
}

/// The picker and what the colour does. Drags show at once here and are
/// saved when they end.
class _GuideColorSheet extends StatefulWidget {
  const _GuideColorSheet({required this.viewModel});

  final SessionSettingsViewModel viewModel;

  @override
  State<_GuideColorSheet> createState() => _GuideColorSheetState();
}

class _GuideColorSheetState extends State<_GuideColorSheet> {
  late Color _color = widget.viewModel.guideColor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    return Padding(
      padding: const EdgeInsets.all(SerenitySpacing.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SerenityColorPicker(
            label: l.settingsGuideColor,
            value: _color,
            presets: core.calmColors,
            labels: core.colorPickerLabels,
            onChanged: (c) => setState(() => _color = c),
            onChangeEnd: widget.viewModel.setGuideColor,
          ),
          const SizedBox(height: SerenitySpacing.m),
          Text(
            l.guideColorNote,
            style: theme.typography.caption.copyWith(
              color: theme.colors.onSurfaceMuted,
            ),
          ),
        ],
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

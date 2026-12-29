import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:breathe/ui/home/view_models/home_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// What the custom list sheet was closed with.
sealed class CustomListPick {
  const CustomListPick();
}

/// A saved pattern was picked.
final class CustomPick extends CustomListPick {
  const CustomPick(this.pattern);

  final BreathPattern pattern;
}

/// New pattern was tapped.
final class NewPatternPick extends CustomListPick {
  const NewPatternPick();
}

/// Edit was picked in a row's menu.
final class EditPick extends CustomListPick {
  const EditPick(this.pattern);

  final BreathPattern pattern;
}

/// Rename was picked in a row's menu.
final class RenamePick extends CustomListPick {
  const RenamePick(this.pattern);

  final BreathPattern pattern;
}

/// What a row's menu was closed with.
enum PatternAction { edit, rename, delete }

/// The title a custom pattern goes by in the list, its menu and its toast:
/// its name, or its phase text when it has none.
String customTitle(AppLocalizations l, BreathPattern p) =>
    (p.name?.isEmpty ?? true) ? l.phaseText(p) : l.patternName(p);

/// The user's own patterns (breathe.md §6 Custom list): each with its phase
/// text (under its name, when it has one) and a menu with Edit, Rename and
/// Delete; New pattern, which explains the limit at 10. Delete happens here
/// through [onDelete] (Home shows the Undo toast), and the list follows: when
/// the last one goes, it says "Make your own pattern".
Future<CustomListPick?> showCustomList(
  BuildContext context,
  HomeViewModel viewModel, {
  required ValueChanged<BreathPattern> onDelete,
}) {
  final l = AppLocalizations.of(context);
  return SerenitySheet.show<CustomListPick>(
    context,
    title: l.customListTitle,
    closeLabel: CoreLocalizations.of(context).close,
    builder: (context) => ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) =>
          _CustomList(viewModel: viewModel, onDelete: onDelete),
    ),
  );
}

class _CustomList extends StatelessWidget {
  const _CustomList({required this.viewModel, required this.onDelete});

  final HomeViewModel viewModel;
  final ValueChanged<BreathPattern> onDelete;

  void _new(BuildContext context) =>
      Navigator.of(context).pop(const NewPatternPick());

  Future<void> _menu(BuildContext context, BreathPattern p) async {
    final picked = await showPatternMenu(context, p);
    if (!context.mounted) return;
    switch (picked) {
      case PatternAction.edit:
        Navigator.of(context).pop(EditPick(p));
      case PatternAction.rename:
        Navigator.of(context).pop(RenamePick(p));
      case PatternAction.delete:
        onDelete(p);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = SerenityTheme.of(context);
    if (viewModel.custom.isEmpty) {
      return EmptyState(
        message: l.customEmpty,
        icon: SerenityIcons.plus,
        actionLabel: l.customNew,
        onAction: () => _new(context),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in viewModel.custom)
          Row(
            children: [
              Expanded(
                child: SerenityListTile(
                  title: customTitle(l, p),
                  subtitle: (p.name?.isEmpty ?? true) ? null : l.phaseText(p),
                  onTap: () => Navigator.of(context).pop(CustomPick(p)),
                ),
              ),
              SerenityIconButton(
                icon: SerenityIcons.ellipsisVertical,
                label: l.patternOptions(customTitle(l, p)),
                onPressed: () => _menu(context, p),
              ),
            ],
          ),
        const SizedBox(height: SerenitySpacing.m),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: SerenitySpacing.m),
          child: viewModel.atCustomLimit
              ? Text(
                  l.customLimit,
                  style: theme.typography.body.copyWith(
                    color: theme.colors.onSurface,
                  ),
                )
              : SerenityButton(
                  label: l.customNew,
                  variant: SerenityButtonVariant.secondary,
                  onPressed: () => _new(context),
                ),
        ),
      ],
    );
  }
}

/// A custom pattern's menu (breathe.md §6 Custom list): Edit, Rename,
/// Delete, in a sheet titled with the pattern.
Future<PatternAction?> showPatternMenu(BuildContext context, BreathPattern p) {
  final l = AppLocalizations.of(context);
  return SerenitySheet.show<PatternAction>(
    context,
    title: customTitle(l, p),
    closeLabel: CoreLocalizations.of(context).close,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (action, label) in [
          (PatternAction.edit, l.patternEdit),
          (PatternAction.rename, l.patternRename),
          (PatternAction.delete, l.patternDelete),
        ])
          SerenityListTile(
            title: label,
            onTap: () => Navigator.of(context).pop(action),
          ),
      ],
    ),
  );
}

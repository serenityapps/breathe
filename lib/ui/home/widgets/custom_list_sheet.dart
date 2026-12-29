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

/// The user's own patterns (breathe.md §6 Custom list): each with its phase
/// text (under its name, when it has one), and New pattern, which explains
/// the limit at 10. Rename, delete with Undo and Customize are the rest of
/// BRE-8.
Future<CustomListPick?> showCustomList(
  BuildContext context,
  HomeViewModel viewModel,
) {
  final l = AppLocalizations.of(context);
  return SerenitySheet.show<CustomListPick>(
    context,
    title: l.customListTitle,
    closeLabel: CoreLocalizations.of(context).close,
    builder: (context) {
      final theme = SerenityTheme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in viewModel.custom)
            SerenityListTile(
              // An unnamed pattern is its phase text.
              title: (p.name?.isEmpty ?? true)
                  ? l.phaseText(p)
                  : l.patternName(p),
              subtitle: (p.name?.isEmpty ?? true) ? null : l.phaseText(p),
              onTap: () => Navigator.of(context).pop(CustomPick(p)),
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
                    onPressed: () =>
                        Navigator.of(context).pop(const NewPatternPick()),
                  ),
          ),
        ],
      );
    },
  );
}

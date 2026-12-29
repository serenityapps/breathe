import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Rename (breathe.md §6 Custom list, F15): the name field alone, as in the
/// editor (optional, [BreathPattern.maxNameLength] characters), with Save
/// and Cancel. Completes with the new name, trimmed (empty takes the name
/// away), or null.
Future<String?> showRenameSheet(BuildContext context, BreathPattern pattern) {
  final l = AppLocalizations.of(context);
  return SerenitySheet.show<String>(
    context,
    title: l.renameTitle,
    closeLabel: CoreLocalizations.of(context).close,
    builder: (context) => RenameForm(initial: pattern.name ?? ''),
  );
}

/// The rename sheet's content; owns the field's text so it survives a
/// rotation.
class RenameForm extends StatefulWidget {
  const RenameForm({super.key, required this.initial});

  final String initial;

  @override
  State<RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<RenameForm> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_name.text.trim());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = CoreLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SerenitySpacing.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SerenityTextField(
            label: l.editorName,
            controller: _name,
            helperText: l.editorNameHelper,
            maxLength: BreathPattern.maxNameLength,
            counter: core.textFieldCounter,
            clearLabel: core.textFieldClear(l.editorName),
            autofocus: true,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: SerenitySpacing.m),
          SerenityButton(label: l.editorSave, onPressed: _save),
          const SizedBox(height: SerenitySpacing.s),
          SerenityButton(
            label: l.editorCancel,
            variant: SerenityButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

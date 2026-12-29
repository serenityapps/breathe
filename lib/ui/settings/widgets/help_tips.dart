import 'package:breathe/l10n/app_localizations.dart';
import 'package:serenity_core/serenity_core.dart';

/// Settings › Help and about › Help and tips (breathe.md §6 Help, F18): the
/// safety line first, then how each preset goes in one line, the screen-off
/// tips and why there are no streaks. They describe the patterns only: no
/// health claims (breathe.md §5).
List<HelpTip> helpTips(AppLocalizations l) => [
  HelpTip(title: l.helpSafetyTitle, body: l.helpSafety),
  HelpTip(title: l.patternBox, body: l.helpBox),
  HelpTip(title: l.pattern478, body: l.help478),
  HelpTip(title: l.patternResonant, body: l.helpResonant),
  HelpTip(title: l.patternSigh, body: l.helpSigh),
  HelpTip(title: l.helpCustomTitle, body: l.helpCustom),
  HelpTip(title: l.helpScreenOffTitle, body: l.helpScreenOff),
  HelpTip(title: l.helpNoStreaksTitle, body: l.helpNoStreaks),
];

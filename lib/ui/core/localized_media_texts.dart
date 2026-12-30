import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_media_texts.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/pattern_labels.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// [SessionMediaTexts] in [l]'s language: the pattern's name and the phase
/// label, and the time left as the session screen shows it.
final class LocalizedMediaTexts implements SessionMediaTexts {
  const LocalizedMediaTexts(this.l);

  final AppLocalizations l;

  @override
  String title(BreathPattern pattern, Object tag) =>
      l.mediaTitle(l.patternName(pattern), l.phaseLabel(phaseLabelOf(tag)));

  @override
  String left(Duration remaining) =>
      l.timeLeftShort(TimerReadout.format(remaining));
}

/// The app's strings for the first of [locales] it supports (English
/// otherwise): what `main.dart` hands the lock screen, the media
/// notification's channel and its buttons before any widget is built.
AppLocalizations appLocalizationsFor(List<Locale> locales) =>
    lookupAppLocalizations(
      basicLocaleListResolution(locales, AppLocalizations.supportedLocales),
    );

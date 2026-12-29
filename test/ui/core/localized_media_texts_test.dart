import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/localized_media_texts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the lock screen’s title and time left, in the language', () {
    final segments = SessionPlanner.plan(
      Presets.box,
      Presets.defaultLength(Presets.box),
      leadIn: true,
    ).segments;
    final en = LocalizedMediaTexts(lookupAppLocalizations(const Locale('en')));
    expect(
      en.title(Presets.box, segments.first.tag),
      'Box breathing · Get ready',
    );
    expect(en.title(Presets.box, segments[2].tag), 'Box breathing · Hold');
    expect(en.left(const Duration(minutes: 2, seconds: 10)), '2:10 left');
    final pt = LocalizedMediaTexts(lookupAppLocalizations(const Locale('pt')));
    expect(pt.title(Presets.box, segments[1].tag), startsWith('Respiração'));
  });

  test('the device’s first supported language, English otherwise', () {
    expect(
      appLocalizationsFor(const [Locale('fr'), Locale('es', 'MX')]).localeName,
      'es',
    );
    expect(appLocalizationsFor(const [Locale('fr')]).localeName, 'en');
    expect(appLocalizationsFor(const []).localeName, 'en');
  });
}

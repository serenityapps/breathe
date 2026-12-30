import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PLATFORM §7.6's Play data line for an app with `serenity_billing`.
const _dataEn =
    'We collect no data: no analytics, no account, works offline. The '
    'optional purchase goes through Google Play, whose billing library '
    'sends diagnostics to Google.';

/// The same, pt-BR.
const _dataPt =
    'Não coletamos dados: sem análises, sem conta, funciona offline. A '
    'compra opcional passa pelo Google Play, cuja biblioteca de '
    'faturamento envia diagnósticos ao Google.';

/// The same, es.
const _dataEs =
    'No recopilamos datos: sin analíticas, sin cuenta, funciona sin '
    'conexión. La compra opcional pasa por Google Play, cuya biblioteca '
    'de facturación envía diagnósticos a Google.';

/// BRE-13: what `serenity_tool store` wrote into fastlane/metadata/android
/// (run it after changing store/listing.yaml) keeps Play's limits and ends
/// with the org's lines for an app that sells the supporter purchase
/// (PLATFORM §7.6): the source link, the reworded data line that names
/// Google Play's billing library, ad free and purchases optional.
void main() {
  const lines = {
    'en-US': [
      'Open source: the code is public at https://github.com/serenityapps/breathe',
      _dataEn,
      'Ad free',
      'Purchases optional',
    ],
    'pt-BR': [
      'https://github.com/serenityapps/breathe',
      _dataPt,
      'Sem anúncios',
      'Compras opcionais',
    ],
    'es-419': [
      'https://github.com/serenityapps/breathe',
      _dataEs,
      'Sin anuncios',
      'Compras opcionales',
    ],
  };

  String read(String locale, String file) =>
      File('fastlane/metadata/android/$locale/$file.txt').readAsStringSync();

  for (final MapEntry(key: locale, value: required) in lines.entries) {
    test('$locale: Play limits, the title form, the org lines', () {
      final title = read(locale, 'title');
      expect(title.runes.length, lessThanOrEqualTo(30));
      expect(title, matches(RegExp(r'^(Breathe|Respirar): \S')));
      expect(
        read(locale, 'short_description').runes.length,
        lessThanOrEqualTo(80),
      );
      final full = read(locale, 'full_description');
      expect(full.runes.length, lessThanOrEqualTo(4000));
      for (final line in required) {
        expect(full, contains(line));
      }
      // The App Store's line stays out of the Play listing (kit ADR 0008).
      expect(full, isNot(contains('No data tracking')));
    });
  }
}

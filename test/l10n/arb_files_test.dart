// Strict l10n (ENGINEERING §10, as units UNT-5): every key of the template
// has an `@` description, and every locale in serenity.yaml has every key,
// with the same placeholders. `flutter test` in CI fails on a missing
// translation.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _arb(String name) =>
    jsonDecode(File('l10n/$name').readAsStringSync()) as Map<String, Object?>;

Iterable<String> _messageKeys(Map<String, Object?> arb) =>
    arb.keys.where((k) => !k.startsWith('@'));

/// The locales `serenity.yaml` ships, e.g. `locales: [en, pt, es]`.
List<String> _shippedLocales() {
  final yaml = File('serenity.yaml').readAsStringSync();
  final match = RegExp(
    r'^locales:\s*\[([^\]]*)\]',
    multiLine: true,
  ).firstMatch(yaml);
  if (match == null) throw StateError('serenity.yaml has no locales list');
  return [
    for (final l in match.group(1)!.split(','))
      if (l.trim().isNotEmpty) l.trim(),
  ];
}

Set<String> _placeholders(Map<String, Object?> template, String key) {
  final meta = template['@$key'];
  if (meta is! Map<String, Object?>) return const {};
  final placeholders = meta['placeholders'];
  if (placeholders is! Map<String, Object?>) return const {};
  return placeholders.keys.toSet();
}

void _expectPlaceholders(
  Map<String, Object?> template,
  Map<String, Object?> arb,
  String file,
) {
  for (final key in _messageKeys(arb)) {
    final text = arb[key];
    for (final name in _placeholders(template, key)) {
      expect(
        text is String && text.contains('{$name'),
        isTrue,
        reason: '$file "$key" lost the placeholder {$name}',
      );
    }
  }
}

/// Words a health claim would use, in en, pt and es (breathe.md §5: no
/// "reduces anxiety", "lowers blood pressure", "improves HRV", "sleep
/// better"; copy describes the pattern only). The safety line's "dizzy",
/// "short of breath" and "medical advice" are not claims. "Reduce" (en, es)
/// and "reduzir" (pt) are left out because the system setting is "Reduce
/// Motion" ("Reduzir movimento"); "heal" doesn't catch "health".
final _healthClaim = RegExp(
  r'\b(anxi\w*|stress\w*|blood pressure|hrv|heart rate|sleep\w*|insomnia|'
  r'cur(e|es|ed)|heal(s|ed|ing)?|therap\w*|panic|depress\w*|relax\w*|lowers?|'
  r'improves?|reduces|ansiedade|estresse|pressão|sono|insônia|cura\w*|'
  r'terap\w*|pânico|relax\w*|melhora\w*|ansiedad|estrés|presión|'
  r'sueño|insomnio|pánico|mejora\w*)\b',
  caseSensitive: false,
  unicode: true,
);

void main() {
  final template = _arb('app_en.arb');
  final templateKeys = _messageKeys(template).toSet();

  test('the template is app_en.arb and English ships', () {
    expect(template['@@locale'], 'en');
    expect(_shippedLocales(), contains('en'));
  });

  test('every template key has an @ description', () {
    bool described(String key) => switch (template['@$key']) {
      {'description': final String d} => d.trim().isNotEmpty,
      _ => false,
    };
    final missing = templateKeys.where((k) => !described(k)).toList();
    expect(missing, isEmpty, reason: 'keys without an @ description');
  });

  test('no @ entry describes a key that does not exist', () {
    final orphans = [
      for (final k in template.keys)
        if (k.startsWith('@') && !k.startsWith('@@'))
          if (!templateKeys.contains(k.substring(1))) k,
    ];
    expect(orphans, isEmpty);
  });

  for (final locale in _shippedLocales().where((l) => l != 'en')) {
    group('app_$locale.arb', () {
      final arb = _arb('app_$locale.arb');
      final keys = _messageKeys(arb).toSet();

      test('names its locale', () => expect(arb['@@locale'], locale));

      test('translates every key', () {
        expect(
          templateKeys.difference(keys).toList()..sort(),
          isEmpty,
          reason: 'untranslated keys in app_$locale.arb',
        );
      });

      test('has no key the template lacks', () {
        expect(keys.difference(templateKeys).toList()..sort(), isEmpty);
      });

      test('has no empty message', () {
        expect([
          for (final k in keys)
            if ((arb[k] as String?)?.trim().isEmpty ?? true) k,
        ], isEmpty);
      });

      test('keeps every placeholder', () {
        _expectPlaceholders(template, arb, 'app_$locale.arb');
      });

      test('makes no health claim (breathe.md §5)', () {
        expect([
          for (final k in keys)
            if (_healthClaim.hasMatch(arb[k]! as String)) '$k: ${arb[k]}',
        ], isEmpty);
      });
    });
  }

  test('the store text makes no health claim either (breathe.md §5)', () {
    final files = [
      File('store/listing.yaml'),
      ...Directory('fastlane/metadata/android')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt')),
    ];
    expect(files.length, greaterThan(1));
    expect([
      for (final f in files)
        for (final m in _healthClaim.allMatches(f.readAsStringSync()))
          '${f.path}: ${m[0]}',
    ], isEmpty);
  });
}

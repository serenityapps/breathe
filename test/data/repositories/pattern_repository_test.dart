import 'package:breathe/data/codecs/pattern_codecs.dart';
import 'package:breathe/data/repositories/pattern_repository.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

BreathPattern _p(String id, {String name = 'Calm'}) => BreathPattern.custom(
  id: id,
  name: name,
  inMs: 6000,
  holdFullMs: 0,
  outMs: 6000,
  holdEmptyMs: 0,
);

void main() {
  group('pref key contracts', () {
    test('breathe.v1.patterns', () async {
      await expectPrefKeyContract(
        patternsKey,
        appKey: 'breathe',
        samples: [
          [_p('a')],
          [_p('a'), _p('b', name: '')],
          <BreathPattern>[],
        ],
        corrupt: ['{"a":1}', 'not json', '3', 3, true],
      );
    });

    test('breathe.v1.lengths', () async {
      await expectPrefKeyContract(
        lengthsKey,
        appKey: 'breathe',
        samples: [
          {'box': const SessionLength.minutes(6)},
          {
            'box': const SessionLength.cycles(10),
            'resonant': const SessionLength.minutes(60),
          },
          <String, SessionLength>{},
        ],
        corrupt: ['[1]', 'not json', 3],
      );
    });

    test('breathe.v1.last', () async {
      await expectPrefKeyContract(
        lastKey,
        appKey: 'breathe',
        samples: ['resonant', 'box'],
        corrupt: [3, true],
      );
    });
  });

  group('PrefsPatternRepository', () {
    late KeyValueStores stores;
    Prefs prefs() => Prefs(appKey: 'breathe', stores: stores);
    setUp(() => stores = memoryKeyValueStores());

    test('first launch: no custom patterns, Box last, default lengths', () {
      final repo = PrefsPatternRepository(prefs());
      expect(repo.custom.value, isEmpty);
      expect(repo.last, Presets.box);
      expect(repo.lengthFor(Presets.box), const SessionLength.minutes(4));
      expect(
        repo.lengthFor(Presets.fourSevenEight),
        const SessionLength.cycles(4),
      );
    });

    test('custom patterns survive a relaunch, capped at 10 (F15)', () async {
      final repo = PrefsPatternRepository(prefs());
      final many = [for (var i = 0; i < 11; i++) _p('p$i')];
      expect(await repo.replaceCustom(many), isA<Ok<void>>());
      expect(repo.custom.value, hasLength(maxCustomPatterns));
      final again = PrefsPatternRepository(prefs());
      expect(again.custom.value.map((p) => p.id).last, 'p9');
      expect(again.byId('p3'), _p('p3'));
      expect(again.byId('478'), Presets.fourSevenEight);
      expect(again.byId('gone'), isNull);
    });

    test('a length is saved per pattern', () async {
      final repo = PrefsPatternRepository(prefs());
      await repo.saveLength(Presets.resonant, const SessionLength.cycles(27));
      await repo.saveLength(Presets.box, const SessionLength.minutes(10));
      final again = PrefsPatternRepository(prefs());
      expect(
        again.lengthFor(Presets.resonant),
        const SessionLength.cycles(27),
      );
      expect(again.lengthFor(Presets.box), const SessionLength.minutes(10));
      expect(again.lengthFor(Presets.sigh), const SessionLength.minutes(5));
    });

    test(
      'the last pattern survives; a deleted one falls back to Box',
      () async {
        final repo = PrefsPatternRepository(prefs());
        await repo.replaceCustom([_p('mine')]);
        await repo.saveLast(_p('mine'));
        expect(PrefsPatternRepository(prefs()).last, _p('mine'));
        await repo.replaceCustom(const []);
        expect(PrefsPatternRepository(prefs()).last, Presets.box);
        await repo.saveLast(Presets.sigh);
        expect(PrefsPatternRepository(prefs()).last, Presets.sigh);
      },
    );

    test(
      'a failed write is returned; the change stays for this session',
      () async {
        final repo = PrefsPatternRepository(prefs());
        (stores.backedUp as MemoryKeyValueStore).writeError = Exception('full');
        expect(await repo.replaceCustom([_p('a')]), isA<Error<void>>());
        expect(repo.custom.value, [_p('a')]);
        expect(
          await repo.saveLength(Presets.box, const SessionLength.minutes(9)),
          isA<Error<void>>(),
        );
        expect(repo.lengthFor(Presets.box), const SessionLength.minutes(9));
        expect(await repo.saveLast(Presets.sigh), isA<Error<void>>());
        expect(repo.last, Presets.sigh);
      },
    );
  });
}

import 'package:breathe/data/codecs/pattern_codecs.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';

BreathPattern _p(String id, {String name = 'Calm', int inMs = 6000}) =>
    BreathPattern.custom(
      id: id,
      name: name,
      inMs: inMs,
      holdFullMs: 0,
      outMs: 6000,
      holdEmptyMs: 0,
    );

Map<String, Object?> _json(String id, {Object? v = 1, Object? steps}) => {
  'v': v,
  'id': id,
  'name': 'n',
  'steps':
      steps ??
      [
        {'kind': 'inhale', 'ms': 4000},
        {'kind': 'holdFull', 'ms': 0},
        {'kind': 'exhale', 'ms': 4000},
        {'kind': 'holdEmpty', 'ms': 0},
      ],
};

void main() {
  group('patterns', () {
    test('round-trip through version 1 JSON', () {
      final p = _p('a');
      expect(patternToJson(p), {
        'v': 1,
        'id': 'a',
        'name': 'Calm',
        'steps': [
          {'kind': 'inhale', 'ms': 6000},
          {'kind': 'holdFull', 'ms': 0},
          {'kind': 'exhale', 'ms': 6000},
          {'kind': 'holdEmpty', 'ms': 0},
        ],
      });
      expect(patternFromJson(patternToJson(p)), p);
      final unnamed = BreathPattern(id: 'u', steps: p.steps);
      expect(patternToJson(unnamed)['name'], '');
    });

    test('anything that is not a valid custom pattern reads as null', () {
      for (final bad in <Object?>[
        null,
        'x',
        [1],
        _json('a', v: 2),
        _json(''),
        {..._json('a'), 'id': 3},
        {..._json('a'), 'name': 3},
        {..._json('a'), 'name': 'x' * 41}, // over the name field's 40
        {..._json('a'), 'steps': 'x'},
        _json('a', steps: ['x']),
        _json(
          'a',
          steps: [
            {'kind': 'breathe', 'ms': 4000},
          ],
        ),
        _json(
          'a',
          steps: [
            {'kind': 'inhale', 'ms': '4000'},
          ],
        ),
        _json(
          'a',
          steps: [
            {'kind': 'inhale', 'ms': -1},
          ],
        ),
        _json('a', steps: <Object?>[]),
        _json(
          'a',
          steps: [
            {'kind': 'inhale', 'ms': 0},
          ],
        ),
        // Valid JSON, but out of the editor's ranges.
        _json(
          'a',
          steps: [
            {'kind': 'inhale', 'ms': 500},
            {'kind': 'holdFull', 'ms': 0},
            {'kind': 'exhale', 'ms': 4000},
            {'kind': 'holdEmpty', 'ms': 0},
          ],
        ),
      ]) {
        expect(patternFromJson(bad), isNull, reason: '$bad');
      }
    });

    test('the list drops bad entries, repeats and those past 10', () {
      final good = [for (var i = 0; i < 12; i++) patternToJson(_p('p$i'))];
      final result = patternsFromJson([
        good[0],
        _json('bad', v: 9),
        good[0],
        ...good.skip(1),
      ]);
      final list = (result as Ok<List<BreathPattern>>).value;
      expect(list.map((p) => p.id), [for (var i = 0; i < 10; i++) 'p$i']);
      expect(() => list.add(_p('x')), throwsUnsupportedError);
      expect(
        (patternsFromJson(<Object?>[]) as Ok<List<BreathPattern>>).value,
        isEmpty,
      );
    });

    test('a list is required', () {
      expect(patternsFromJson({'a': 1}), isA<Error<List<BreathPattern>>>());
      expect(patternsFromJson(null), isA<Error<List<BreathPattern>>>());
    });
  });

  group('lengths', () {
    test('round-trip', () {
      const l = SessionLength.cycles(27);
      expect(lengthToJson(l), {'mode': 'cycles', 'value': 27});
      expect(lengthFromJson(lengthToJson(l)), l);
      expect(
        lengthFromJson(lengthToJson(const SessionLength.minutes(60))),
        const SessionLength.minutes(60),
      );
    });

    test('out of range or malformed reads as null', () {
      for (final bad in <Object?>[
        null,
        3,
        {'mode': 'hours', 'value': 3},
        {'mode': 'minutes', 'value': '3'},
        {'mode': 'minutes', 'value': 0},
        {'mode': 'minutes', 'value': 61},
        {'mode': 'cycles', 'value': 201},
      ]) {
        expect(lengthFromJson(bad), isNull, reason: '$bad');
      }
    });

    test('the map drops bad entries and needs a map', () {
      final result = lengthsFromJson({
        'box': {'mode': 'minutes', 'value': 6},
        'resonant': {'mode': 'cycles', 'value': 0},
        '': {'mode': 'cycles', 'value': 3},
      });
      final map = (result as Ok<Map<String, SessionLength>>).value;
      expect(map, {'box': const SessionLength.minutes(6)});
      expect(
        () => map['x'] = const SessionLength.cycles(1),
        throwsUnsupportedError,
      );
      expect(lengthsFromJson([1]), isA<Error<Map<String, SessionLength>>>());
      expect(
        (lengthsFromJson(
          <String, Object?>{},
        ) as Ok<Map<String, SessionLength>>).value,
        isEmpty,
      );
    });
  });
}

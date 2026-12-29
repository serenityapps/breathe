import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:flutter_test/flutter_test.dart';

BreathPattern _custom(int inMs, int h1, int outMs, int h2, {String? name}) =>
    BreathPattern.custom(
      id: 'c',
      name: name ?? 'Mine',
      inMs: inMs,
      holdFullMs: h1,
      outMs: outMs,
      holdEmptyMs: h2,
    );

void main() {
  group('BreathStepKind', () {
    test('inhale, top-up and exhale move the guide; holds rest', () {
      expect(
        [for (final k in BreathStepKind.values) k.moves],
        [true, true, false, true, false],
      );
    });
  });

  group('BreathStep', () {
    test('is a value in whole milliseconds', () {
      const s = BreathStep(BreathStepKind.inhale, 5500);
      expect(s.duration, const Duration(milliseconds: 5500));
      expect(s, const BreathStep(BreathStepKind.inhale, 5500));
      expect(
        s.hashCode,
        const BreathStep(BreathStepKind.inhale, 5500).hashCode,
      );
      expect(s, isNot(const BreathStep(BreathStepKind.exhale, 5500)));
      expect(s, isNot(const BreathStep(BreathStepKind.inhale, 5000)));
      expect(s.toString(), 'BreathStep(inhale, 5500 ms)');
    });
  });

  group('PresetId', () {
    test('finds presets by their stored id', () {
      for (final p in PresetId.values) {
        expect(PresetId.byId(p.id), p);
      }
      expect(PresetId.fourSevenEight.id, '478');
      expect(PresetId.byId('nope'), isNull);
    });
  });

  group('BreathPattern', () {
    test('cycle length, breaths per minute and active steps', () {
      final p = _custom(6000, 0, 6000, 0);
      expect(p.cycleMs, 12000);
      expect(p.breathsPerMinute, 5);
      expect(p.activeSteps.map((s) => s.kind), [
        BreathStepKind.inhale,
        BreathStepKind.exhale,
      ]);
      expect(p.msOf(BreathStepKind.exhale), 6000);
      expect(p.msOf(BreathStepKind.topUp), 0);
      expect(p.isPreset, isFalse);
      expect(Presets.box.isPreset, isTrue);
    });

    test('needs at least one step with a length and none negative', () {
      expect(
        () => BreathPattern(id: 'x', steps: const []),
        throwsArgumentError,
      );
      expect(
        () => BreathPattern(
          id: 'x',
          steps: const [BreathStep(BreathStepKind.inhale, 0)],
        ),
        throwsArgumentError,
      );
      expect(
        () => BreathPattern(
          id: 'x',
          steps: const [
            BreathStep(BreathStepKind.inhale, 1000),
            BreathStep(BreathStepKind.exhale, -1),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('steps are unmodifiable', () {
      final p = _custom(4000, 0, 4000, 0);
      expect(
        () => p.steps.add(const BreathStep(BreathStepKind.inhale, 1)),
        throwsUnsupportedError,
      );
    });

    test('a custom pattern within the editor ranges is valid', () {
      expect(_custom(4000, 4000, 4000, 4000).validate(), isNull);
      expect(_custom(1000, 0, 1000, 0).validate(), isNull);
      expect(_custom(20000, 20000, 20000, 20000).validate(), isNull);
      expect(_custom(1000, 0, 1000, 0, name: 'x' * 40).validate(), isNull);
      expect(_custom(1000, 0, 1000, 0, name: '').validate(), isNull);
    });

    test('presets are never checked against the editor ranges', () {
      for (final p in Presets.all) {
        expect(p.validate(), isNull);
      }
    });

    test('names each problem', () {
      expect(_custom(500, 0, 1000, 500).validate(), PatternProblem.inTooShort);
      expect(_custom(1000, 0, 0, 1000).validate(), PatternProblem.outTooShort);
      expect(
        _custom(1250, 0, 1000, 0).validate(),
        PatternProblem.stepOutOfRange,
      );
      expect(
        _custom(20500, 0, 1000, 0).validate(),
        PatternProblem.stepOutOfRange,
      );
      expect(
        _custom(1000, 0, 1000, 0, name: 'x' * 41).validate(),
        PatternProblem.nameTooLong,
      );
      // Counted as the name field counts: an emoji with a skin tone (4 code
      // units) is one character.
      expect(_custom(1000, 0, 1000, 0, name: '👍🏽' * 40).validate(), isNull);
      expect(
        _custom(1000, 0, 1000, 0, name: '👍🏽' * 41).validate(),
        PatternProblem.nameTooLong,
      );
      expect(
        BreathPattern(
          id: 'c',
          name: 'n',
          steps: const [
            BreathStep(BreathStepKind.inhale, 2000),
            BreathStep(BreathStepKind.exhale, 2000),
          ],
        ).validate(),
        PatternProblem.shape,
      );
      expect(
        BreathPattern(
          id: 'c',
          name: 'n',
          steps: const [
            BreathStep(BreathStepKind.inhale, 2000),
            BreathStep(BreathStepKind.topUp, 1000),
            BreathStep(BreathStepKind.exhale, 2000),
            BreathStep(BreathStepKind.holdEmpty, 0),
          ],
        ).validate(),
        PatternProblem.shape,
      );
    });

    test('the shortest valid cycle is 2 s', () {
      final tooShort = BreathPattern(
        id: 'c',
        name: 'n',
        steps: const [
          BreathStep(BreathStepKind.inhale, 1000),
          BreathStep(BreathStepKind.holdFull, 0),
          BreathStep(BreathStepKind.exhale, 1000),
          BreathStep(BreathStepKind.holdEmpty, 0),
        ],
      );
      expect(tooShort.cycleMs, BreathPattern.minCycleMs);
      expect(tooShort.validate(), isNull);
      expect(BreathPattern.minCycleMs, 2 * BreathPattern.minBreathMs);
    });

    test('copyWith keeps what it is not given', () {
      final p = _custom(4000, 4000, 4000, 4000);
      final renamed = p.copyWith(name: 'Calm');
      expect(renamed.name, 'Calm');
      expect(renamed.steps, p.steps);
      expect(renamed.id, p.id);
      final longer = p.copyWith(
        steps: const [
          BreathStep(BreathStepKind.inhale, 5000),
          BreathStep(BreathStepKind.holdFull, 0),
          BreathStep(BreathStepKind.exhale, 5000),
          BreathStep(BreathStepKind.holdEmpty, 0),
        ],
      );
      expect(longer.name, 'Mine');
      expect(longer.cycleMs, 10000);
      expect(Presets.box.copyWith().preset, PresetId.box);
    });

    test('equality covers id, name, preset and steps', () {
      final a = _custom(4000, 4000, 4000, 4000);
      expect(a, _custom(4000, 4000, 4000, 4000));
      expect(a.hashCode, _custom(4000, 4000, 4000, 4000).hashCode);
      expect(a, isNot(_custom(4000, 4000, 4000, 3500)));
      expect(a, isNot(a.copyWith(name: 'Other')));
      expect(a, isNot(Presets.box));
      expect(a.toString(), 'BreathPattern(c, Mine, 4000-4000-4000-4000)');
      expect(
        Presets.box.toString(),
        'BreathPattern(box, box, 4000-4000-4000-4000)',
      );
    });
  });
}

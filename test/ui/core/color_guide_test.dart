import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/ui/core/color_guide.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_time/serenity_time.dart';
import 'package:serenity_time/testing.dart';
import 'package:serenity_ui/serenity_ui.dart';

/// Every preset and a few custom colours the sliders can make, the
/// extremes included.
const _colors = <Color>[
  ...SerenityPresetColors.all,
  Color(0xFFFF0000),
  Color(0xFFFFFF00),
  Color(0xFF00FF00),
  Color(0xFF0000FF),
  Color(0xFF00FFFF),
  Color(0xFFFFFFFF),
  Color(0xFF000000),
  Color(0xFF808080),
  Color(0xFF1A0A2E),
  Color(0xFFFFE4F0),
];

double _lightness(Color c) => HSLColor.fromColor(c).lightness;

/// The fill a [ColorGuide] paints now.
Color _fill(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ColorGuideFill,
    ),
  );
  return (paint.painter! as ColorGuideFill).fill;
}

void main() {
  group('GuideTint', () {
    test('keeps the hue and saturation, lightness 20 % to 70 % in light and '
        '12 % to 55 % in dark', () {
      const ocean = SerenityPresetColors.ocean;
      final hsl = HSLColor.fromColor(ocean);
      for (final (dark, low, high) in [
        (false, GuideTint.lightSchemeDark, GuideTint.lightSchemeBright),
        (true, GuideTint.darkSchemeDark, GuideTint.darkSchemeBright),
      ]) {
        final out = HSLColor.fromColor(GuideTint.fill(ocean, 0, dark: dark));
        final full = HSLColor.fromColor(GuideTint.fill(ocean, 1, dark: dark));
        expect(out.lightness, closeTo(low, 0.005));
        expect(full.lightness, closeTo(high, 0.005));
        for (final c in [out, full]) {
          expect(c.hue, closeTo(hsl.hue, 1.5));
          expect(c.saturation, closeTo(hsl.saturation, 0.02));
        }
        // Out of range is clamped; translucent input is made opaque.
        expect(
          GuideTint.fill(ocean, 2, dark: dark),
          GuideTint.fill(ocean, 1, dark: dark),
        );
        expect(
          GuideTint.fill(ocean.withValues(alpha: 0.2), -1, dark: dark),
          GuideTint.fill(ocean, 0, dark: dark),
        );
      }
      expect(GuideTint.fill(ocean, 0.5, dark: false).a, 1);
    });

    test('brighter with the level, never darker, for every colour', () {
      for (final c in _colors) {
        for (final dark in [false, true]) {
          var last = -1.0;
          for (var i = 0; i <= 100; i++) {
            final l = GuideTint.fill(c, i / 100, dark: dark).computeLuminance();
            expect(l, greaterThanOrEqualTo(last - 1e-9), reason: '$c at $i');
            last = l;
          }
        }
      }
    });

    test('text on the fill meets 4.5:1 at both ends and every level in '
        'between, for every preset and custom colour, in both schemes', () {
      for (final c in _colors) {
        for (final dark in [false, true]) {
          for (var i = 0; i <= 100; i++) {
            final fill = GuideTint.fill(c, i / 100, dark: dark);
            final fg = GuideTint.foreground(fill);
            expect(
              GuideTint.contrast(fg, fill),
              greaterThanOrEqualTo(4.5),
              reason: '$c at ${i / 100}${dark ? ', dark' : ''}',
            );
          }
        }
      }
    });

    test('contrast is symmetric, 21:1 for black on white, 1:1 for itself', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      expect(GuideTint.contrast(black, white), closeTo(21, 1e-9));
      expect(GuideTint.contrast(white, black), closeTo(21, 1e-9));
      expect(GuideTint.contrast(white, white), 1);
    });

    test('the theme over the fill: clear backgrounds, every text role in the '
        'foreground, the filled button readable', () {
      final base = SerenityThemeData.resolve(
        brightness: Brightness.light,
        highContrast: false,
      );
      for (final fg in [const Color(0xFF000000), const Color(0xFFFFFFFF)]) {
        final t = GuideTint.theme(base, fg);
        final c = t.colors;
        expect(c.background.a, 0);
        expect(c.surface.a, 0);
        for (final role in [
          c.onBackground,
          c.onSurface,
          c.onSurfaceMuted,
          c.primary,
          c.outline,
          c.focus,
          c.gaugeNeedle,
        ]) {
          expect(role, fg);
        }
        expect(GuideTint.contrast(c.onPrimary, c.primary), closeTo(21, 1e-9));
        expect(t.typography, base.typography);
        expect(c.scrim, base.colors.scrim);
        expect(c.chartSeries1, base.colors.chartSeries1);
      }
    });
  });

  group('ColorGuide on a FakeClock', () {
    final box = SessionPlanner.plan(Presets.box, const SessionLength.cycles(2));
    late FakeClock fake;

    Future<SegmentClock> pump(
      WidgetTester tester, {
      bool linear = false,
      Brightness brightness = Brightness.light,
      bool animating = true,
      SessionPlan? plan,
    }) async {
      final segments = (plan ?? box).segments;
      fake = FakeClock();
      final clock = SegmentClock(clock: fake, segments: segments)..start();
      addTearDown(clock.dispose);
      await tester.pumpWidget(
        SerenityTheme(
          data: SerenityThemeData.resolve(
            brightness: brightness,
            highContrast: false,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ColorGuide(
              segments: segments,
              position: () => clock.position,
              animating: animating,
              color: SerenityPresetColors.ocean,
              linear: linear,
              child: Builder(
                builder: (context) => Text(
                  'Breathe in',
                  style: TextStyle(
                    color: SerenityTheme.of(context).colors.onBackground,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return clock;
    }

    Future<double> lightnessAfter(WidgetTester tester, int ms) async {
      fake.elapse(Duration(milliseconds: ms));
      await tester.pump(const Duration(milliseconds: 16));
      return _lightness(_fill(tester));
    }

    Color textColor(WidgetTester tester) =>
        tester.widget<Text>(find.text('Breathe in')).style!.color!;

    testWidgets('rises during the inhale, flat in the holds, falls during '
        'the exhale, then cycles', (tester) async {
      await pump(tester);
      final samples = <double>[_lightness(_fill(tester))];
      // 100 ms steps over two whole cycles (32 s).
      for (var i = 0; i < 320; i++) {
        samples.add(await lightnessAfter(tester, 100));
      }
      double at(int ms) => samples[ms ~/ 100];
      expect(at(0), closeTo(GuideTint.lightSchemeDark, 0.005));
      // Never back, and clearly up over every half second (8-bit colour
      // can round a 100 ms step at the ends of the ease away).
      for (var ms = 100; ms <= 4000; ms += 100) {
        expect(at(ms), greaterThanOrEqualTo(at(ms - 100)), reason: 'in $ms');
        if (ms >= 500) expect(at(ms), greaterThan(at(ms - 500)));
      }
      expect(at(4000), closeTo(GuideTint.lightSchemeBright, 0.005));
      for (var ms = 4100; ms < 8000; ms += 100) {
        expect(at(ms), at(4000), reason: 'hold full at $ms');
      }
      for (var ms = 8100; ms <= 12000; ms += 100) {
        expect(at(ms), lessThanOrEqualTo(at(ms - 100)), reason: 'out $ms');
        if (ms >= 8500) expect(at(ms), lessThan(at(ms - 500)));
      }
      for (var ms = 12100; ms < 16000; ms += 100) {
        expect(at(ms), at(12000), reason: 'hold empty at $ms');
      }
      // The second cycle repeats the first.
      for (var ms = 0; ms < 16000; ms += 100) {
        expect(at(ms + 16000), closeTo(at(ms), 1e-9), reason: 'cycle 2 $ms');
      }
    });

    testWidgets('eases: slow at the ends of a phase, fastest mid-phase; '
        'linear with Reduce Motion', (tester) async {
      await pump(tester);
      final a = await lightnessAfter(tester, 500);
      final b = await lightnessAfter(tester, 1500);
      final c = await lightnessAfter(tester, 500);
      // 0 → 0.5 s moves less than 2 → 2.5 s.
      expect(a - GuideTint.lightSchemeDark, lessThan(c - b));

      await pump(tester, linear: true);
      final steps = <double>[_lightness(_fill(tester))];
      for (var i = 0; i < 4; i++) {
        steps.add(await lightnessAfter(tester, 1000));
      }
      const range = GuideTint.lightSchemeBright - GuideTint.lightSchemeDark;
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i] - steps[i - 1], closeTo(range / 4, 0.005));
      }
    });

    testWidgets('the text follows the fill and stays 4.5:1 on every frame', (
      tester,
    ) async {
      await pump(tester);
      final seen = <Color>{};
      for (var i = 0; i < 160; i++) {
        await lightnessAfter(tester, 100);
        final fill = _fill(tester);
        final text = textColor(tester);
        seen.add(text);
        expect(text, GuideTint.foreground(fill));
        expect(GuideTint.contrast(text, fill), greaterThanOrEqualTo(4.5));
      }
      // Ocean is dark at the start and light at the top: both inks show.
      expect(seen, {const Color(0xFFFFFFFF), const Color(0xFF000000)});
    });

    testWidgets('the fastest pattern the editor allows (1 s in, 1 s out, no '
        'holds) swings at most once a second, never 3 times', (tester) async {
      final fastest = SessionPlanner.plan(
        BreathPattern.custom(
          id: 'f',
          name: '',
          inMs: BreathPattern.minBreathMs,
          holdFullMs: 0,
          outMs: BreathPattern.minBreathMs,
          holdEmptyMs: 0,
        ),
        const SessionLength.cycles(10),
      );
      await pump(tester, plan: fastest);
      final samples = <double>[_fill(tester).computeLuminance()];
      for (var i = 0; i < 1250; i++) {
        fake.elapse(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
        samples.add(_fill(tester).computeLuminance());
      }
      // Turns: where the luminance changes direction, per second of run.
      final turns = <int>[];
      var direction = 0;
      for (var i = 1; i < samples.length; i++) {
        final d = (samples[i] - samples[i - 1]).sign.toInt();
        if (d != 0 && d != direction) {
          if (direction != 0) turns.add(i * 16);
          direction = d;
        }
      }
      expect(turns, isNotEmpty);
      for (var second = 0; second < 20; second++) {
        final inSecond = turns
            .where((ms) => ms >= second * 1000 && ms < (second + 1) * 1000)
            .length;
        expect(inSecond, lessThanOrEqualTo(1), reason: 'second $second');
      }
    });

    testWidgets('dark schemes use the dimmer range', (tester) async {
      await pump(tester, brightness: Brightness.dark);
      expect(
        _lightness(_fill(tester)),
        closeTo(GuideTint.darkSchemeDark, 0.005),
      );
      expect(
        await lightnessAfter(tester, 5000),
        closeTo(GuideTint.darkSchemeBright, 0.005),
      );
    });

    testWidgets('not animating: one still frame; the ticker starts and stops '
        'with it', (tester) async {
      final clock = await pump(tester, animating: false);
      final before = _lightness(_fill(tester));
      fake.elapse(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_lightness(_fill(tester)), before);
      expect(tester.hasRunningAnimations, isFalse);
      clock.pause();
      await tester.pumpWidget(const SizedBox());
    });
  });
}

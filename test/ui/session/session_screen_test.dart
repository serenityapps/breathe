import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/ui/core/breath_guide.dart';
import 'package:breathe/ui/core/color_guide.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/goldens.dart';
import '../../../testing/pseudo/pseudo.dart';

/// Home with [settings] and Box at [cycles] cycles, then Start.
Future<AppDependencies> _startFromHome(
  WidgetTester tester, {
  BreatheSettings settings = const BreatheSettings(leadIn: false),
  int cycles = 2,
  Locale locale = const Locale('en'),
  AudioEngineFactory? audio,
  AudibleSession? audible,
}) async {
  final d = audio == null
      ? fakeDependencies(clock: FakeClock(), audible: audible)
      : fakeDependencies(clock: FakeClock(), audio: audio, cues: null);
  await d.settings.save(settings);
  await d.patterns.saveLength(Presets.box, SessionLength.cycles(cycles));
  await tester.pumpWidget(BreatheApp(locale: locale, dependencies: d));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(RegExp(r'^(Start|Começar)$')));
  await _frames(tester);
  return d;
}

/// The guide animates while a session runs, so tests pump frames instead
/// of settling.
Future<void> _frames(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Moves the session's clock and lets the screen catch up.
Future<void> _elapse(
  WidgetTester tester,
  AppDependencies d,
  Duration by,
) async {
  (d.clock as FakeClock).elapse(by);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

/// The live region's label, or null.
String? _live(WidgetTester tester) {
  final finder = find.byWidgetPredicate(
    (w) => w is Semantics && (w.properties.liveRegion ?? false),
  );
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Semantics>(finder.first).properties.label;
}

void main() {
  testWidgets('label and countdown change at the boundary (F4)', (
    tester,
  ) async {
    final d = await _startFromHome(tester);
    expect(find.text('Breathe in'), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
    expect(find.text('Cycle 1 of 2'), findsOneWidget);
    expect(find.text('0:28 left'), findsOneWidget);
    await _elapse(tester, d, const Duration(milliseconds: 3999));
    expect(find.text('Breathe in'), findsOneWidget);
    expect(find.text('0:01'), findsOneWidget);
    await _elapse(tester, d, const Duration(milliseconds: 1));
    expect(find.text('Hold'), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
    await _elapse(tester, d, const Duration(seconds: 4));
    expect(find.text('Breathe out'), findsOneWidget);
    expect(find.text('0:20 left'), findsOneWidget);
    await expectAccessible(tester);
  });

  testWidgets('the live region changes exactly once per boundary; the '
      'countdown is never live (F16)', (tester) async {
    final d = await _startFromHome(tester);
    final heard = <String?>[_live(tester)];
    for (var i = 0; i < 34; i++) {
      await _elapse(tester, d, const Duration(milliseconds: 500));
      final now = _live(tester);
      if (now != heard.last) heard.add(now);
    }
    expect(heard, [
      'Breathe in, 4 seconds',
      'Hold, 4 seconds',
      'Breathe out, 4 seconds',
      'Hold, 4 seconds',
      'Breathe in, 4 seconds',
    ]);
    final readout = tester.getSemantics(
      find.bySemanticsLabel(RegExp('left in Breathe in, cycle 2 of 2')),
    );
    expect(readout.flagsCollection.isLiveRegion, isFalse);
    // 17 s in: 1 s into cycle 2's breath in.
    expect(readout.label, '3 seconds left in Breathe in, cycle 2 of 2');
  });

  testWidgets('the lead-in reads Get ready 3-2-1', (tester) async {
    final d = await _startFromHome(
      tester,
      settings: const BreatheSettings(),
    );
    expect(find.text('Get ready'), findsOneWidget);
    expect(find.text('0:03'), findsOneWidget);
    expect(find.text('Cycle 1 of 2'), findsNothing);
    expect(
      find.bySemanticsLabel('3 seconds left in Get ready'),
      findsOneWidget,
    );
    await _elapse(tester, d, const Duration(seconds: 3));
    expect(find.text('Breathe in'), findsOneWidget);
  });

  testWidgets('Pause, Resume and a tap on the guide (F6)', (tester) async {
    final d = await _startFromHome(tester);
    await tester.tap(find.bySemanticsLabel('Pause').last);
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
    expect(tester.widget<BreathGuide>(find.byType(BreathGuide)).dimmed, isTrue);
    await expectAccessible(tester);
    await _elapse(tester, d, const Duration(seconds: 10));
    expect(find.text('0:28 left'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Resume'));
    await _frames(tester);
    expect(find.text('Paused'), findsNothing);
    await tester.tap(find.byType(BreathGuide));
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('Stop at 1:10 shows Stopped with Undo; Undo runs on from 1:10 '
      'in the same phase (F6)', (tester) async {
    final d = await _startFromHome(tester, cycles: 15);
    await _elapse(tester, d, const Duration(seconds: 70));
    // Cycle 5: in from 1:04, hold from 1:08.
    expect(find.text('Hold'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Stopped · 1:10'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await _frames(tester);
    expect(find.text('Hold'), findsOneWidget);
    expect(find.text('Stopped · 1:10'), findsNothing);
    expect(find.text('2:46 left'), findsOneWidget);
  });

  testWidgets('the end state: Done · 0:28 · 2 cycles, Again, Close (F12)', (
    tester,
  ) async {
    final d = await _startFromHome(tester);
    await _elapse(tester, d, const Duration(seconds: 28));
    await tester.pumpAndSettle();
    expect(find.text('Done · 0:28 · 2 cycles'), findsOneWidget);
    expect(find.text('Again'), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.text('Again'));
    await _frames(tester);
    expect(find.text('Breathe in'), findsOneWidget);
    expect(find.text('0:28 left'), findsOneWidget);
    await _elapse(tester, d, const Duration(seconds: 28));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('Again after Stop starts over', (tester) async {
    final d = await _startFromHome(tester);
    await _elapse(tester, d, const Duration(seconds: 6));
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Again'));
    await _frames(tester);
    expect(find.text('0:28 left'), findsOneWidget);
  });

  testWidgets('sounds off: the screen-stays-on note (F10)', (tester) async {
    await _startFromHome(
      tester,
      settings: const BreatheSettings(leadIn: false, volume: 0),
    );
    expect(
      find.text('Sounds are off, so the screen stays on'),
      findsOneWidget,
    );
  });

  testWidgets('sound on but no audio: says so and keeps the screen on '
      '(F10)', (tester) async {
    final d = await _startFromHome(
      tester,
      settings: const BreatheSettings(leadIn: false, keepScreenOn: false),
      audio: FakeAudioEngineFactory(
        clock: FakeClock(),
        failWith: const AudioEngineUnavailable('no device'),
      ),
    );
    await _frames(tester);
    expect(
      find.text('Sound isn’t available, so the screen stays on'),
      findsOneWidget,
    );
    expect(d.screenAwake, isA<FakeScreenAwake>());
    expect((d.screenAwake as FakeScreenAwake).isOn, isTrue);
  });

  testWidgets('screen-off playback refused: the screen stays on and the '
      'session says why (F9)', (tester) async {
    final audible = FakeAudibleSession()
      ..startError = const BackgroundPlaybackUnavailable('no service');
    await _startFromHome(
      tester,
      settings: const BreatheSettings(leadIn: false, keepScreenOn: false),
      audible: audible,
    );
    expect(
      find.text('The screen stays on so the sounds keep playing'),
      findsOneWidget,
    );
  });

  testWidgets('Reduce Motion or Guide = Bar draws the bar (F5)', (
    tester,
  ) async {
    await _startFromHome(
      tester,
      settings: const BreatheSettings(leadIn: false, guide: GuideStyle.bar),
    );
    expect(
      tester.widget<BreathGuide>(find.byType(BreathGuide)).mode,
      BreathGuideMode.bar,
    );
  });

  group('Guide = Color', () {
    const color = BreatheSettings(
      leadIn: false,
      guide: GuideStyle.color,
      guideColor: 0xFF2A8C82,
    );

    Color fill(WidgetTester tester) {
      final paint = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is ColorGuideFill,
        ),
      );
      return (paint.painter! as ColorGuideFill).fill;
    }

    Color ink(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;

    testWidgets('the whole screen is the guide: brighter in, flat holds, '
        'darker out; the text follows and the phases are still spoken', (
      tester,
    ) async {
      final d = await _startFromHome(tester, settings: color);
      expect(find.byType(BreathGuide), findsNothing);
      expect(find.byType(ColorGuide), findsOneWidget);
      expect(ink(tester, 'Breathe in'), const Color(0xFFFFFFFF));
      // The fill covers the whole screen, title bar included.
      expect(
        tester.getSize(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is ColorGuideFill,
          ),
        ),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
      final start = fill(tester).computeLuminance();
      expect(_live(tester), 'Breathe in, 4 seconds');
      await _elapse(tester, d, const Duration(seconds: 2));
      final mid = fill(tester).computeLuminance();
      expect(mid, greaterThan(start));
      await _elapse(tester, d, const Duration(seconds: 3));
      expect(_live(tester), 'Hold, 4 seconds');
      final top = fill(tester).computeLuminance();
      expect(top, greaterThan(mid));
      await _elapse(tester, d, const Duration(seconds: 2));
      expect(fill(tester).computeLuminance(), top);
      await _elapse(tester, d, const Duration(seconds: 3));
      expect(_live(tester), 'Breathe out, 4 seconds');
      expect(fill(tester).computeLuminance(), lessThan(top));
      await _elapse(tester, d, const Duration(seconds: 4));
      expect(fill(tester).computeLuminance(), closeTo(start, 1e-9));
      for (final text in ['Hold', 'Cycle 1 of 2']) {
        final c = ink(tester, text);
        expect(c, GuideTint.foreground(fill(tester)));
        expect(GuideTint.contrast(c, fill(tester)), greaterThanOrEqualTo(4.5));
      }
      // Near the top of the next inhale the text is black: Lagoon near 70 %
      // lightness is light.
      await _elapse(tester, d, const Duration(milliseconds: 5500));
      expect(ink(tester, 'Breathe in'), const Color(0xFF000000));
      await expectAccessible(tester);
    });

    testWidgets('a tap anywhere above the label pauses; paused, the colour '
        'holds still', (tester) async {
      final d = await _startFromHome(tester, settings: color);
      await _elapse(tester, d, const Duration(seconds: 1));
      await tester.tapAt(const Offset(400, 200));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Paused'), findsOneWidget);
      final still = fill(tester);
      await _elapse(tester, d, const Duration(seconds: 2));
      expect(fill(tester), still);
      await tester.tap(find.bySemanticsLabel('Resume'));
      await tester.pump(const Duration(milliseconds: 400));
      await _elapse(tester, d, const Duration(seconds: 1));
      expect(fill(tester), isNot(still));
    });

    testWidgets('Reduce Motion keeps the colour, changing at a steady pace '
        '(ADR 0005)', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _startFromHome(tester, settings: color);
      expect(find.byType(BreathGuide), findsNothing);
      expect(tester.widget<ColorGuide>(find.byType(ColorGuide)).linear, isTrue);
    });
  });

  testWidgets('with system Reduce Motion on, no shape animation (F5)', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _startFromHome(tester);
    expect(
      tester.widget<BreathGuide>(find.byType(BreathGuide)).mode,
      BreathGuideMode.bar,
    );
  });

  testWidgets('Back ends the session and clears its snapshot', (
    tester,
  ) async {
    final d = await _startFromHome(tester);
    expect(d.snapshots.read(), isNotNull);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
    expect(d.snapshots.read(), isNull);
  });

  testWidgets('no haptics while the app is in the background (F8)', (
    tester,
  ) async {
    final d = await _startFromHome(tester);
    final haptics = d.haptics as FakeHaptics;
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await _elapse(tester, d, const Duration(seconds: 5));
    expect(haptics.played, isEmpty);
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await _elapse(tester, d, const Duration(seconds: 4));
    expect(haptics.played, ['tick']);
  });

  testWidgets('a restored session says where it picked up (F14)', (
    tester,
  ) async {
    final clock = FakeClock();
    final d = fakeDependencies(clock: clock);
    final session = d.sessions.start(
      Presets.box,
      const SessionLength.minutes(4),
    );
    clock.elapse(const Duration(seconds: 20));
    await session.checkpoint();
    session.dispose();
    await tester.pumpWidget(
      BreatheApp(locale: const Locale('en'), dependencies: d),
    );
    await tester.pumpAndSettle();
    expect(find.text('Picked up where you left off'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Resume'));
    await _frames(tester);
    expect(find.text('Picked up where you left off'), findsNothing);
  });

  testWidgets('speaks pt', (tester) async {
    await _startFromHome(tester, locale: const Locale('pt'));
    expect(find.text('Inspire'), findsOneWidget);
    expect(find.text('Ciclo 1 de 2'), findsOneWidget);
    expect(find.text('faltam 0:28'), findsOneWidget);
  });

  // Goldens: the shape at 0, 2 and 4 s into a 4 s inhale (F4), the bar
  // guide (F5), paused, and the end state (F12).
  Future<void> Function(WidgetTester) startAt(
    Duration at, {
    String start = 'Start',
  }) => (tester) async {
    final d = tester.widget<BreatheApp>(find.byType(BreatheApp)).dependencies;
    // At 2× text Start is below the fold.
    await tester.scrollUntilVisible(
      find.text(start),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(start));
    // Let the page transition finish (frames, not the session's clock).
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    (d.clock as FakeClock).elapse(at);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
  };

  AppDependencies noLeadIn({BreatheSettings? settings}) {
    final d = fakeDependencies();
    unawaited(
      d.settings.save(settings ?? const BreatheSettings(leadIn: false)),
    );
    return d;
  }

  testAppGoldens(
    'session, 2 s into the inhale',
    file: 'session_inhale_2s',
    dependencies: noLeadIn,
    settle: false,
    act: startAt(const Duration(seconds: 2)),
  );
  testAppGoldens(
    'session, tablet',
    file: 'session_inhale_2s',
    variants: tabletVariant(),
    dependencies: noLeadIn,
    settle: false,
    act: startAt(const Duration(seconds: 2)),
  );
  for (final (name, at) in [
    ('session_inhale_0s', Duration.zero),
    ('session_inhale_4s', const Duration(seconds: 4)),
  ]) {
    testAppGoldens(
      name,
      file: name,
      variants: ValueVariant({GoldenVariant.dark}),
      dependencies: noLeadIn,
      settle: false,
      act: startAt(at),
    );
  }
  testAppGoldens(
    'bar guide',
    file: 'session_bar',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: () => noLeadIn(
      settings: const BreatheSettings(leadIn: false, guide: GuideStyle.bar),
    ),
    settle: false,
    act: startAt(const Duration(seconds: 6)),
  );
  // The colour guide (Ocean) near the top of the inhale, in the hold and
  // halfway out.
  for (final (name, at) in [
    ('session_color_in', const Duration(milliseconds: 3600)),
    ('session_color_hold', const Duration(seconds: 6)),
    ('session_color_out', const Duration(seconds: 10)),
  ]) {
    testAppGoldens(
      name,
      file: name,
      variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
      dependencies: () => noLeadIn(
        settings: const BreatheSettings(
          leadIn: false,
          guide: GuideStyle.color,
        ),
      ),
      settle: false,
      act: startAt(at),
    );
  }
  testAppGoldens(
    'paused',
    file: 'session_paused',
    variants: ValueVariant({GoldenVariant.dark}),
    dependencies: noLeadIn,
    settle: false,
    act: (tester) async {
      await startAt(const Duration(seconds: 9))(tester);
      await tester.tap(find.bySemanticsLabel('Pause').last);
      await tester.pumpAndSettle();
    },
  );
  testAppGoldens(
    'end state',
    file: 'session_done',
    dependencies: noLeadIn,
    settle: false,
    act: (tester) async {
      await startAt(const Duration(minutes: 4))(tester);
      await tester.pump(const Duration(milliseconds: 400));
    },
  );
  // D33: the pseudo-locales on the session screen, 2 s into the inhale.
  testAppGoldens(
    'session: pseudo-locale en-XA',
    file: 'session_pseudo',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.light2x}),
    localizationsDelegates: pseudoDelegates(rtl: false),
    dependencies: noLeadIn,
    settle: false,
    act: startAt(const Duration(seconds: 2), start: pseudo('Start')),
  );
  testAppGoldens(
    'session: pseudo-RTL ar-XB',
    file: 'session_pseudo_rtl',
    variants: ValueVariant({GoldenVariant.light}),
    localizationsDelegates: pseudoDelegates(rtl: true),
    dependencies: () => noLeadIn(
      settings: const BreatheSettings(leadIn: false, guide: GuideStyle.bar),
    ),
    settle: false,
    act: startAt(const Duration(seconds: 6), start: pseudo('Start')),
  );
  testAppGoldens(
    'stopped, with the Undo toast',
    file: 'session_stopped',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: noLeadIn,
    settle: false,
    act: (tester) async {
      await startAt(const Duration(seconds: 70))(tester);
      await tester.tap(find.bySemanticsLabel('Stop'));
      await tester.pump(const Duration(milliseconds: 400));
    },
  );
  testAppGoldens(
    'lead-in: Get ready',
    file: 'session_lead_in',
    variants: ValueVariant({GoldenVariant.light}),
    settle: false,
    act: startAt(const Duration(seconds: 1)),
  );
}

import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/ui/settings/view_models/session_settings_view_model.dart';
import 'package:breathe/ui/settings/widgets/session_settings_rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/goldens.dart';
import '../../../testing/pseudo/pseudo.dart';

Future<void> _openSettings(
  WidgetTester tester,
  AppDependencies d, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(BreatheApp(locale: locale, dependencies: d));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(SettingsButton));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Settings › Help and about › Help and tips.
Future<void> _openTips(
  WidgetTester tester,
  String helpAndAbout,
  String tips,
) async {
  await tester.scrollUntilVisible(
    find.text(helpAndAbout),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await _tap(tester, find.text(helpAndAbout));
  await _tap(tester, find.text(tips));
}

void main() {
  group('SessionSettingsViewModel', () {
    test('reads the settings, saves each change once, follows other '
        'changes', () async {
      final d = fakeDependencies();
      final vm = SessionSettingsViewModel(settings: d.settings);
      addTearDown(vm.dispose);
      expect(vm.guide, GuideStyle.shape);
      expect(vm.leadIn, isTrue);
      expect(vm.keepScreenOn, isTrue);
      var notified = 0;
      vm
        ..addListener(() => notified++)
        ..setGuide(GuideStyle.bar)
        ..setLeadIn(false)
        ..setKeepScreenOn(false);
      expect(
        d.settings.settings.value,
        const BreatheSettings(
          guide: GuideStyle.bar,
          leadIn: false,
          keepScreenOn: false,
        ),
      );
      expect(notified, 3);
      // The same value again saves nothing.
      vm
        ..setGuide(GuideStyle.bar)
        ..setLeadIn(false)
        ..setKeepScreenOn(false);
      expect(notified, 3);
      // Sound cues changing elsewhere shows too.
      await d.settings.save(d.settings.settings.value.copyWith(volume: 0.2));
      expect(notified, 4);
      expect(vm.guide, GuideStyle.bar);
      // The colour guide's colour, saved opaque.
      expect(vm.guideColor, SerenityPresetColors.ocean);
      vm.setGuideColor(const Color(0x80C97B94));
      expect(d.settings.settings.value.guideColor, 0xFFC97B94);
      expect(vm.guideColor, const Color(0xFFC97B94));
      expect(notified, 5);
    });
  });

  testWidgets('Settings has 5 Session rows (Guide color hidden until Color) '
      'and core’s 4: 9 rows at most (D15)', (
    tester,
  ) async {
    await _openSettings(tester, fakeDependencies());
    expect(find.text('Session'), findsOneWidget);
    expect(find.text('Sound cues'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
    expect(find.text('Shape'), findsOneWidget);
    expect(find.text('Lead-in'), findsOneWidget);
    expect(
      find.text('3 seconds to get ready before the first breath'),
      findsOneWidget,
    );
    expect(find.text('Keep screen on'), findsOneWidget);
    final screen = tester.widget<SettingsScreen>(find.byType(SettingsScreen));
    expect(SettingsScreen.appRowCount(screen.appSections), 5);
    expect(find.text('Guide color'), findsNothing);
    // Three of the app's rows and core's four are SettingsRows; Sound cues
    // is the volume slider.
    await tester.scrollUntilVisible(
      find.text('Help and about'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SettingsRow, skipOffstage: false), findsNWidgets(7));
    await expectAccessible(tester);
  });

  testWidgets('Guide: Shape or Bar from a sheet; closing it changes '
      'nothing (F5)', (tester) async {
    final d = fakeDependencies();
    await _openSettings(tester, d);
    await _tap(tester, find.text('Guide'));
    expect(find.text('Bar'), findsOneWidget);
    expect(find.text('Reduce Motion is on'), findsNothing);
    await expectAccessible(tester);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(d.settings.settings.value.guide, GuideStyle.shape);
    await _tap(tester, find.text('Guide'));
    await _tap(tester, find.text('Bar'));
    expect(d.settings.settings.value.guide, GuideStyle.bar);
    expect(find.text('Bar'), findsOneWidget, reason: 'the row’s value');
  });

  testWidgets('with Reduce Motion on, Guide says "Bar (Reduce Motion is on)" '
      'and the sheet says why', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final d = fakeDependencies();
    await _openSettings(tester, d);
    expect(find.text('Bar (Reduce Motion is on)'), findsOneWidget);
    await _tap(tester, find.text('Guide'));
    expect(
      find.text(
        'Reduce Motion is on in your phone’s settings, so sessions show the '
        'bar instead of the shape, and the color changes at a steady pace.',
      ),
      findsOneWidget,
    );
    // The choice is still kept for when Reduce Motion is off.
    await _tap(tester, find.text('Bar'));
    expect(d.settings.settings.value.guide, GuideStyle.bar);
    expect(find.text('Bar (Reduce Motion is on)'), findsOneWidget);
    // Color stays Color (ADR 0005), and the row says Reduce Motion is on.
    await _tap(tester, find.text('Guide'));
    await _tap(tester, find.text('Color'));
    expect(d.settings.settings.value.guide, GuideStyle.color);
    expect(find.text('Color (Reduce Motion is on)'), findsOneWidget);
    expect(find.text('Guide color'), findsOneWidget);
  });

  testWidgets('Guide = Color shows Guide color; its sheet picks a preset or '
      'a custom colour, saved when the change ends', (tester) async {
    final d = fakeDependencies();
    await _openSettings(tester, d);
    await _tap(tester, find.text('Guide'));
    expect(find.text('Color'), findsOneWidget);
    await _tap(tester, find.text('Color'));
    expect(d.settings.settings.value.guide, GuideStyle.color);
    expect(find.text('Color'), findsOneWidget, reason: 'the row’s value');
    expect(find.text('Guide color'), findsOneWidget);
    expect(find.text('Ocean'), findsOneWidget, reason: 'the default');
    final screen = tester.widget<SettingsScreen>(find.byType(SettingsScreen));
    expect(SettingsScreen.appRowCount(screen.appSections), 5);
    await tester.scrollUntilVisible(
      find.text('Help and about'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SettingsRow, skipOffstage: false), findsNWidgets(8));
    await tester.scrollUntilVisible(
      find.text('Guide color'),
      -100,
      scrollable: find.byType(Scrollable).first,
    );

    await _tap(tester, find.text('Guide color'));
    expect(find.byType(SerenityColorPicker), findsOneWidget);
    expect(
      find.text(
        'The screen fills with this color: brighter as you breathe in, '
        'darker as you breathe out.',
      ),
      findsOneWidget,
    );
    await expectAccessible(tester);
    await tester.tap(find.bySemanticsLabel('Rose'));
    await tester.pumpAndSettle();
    expect(d.settings.settings.value.guideColor, 0xFFC97B94);
    // A custom colour: one step of the hue slider, saved as it ends.
    final hue = find.semantics.byLabel(RegExp('^Hue'));
    tester.semantics.increase(hue);
    await tester.pumpAndSettle();
    final custom = d.settings.settings.value.guideColor;
    expect(custom, isNot(0xFFC97B94));
    expect(custom >> 24, 0xFF, reason: 'opaque');
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Custom ('), findsOneWidget);
    // Back to Shape: the row goes; the colour is kept.
    await _tap(tester, find.text('Guide'));
    await _tap(tester, find.text('Shape'));
    expect(find.text('Guide color'), findsNothing);
    expect(d.settings.settings.value.guideColor, custom);
  });

  test('GuideColorRow names presets and custom colours', () async {
    final core = await CoreLocalizations.delegate.load(const Locale('pt'));
    expect(
      GuideColorRow.nameOf(core, SerenityPresetColors.sage),
      core.calmColors[2].name,
    );
    expect(
      GuideColorRow.nameOf(core, const Color(0xFF1040E0)),
      core.colorPickerLabels.customName(
        core.colorPickerLabels.family(ColorFamily.blue),
      ),
    );
  });

  testWidgets('Lead-in off: Start goes straight to the first breath (F3)', (
    tester,
  ) async {
    final d = fakeDependencies();
    await _openSettings(tester, d);
    await _tap(tester, find.text('Lead-in'));
    expect(d.settings.settings.value.leadIn, isFalse);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Lead-in'))),
      isSemantics(
        label: 'Lead-in, 3 seconds to get ready before the first breath',
        hasToggledState: true,
        isToggled: false,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Get ready'), findsNothing);
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('Keep screen on is a switch, saved (F11)', (tester) async {
    final d = fakeDependencies();
    await _openSettings(tester, d);
    expect(
      find.text('During a session. With sound cues off, it always stays on.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Keep screen on'));
    expect(d.settings.settings.value.keepScreenOn, isFalse);
    await _tap(tester, find.text('Keep screen on'));
    expect(d.settings.settings.value.keepScreenOn, isTrue);
  });

  for (final (locale, helpAndAbout, tips, safety, box) in [
    (
      'en',
      'Help and about',
      'Help and tips',
      'If you feel dizzy or short of breath, stop and breathe normally. '
          'Breathe is a timer, not medical advice.',
      'Breathe in for 4 seconds, hold for 4, breathe out for 4 and hold for '
          '4, then again.',
    ),
    (
      'pt',
      'Ajuda e sobre',
      'Ajuda e dicas',
      'Se você sentir tontura ou falta de ar, pare e respire normalmente. '
          'O Respirar é um timer, não um conselho médico.',
      'Inspire por 4 segundos, segure por 4, expire por 4 e segure por 4; '
          'depois, de novo.',
    ),
    (
      'es',
      'Ayuda e información',
      'Ayuda y consejos',
      'Si sientes mareo o falta de aire, detente y respira con normalidad. '
          'Respirar es un temporizador, no un consejo médico.',
      'Inhala durante 4 segundos, sostén 4, exhala 4 y sostén 4; luego, otra '
          'vez.',
    ),
  ]) {
    testWidgets('Help shows the safety line first, in $locale (F18)', (
      tester,
    ) async {
      await _openSettings(tester, fakeDependencies(), locale: Locale(locale));
      await _openTips(tester, helpAndAbout, tips);
      expect(find.text(safety), findsOneWidget);
      expect(find.text(box), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(safety)).dy,
        lessThan(tester.getTopLeft(find.text(box)).dy),
      );
      await expectAccessible(tester);
    });
  }

  testWidgets('Help lists every preset, custom patterns, the screen off and '
      'why there are no streaks', (tester) async {
    await _openSettings(tester, fakeDependencies());
    await _openTips(tester, 'Help and about', 'Help and tips');
    for (final title in [
      'Safety',
      'Box breathing',
      '4-7-8 breathing',
      'Resonant breathing',
      'Double-inhale sigh',
      'Your own patterns',
      'With the screen off',
      'Why there are no streaks',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(title), findsOneWidget);
    }
  });

  testAppGoldens(
    'Settings with the Session rows',
    file: 'settings',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    act: (tester) async {
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
    },
  );
  AppDependencies withColor() {
    final d = fakeDependencies();
    unawaited(
      d.settings.save(
        const BreatheSettings(
          guide: GuideStyle.color,
          guideColor: 0xFF2A8C82,
        ),
      ),
    );
    return d;
  }

  testAppGoldens(
    'Settings with Guide = Color and its Guide color row',
    file: 'settings_color',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: withColor,
    act: (tester) async {
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
    },
  );
  testAppGoldens(
    'the Guide color sheet',
    file: 'guide_color_sheet',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    dependencies: withColor,
    act: (tester) async {
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guide color'));
    },
  );
  testAppGoldens(
    'Help and tips',
    file: 'help',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    act: (tester) async {
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Help and about'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Help and about'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Help and tips'));
    },
  );
  // D33: Settings with core's rows in the pseudo-locales.
  for (final (file, rtl) in [
    ('settings_pseudo', false),
    ('settings_pseudo_rtl', true),
  ]) {
    testAppGoldens(
      'Settings: ${rtl ? 'pseudo-RTL ar-XB' : 'pseudo-locale en-XA'}',
      file: file,
      variants: ValueVariant({GoldenVariant.light}),
      localizationsDelegates: pseudoDelegates(rtl: rtl),
      act: (tester) async {
        await tester.tap(find.byType(SettingsButton));
        await tester.pumpAndSettle();
      },
    );
  }
}

import 'dart:async';

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/home/widgets/home_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/pseudo/pseudo.dart';
import '../../../testing/word_breaks.dart';

/// BRE-11: at 2× text on the narrowest phone (320 dp, D40), no text on any
/// screen breaks inside a word ("Breath / e in") or overflows, in en, pt,
/// es and the pseudo-locales (en-XA longer, ar-XB right to left). The view
/// is tall so every row is laid out at once.
void main() {
  setUpAll(loadSerenityFonts);

  AppDependencies withPatterns() {
    final d = fakeDependencies();
    unawaited(d.settings.save(const BreatheSettings(leadIn: false)));
    unawaited(
      d.patterns.replaceCustom([
        BreathPattern.custom(
          id: 'a',
          name: 'Evening wind-down',
          inMs: 4000,
          holdFullMs: 2000,
          outMs: 6000,
          holdEmptyMs: 0,
        ),
      ]),
    );
    return d;
  }

  for (final tag in ['en', 'pt', 'es', 'en-XA', 'ar-XB']) {
    testWidgets('$tag: every screen at 2× text, 320 dp wide', (tester) async {
      applyVariant(tester, GoldenVariant.light2x);
      tester.view.physicalSize = const Size(320, 2400);
      final d = withPatterns();
      await tester.pumpWidget(
        BreatheApp(
          locale: localeOfTag(tag),
          localizationsDelegates: delegatesForTag(tag),
          dependencies: d,
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(HomeScreen));
      final l = AppLocalizations.of(context);
      final core = CoreLocalizations.of(context);
      final broken = <String>[];
      void check(String where) {
        for (final text in midWordBreaks(tester)) {
          broken.add('$where: "$text"');
        }
      }

      check('Home, minutes');
      await tester.tap(find.text(l.lengthCycles));
      await tester.pumpAndSettle();
      check('Home, cycles');
      await tester.tap(find.text(l.lengthMinutes));
      await tester.pumpAndSettle();

      // The custom list, a row's menu, Rename, the editor.
      await tester.tap(find.byType(SerenityChip).last);
      await tester.pumpAndSettle();
      check('custom list');
      await tester.tap(
        find.bySemanticsLabel(l.patternOptions('Evening wind-down')),
      );
      await tester.pumpAndSettle();
      check('row menu');
      await tester.tap(find.text(l.renameTitle).last);
      await tester.pumpAndSettle();
      check('rename');
      await tester.tap(find.text(l.editorCancel).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SerenityChip).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.customNew));
      await tester.pumpAndSettle();
      check('editor');
      await tester.tap(find.text(l.editorCancel).last);
      await tester.pumpAndSettle();

      // The session: running, paused, stopped, the end state.
      await tester.tap(find.byType(SerenityChip).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.startButton));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final clock = d.clock as FakeClock..elapse(const Duration(seconds: 2));
      await tester.pump();
      check('session, running');
      await tester.tap(find.bySemanticsLabel(core.transportPause).last);
      await tester.pump(const Duration(milliseconds: 400));
      check('session, paused');
      await tester.tap(find.bySemanticsLabel(core.transportStop));
      await tester.pump(const Duration(milliseconds: 400));
      check('session, stopped');
      await tester.tap(find.text(l.againButton));
      await tester.pump();
      clock.elapse(const Duration(minutes: 4));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      check('session, done');
      await tester.tap(find.text(core.close));
      await tester.pumpAndSettle();

      // Settings and Help and tips.
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      check('settings');
      // Guide: its sheet, then Color, its row and the Guide color sheet.
      await tester.tap(find.text(l.settingsGuide));
      await tester.pumpAndSettle();
      check('guide sheet');
      await tester.tap(find.text(l.guideColor).last);
      await tester.pumpAndSettle();
      check('settings, Guide = Color');
      await tester.tap(find.text(l.settingsGuideColor));
      await tester.pumpAndSettle();
      check('guide color sheet');
      await tester.tap(find.bySemanticsLabel(core.close).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(core.helpAndAbout));
      await tester.pumpAndSettle();
      await tester.tap(find.text(core.helpAndTips));
      await tester.pumpAndSettle();
      check('help');

      // The session with the colour guide, text on the fill.
      while (find.byType(HomeScreen).hitTestable().evaluate().isEmpty) {
        await tester.tap(find.bySemanticsLabel(core.back).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(SerenityChip).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.startButton));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      clock.elapse(const Duration(seconds: 3));
      await tester.pump();
      check('session, colour guide');
      expect(broken, isEmpty, reason: tag);
    });
  }
}

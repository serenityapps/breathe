import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/ui/settings/view_models/sound_cues_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_cue_player.dart';
import '../../../testing/fakes/fake_dependencies.dart';
import '../../../testing/goldens.dart';

/// A [CuePlayer] whose Test can't play (no audio engine).
final class _NoSound implements CuePlayer {
  @override
  Future<Result<void>> schedule(List<PlannedCue> cues) async =>
      const Result.error(AudioEngineUnavailable('none'));

  @override
  Future<void> cancelPending() async {}

  @override
  Future<Result<void>> test(double volume) async =>
      const Result.error(AudioEngineUnavailable('none'));
}

Future<void> _openSettings(WidgetTester tester, AppDependencies d) async {
  await tester.pumpWidget(
    BreatheApp(locale: const Locale('en'), dependencies: d),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Settings'));
  await tester.pumpAndSettle();
}

void main() {
  group('SoundCuesViewModel', () {
    test('preview follows a drag; save writes the setting', () async {
      final prefs = memoryPrefs(appKey: appKey);
      final settings = PrefsSettingsRepository(prefs);
      final cues = FakeCuePlayer(FakeClock());
      final vm = SoundCuesViewModel(settings: settings, cues: cues);
      addTearDown(vm.dispose);
      var notified = 0;
      vm.addListener(() => notified++);
      expect(vm.volume, BreatheSettings.defaultVolume);
      expect(vm.off, isFalse);
      vm
        ..preview(.4)
        ..preview(.4);
      expect(notified, 1);
      expect(settings.settings.value.volume, .6, reason: 'not saved yet');
      await vm.save(.4);
      expect(settings.settings.value.volume, .4);
      expect(prefs.read(settingsKey).volume, .4);
      await vm.save(.4); // unchanged: nothing more to write
      await vm.save(0);
      expect(vm.off, isTrue);
      await vm.test();
      expect(cues.tests, isEmpty, reason: 'nothing to hear at 0 %');
      await vm.save(.8);
      vm.testNow();
      await Future<void>.delayed(Duration.zero);
      expect(cues.tests, [.8]);
      expect(vm.testFailed, isFalse);
    });

    test('a Test that can’t play says so until one plays', () async {
      final settings = PrefsSettingsRepository(memoryPrefs(appKey: appKey));
      final vm = SoundCuesViewModel(settings: settings, cues: _NoSound());
      addTearDown(vm.dispose);
      await vm.test();
      expect(vm.testFailed, isTrue);
      await vm.test();
      expect(vm.testFailed, isTrue);
    });
  });

  testWidgets('Settings › Session › Sound cues: slider, Test and the '
      'sounds-off note (F7, F10)', (tester) async {
    final clock = FakeClock();
    final cues = FakeCuePlayer(clock);
    final d = fakeDependencies(clock: clock, cues: cues);
    await _openSettings(tester, d);
    expect(find.text('Session'), findsOneWidget);
    expect(find.text('Sound cues'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    final slider = tester.getSemantics(find.bySemanticsLabel('Sound cues'));
    expect(slider.value, '60 percent');
    expect(find.text('Appearance'), findsOneWidget, reason: 'core rows follow');
    await expectAccessible(tester);

    await tester.tap(find.bySemanticsLabel('Test sound cues'));
    await tester.pump();
    expect(cues.tests, [.6]);

    await tester.tap(find.bySemanticsLabel('Decrease Sound cues'));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(d.settings.settings.value.volume, .5);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel('Decrease Sound cues'));
      await tester.pumpAndSettle();
    }
    expect(d.settings.settings.value.volume, 0);
    expect(
      find.text('Off. The screen stays on during a session.'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Test sound cues'));
    await tester.pump();
    expect(cues.tests, [.6], reason: 'Test is disabled at 0 %');
  });

  testWidgets('a Test that can’t play shows a note', (tester) async {
    await _openSettings(tester, fakeDependencies(cues: _NoSound()));
    await tester.tap(find.bySemanticsLabel('Test sound cues'));
    await tester.pumpAndSettle();
    expect(find.text('Sound isn’t available right now'), findsOneWidget);
  });

  testAppGoldens(
    'Settings with the Sound cues row',
    file: 'settings',
    variants: ValueVariant({GoldenVariant.light, GoldenVariant.dark}),
    act: (tester) async {
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
    },
  );
}

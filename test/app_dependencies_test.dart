import 'package:breathe/app_dependencies.dart';
import 'package:breathe/data/repositories/pattern_repository.dart';
import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/data/services/engine_cue_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_ui/serenity_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds the real repositories and services over the prefs', () {
    final clock = FakeClock();
    final dependencies = AppDependencies.create(
      prefs: memoryPrefs(appKey: appKey),
      clock: clock,
      store: FakeSupporterStore(),
    );
    expect(dependencies.patterns, isA<PrefsPatternRepository>());
    expect(dependencies.settings, isA<PrefsSettingsRepository>());
    expect(dependencies.snapshots, isA<PrefsSessionSnapshotRepository>());
    expect(dependencies.cues, isA<EngineCuePlayer>());
    expect(dependencies.screenAwake, isA<WakelockScreenAwake>());
    expect(dependencies.ids, isA<SecureIdGenerator>());
    expect(dependencies.haptics, isA<SystemHaptics>());
    expect(dependencies.clock, same(clock));
    expect(dependencies.haptics.available, hasHaptics);
    expect(dependencies.supportPolicy.cardEnabled, supporterCard);
    expect(dependencies.launcher, isA<SafeLauncher>());
    expect(dependencies.clipboard, isA<SystemClipboardService>());
    expect(dependencies.appearance.value, SerenityAppearance.system);
    expect(appKey, 'breathe');
    expect(appId, 'org.serenityapps.breathe');
  });

  test('about and shell services name the app', () {
    final dependencies = AppDependencies.create(
      prefs: memoryPrefs(appKey: appKey),
      clock: FakeClock(),
      store: FakeSupporterStore(),
    );
    final about = dependencies.about('Breathe');
    expect(about.appName, 'Breathe');
    expect(about.appId, appId);
    expect(about.sourceUrl, sourceUrl);
    final shell = dependencies.shell('Breathe');
    expect(shell.about.appName, 'Breathe');
    expect(shell.support, same(dependencies.supporter));
    expect(shell.appearance, same(dependencies.appearance));
    expect(shell.haptics, same(dependencies.haptics));
  });
}

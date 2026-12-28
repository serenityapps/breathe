import 'package:breathe/app_dependencies.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

/// [AppDependencies] for tests: memory prefs, a [FakeClock], a
/// [FakeSupporterStore], fake haptics, screen, links and clipboard, seeded
/// ids; [cues] defaults to the silent player (pass a `FakeCuePlayer` to see
/// the cues).
AppDependencies fakeDependencies({
  FakeClock? clock,
  SupporterStore? store,
  Prefs? prefs,
  CuePlayer cues = const SilentCuePlayer(),
  Haptics? haptics,
  ScreenAwake? screenAwake,
}) => AppDependencies.create(
  prefs: prefs ?? memoryPrefs(appKey: appKey),
  clock: clock ?? FakeClock(),
  store: store ?? FakeSupporterStore(),
  launcher: SafeLauncher(port: FakeUrlLauncherPort()),
  clipboard: FakeClipboardService(),
  haptics: haptics ?? FakeHaptics(),
  screenAwake: screenAwake ?? FakeScreenAwake(),
  cues: cues,
  ids: SeededIdGenerator(),
);

/// Prefs on which [SupportPromptPolicy] is eligible today ([clock]'s day):
/// 10 minutes of use, three sessions on two days, installed yesterday.
Future<Prefs> eligiblePrefs(FakeClock clock) async {
  final prefs = memoryPrefs(appKey: appKey);
  final yesterday = clock.now().subtract(const Duration(days: 1)).toLocal();
  final day =
      '${yesterday.year.toString().padLeft(4, '0')}-'
      '${yesterday.month.toString().padLeft(2, '0')}-'
      '${yesterday.day.toString().padLeft(2, '0')}';
  await prefs.write(SupportPromptPolicy.usageKey, 10 * 60 * 1000);
  await prefs.write(SupportPromptPolicy.sessionsKey, 3);
  await prefs.write(SupportPromptPolicy.daysKey, 2);
  await prefs.write(SupportPromptPolicy.firstDayKey, day);
  return prefs;
}

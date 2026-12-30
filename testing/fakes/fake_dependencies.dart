import 'package:breathe/app_dependencies.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/localized_media_texts.dart';
import 'package:flutter/widgets.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

/// [AppDependencies] for tests: memory prefs, a [FakeClock], a
/// [FakeSupporterStore], fake haptics, screen, links and clipboard, seeded
/// ids, a [FakeAudioEngineFactory] on the clock and a [FakeAudibleSession];
/// [cues] defaults to the silent player (pass a `FakeCuePlayer` to see the
/// cues, or null for the real `EngineCuePlayer` on the fake engine).
AppDependencies fakeDependencies({
  FakeClock? clock,
  SupporterStore? store,
  Prefs? prefs,
  CuePlayer? cues = const SilentCuePlayer(),
  AudioEngineFactory? audio,
  AudibleSession? audible,
  Haptics? haptics,
  ScreenAwake? screenAwake,
}) {
  final c = clock ?? FakeClock();
  return AppDependencies.create(
    prefs: prefs ?? memoryPrefs(appKey: appKey),
    clock: c,
    store: store ?? FakeSupporterStore(),
    launcher: SafeLauncher(port: FakeUrlLauncherPort()),
    clipboard: FakeClipboardService(),
    haptics: haptics ?? FakeHaptics(),
    screenAwake: screenAwake ?? FakeScreenAwake(),
    audio: audio ?? FakeAudioEngineFactory(clock: c),
    audible: audible ?? FakeAudibleSession(),
    cues: cues,
    ids: SeededIdGenerator(),
  );
}

/// Prefs on which [SupportPromptPolicy] is eligible today ([clock]'s day):
/// 10 minutes of use, three sessions on two days, installed yesterday.
Future<Prefs> eligiblePrefs(FakeClock clock) async {
  final prefs = memoryPrefs(appKey: appKey);
  await eligibleOn(prefs, clock);
  return prefs;
}

/// Makes [SupportPromptPolicy] eligible today on [prefs] (memory prefs
/// write at once, so this holds before the app builds).
Future<void> eligibleOn(Prefs prefs, FakeClock clock) async {
  final yesterday = clock.now().subtract(const Duration(days: 1)).toLocal();
  final day =
      '${yesterday.year.toString().padLeft(4, '0')}-'
      '${yesterday.month.toString().padLeft(2, '0')}-'
      '${yesterday.day.toString().padLeft(2, '0')}';
  await prefs.write(SupportPromptPolicy.usageKey, 10 * 60 * 1000);
  await prefs.write(SupportPromptPolicy.sessionsKey, 3);
  await prefs.write(SupportPromptPolicy.daysKey, 2);
  await prefs.write(SupportPromptPolicy.firstDayKey, day);
}

/// The lock screen's words in English.
final englishMediaTexts = LocalizedMediaTexts(
  lookupAppLocalizations(const Locale('en')),
);

import 'dart:ui' show Locale;

import 'package:breathe/data/repositories/pattern_repository.dart';
import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/data/services/engine_cue_player.dart';
import 'package:breathe/data/services/shared_audio_engine.dart';
import 'package:breathe/data/services/shared_engine_audible_session.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/domain/use_cases/session_starter.dart';
import 'package:breathe/l10n/app_localizations.dart';
import 'package:breathe/ui/core/localized_media_texts.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_core/serenity_core.dart';

/// Key prefix of this app's preferences: the last segment of the
/// `serenity.yaml` id. `serenity_tool new-app` renames it.
const appKey = 'breathe';

/// `serenity.yaml` `id`: the Android package name and the supporter
/// product's prefix (`<appId>.supporter`, PLATFORM §7.5).
const appId = 'org.serenityapps.breathe';

/// `serenity.yaml` `haptics`: whether Settings shows the Haptics row.
const hasHaptics = true;

/// `serenity.yaml` `supporter.card`: false shows no unrequested card, only
/// the Settings rows (§7.5 e).
const supporterCard = true;

/// The app's source repository, shown in Help and about.
final Uri sourceUrl = Uri.parse('https://github.com/serenityapps/breathe');

/// Everything the app's screens need, built once in `main.dart` and reached
/// through [AppScope] (ENGINEERING §4).
@immutable
final class AppDependencies {
  const AppDependencies({
    required this.patterns,
    required this.settings,
    required this.snapshots,
    required this.cues,
    required this.screenAwake,
    required this.sessions,
    required this.ids,
    required this.clock,
    required this.appearance,
    required this.haptics,
    required this.launcher,
    required this.clipboard,
    required this.supporter,
    required this.supportPolicy,
    required this.usage,
  });

  /// The real dependencies over the app's [prefs]. [store] defaults to core's
  /// [NoStoreSupporterStore]: the app sells nothing, so no supporter card and
  /// a calm Support and rate screen (PLATFORM §7.5). An app that sells the
  /// supporter purchase opts in with `serenity_billing` and passes its
  /// `InAppPurchaseSupporterStore(appId: appId)` from `main.dart` (README,
  /// "Selling the supporter purchase"); tests pass a fake. Sound goes
  /// through one [SharedAudioEngine] over [audio] (SoLoud by default; tests
  /// pass `FakeAudioEngineFactory`), with [EngineCuePlayer] unless [cues]
  /// is given, and [SharedEngineAudibleSession] over [background]
  /// (`audio_service`) unless [audible] is given. [strings] (English by
  /// default; `main.dart` passes the device's language) name the media
  /// notification's channel and buttons and fill the lock screen.
  factory AppDependencies.create({
    required Prefs prefs,
    required Clock clock,
    SupporterStore store = const NoStoreSupporterStore(),
    SafeLauncher? launcher,
    ClipboardService? clipboard,
    Haptics? haptics,
    ScreenAwake? screenAwake,
    AudioEngineFactory? audio,
    CuePlayer? cues,
    AppLocalizations? strings,
    BackgroundPlayback? background,
    AudibleSession? audible,
    IdGenerator? ids,
    bool cardEnabled = supporterCard,
  }) {
    final policy = SupportPromptPolicy(
      prefs: prefs,
      clock: clock,
      cardEnabled: cardEnabled,
    );
    final patterns = PrefsPatternRepository(prefs);
    final settings = PrefsSettingsRepository(prefs);
    final snapshots = PrefsSessionSnapshotRepository(prefs);
    final feedback =
        haptics ?? SystemHaptics(available: hasHaptics, prefs: prefs);
    final awake = screenAwake ?? WakelockScreenAwake();
    final engine = SharedAudioEngine(audio ?? SoloudAudioEngineFactory());
    final player = cues ?? EngineCuePlayer(engine, clock: clock);
    final l = strings ?? lookupAppLocalizations(const Locale('en'));
    final session =
        audible ??
        SharedEngineAudibleSession(
          engine,
          background:
              background ??
              AudioServiceBackgroundPlayback(
                channelName: l.playbackChannel,
                labels: {
                  MediaControl.play: l.mediaPlay,
                  MediaControl.pause: l.mediaPause,
                  MediaControl.stop: l.mediaStop,
                },
              ),
          screen: awake,
          clock: clock,
        );
    return AppDependencies(
      patterns: patterns,
      settings: settings,
      snapshots: snapshots,
      cues: player,
      screenAwake: awake,
      sessions: SessionStarter(
        patterns: patterns,
        settings: settings,
        services: BreathSessionServices(
          clock: clock,
          cues: player,
          haptics: feedback,
          screenAwake: awake,
          snapshots: snapshots,
          audible: session,
          mediaTexts: LocalizedMediaTexts(l),
        ),
      ),
      ids: ids ?? SecureIdGenerator(),
      clock: clock,
      appearance: AppearanceSettings(prefs),
      haptics: feedback,
      launcher: launcher ?? SafeLauncher(),
      clipboard: clipboard ?? SystemClipboardService(),
      supporter: SupporterController(store: store, prefs: prefs, clock: clock),
      supportPolicy: policy,
      usage: UsageTracker(policy, clock: clock),
    );
  }

  /// Presets, custom patterns, lengths per pattern and the last pattern.
  final PatternRepository patterns;

  /// Sound cues, Guide, Lead-in, Keep screen on.
  final SettingsRepository settings;

  /// The running session's snapshot (F14).
  final SessionSnapshotRepository snapshots;

  /// Plays the sound cues ([EngineCuePlayer]) and Settings' Test.
  final CuePlayer cues;

  /// Keeps the screen on during a session (F10, F11).
  final ScreenAwake screenAwake;

  /// Starts and restores breathing sessions.
  final SessionStarter sessions;

  /// Ids of new custom patterns.
  final IdGenerator ids;
  final Clock clock;

  /// Settings → Appearance; [SerenityShell] follows it.
  final AppearanceSettings appearance;
  final Haptics haptics;
  final SafeLauncher launcher;
  final ClipboardService clipboard;

  /// The supporter purchase: Settings → Support and rate and the card.
  final SupporterController supporter;

  /// When the unrequested supporter card may show.
  final SupportPromptPolicy supportPolicy;

  /// Counts sessions and foreground time for [supportPolicy]; `main.dart`
  /// starts it.
  final UsageTracker usage;

  /// What core's About, Diagnostics and rating rows say, with the app's
  /// localized [appName].
  AboutInfo about(String appName) =>
      AboutInfo(appName: appName, appId: appId, sourceUrl: sourceUrl);

  /// What core's Settings screens need, with the app's Help and tips
  /// ([tips], localized by the caller).
  ShellServices shell(String appName, {List<HelpTip> tips = const []}) =>
      ShellServices(
        about: about(appName),
        tips: tips,
        appearance: appearance,
        haptics: haptics,
        launcher: launcher,
        clipboard: clipboard,
        support: supporter,
      );
}

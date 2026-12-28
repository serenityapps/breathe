import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:serenity_core/serenity_core.dart';

/// Plays a session's sound cues at their planned times (breathe.md F7).
///
/// The seam for serenity_audio: once `CueScheduler` (PLT-31a) is on kit
/// main, an adapter schedules each cue on the engine clock (sample
/// accurate, offsets from one anchor) and `AudibleSession` (PLT-31b) keeps
/// it going with the screen off (BRE-7). Until then the app runs on
/// [SilentCuePlayer].
abstract interface class CuePlayer {
  /// Plays [cues], each at its offset from now, replacing anything still
  /// pending.
  Future<Result<void>> schedule(List<PlannedCue> cues);

  /// Drops every cue not yet played (pause, stop).
  Future<void> cancelPending();

  /// Plays one cue now at [volume]: Settings › Sound cues › Test, only on
  /// the user's tap (ANTI-FEATURES 26).
  Future<Result<void>> test(double volume);
}

/// A [CuePlayer] that plays nothing: the app until serenity_audio lands.
final class SilentCuePlayer implements CuePlayer {
  const SilentCuePlayer();

  @override
  Future<Result<void>> schedule(List<PlannedCue> cues) async =>
      const Result.ok(null);

  @override
  Future<void> cancelPending() async {}

  @override
  Future<Result<void>> test(double volume) async => const Result.ok(null);
}

import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:serenity_core/serenity_core.dart';

/// Plays a session's sound cues at their planned times (breathe.md F7).
///
/// The app runs on `EngineCuePlayer`, which schedules each cue on
/// serenity_audio's `CueScheduler` (sample accurate, offsets from one
/// anchor); `AudibleSession` keeps it going with the screen off (BRE-7).
/// Tests use `FakeCuePlayer`, or `EngineCuePlayer` on a fake engine.
abstract interface class CuePlayer {
  /// Plays [cues], each at its offset from now, replacing anything still
  /// pending. An error when sound can't play (the engine or a sound didn't
  /// load): the session then keeps the screen on itself (F10).
  Future<Result<void>> schedule(List<PlannedCue> cues);

  /// Drops every cue not yet played (pause, stop).
  Future<void> cancelPending();

  /// Plays one cue now at [volume]: Settings › Sound cues › Test, only on
  /// the user's tap (ANTI-FEATURES 26).
  Future<Result<void>> test(double volume);
}

/// A [CuePlayer] that plays nothing: tests that don't listen for cues.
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

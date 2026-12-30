import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:serenity_core/serenity_core.dart';

/// One cue as a [FakeCuePlayer] would play it: at monotonic time `at` since
/// the player was made (the fake engine clock, on the same clock as the
/// session, SE-54).
typedef PlayedCue = ({Duration at, BreathCueSound sound, double volume});

/// A [CuePlayer] that records what it would play, on the clock it is
/// given.
class FakeCuePlayer implements CuePlayer {
  FakeCuePlayer(Clock clock) : _engine = clock.stopwatch()..start();

  final Stopwatch _engine;

  /// Every [schedule] call, in order.
  final List<List<PlannedCue>> schedules = [];

  /// Cues still to play, at engine time.
  final List<PlayedCue> pending = [];

  int cancels = 0;
  final List<double> tests = [];

  /// The engine time now.
  Duration get engineTime => _engine.elapsed;

  @override
  Future<Result<void>> schedule(List<PlannedCue> cues) async {
    schedules.add(cues);
    final now = _engine.elapsed;
    pending
      ..clear()
      ..addAll([
        for (final c in cues)
          (at: now + c.offset, sound: c.sound, volume: c.volume),
      ]);
    return const Result.ok(null);
  }

  @override
  Future<void> cancelPending() async {
    cancels++;
    pending.clear();
  }

  @override
  Future<Result<void>> test(double volume) async {
    tests.add(volume);
    return const Result.ok(null);
  }
}

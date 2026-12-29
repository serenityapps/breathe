import 'dart:async';

import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/data/services/engine_cue_player.dart';
import 'package:breathe/data/services/shared_audio_engine.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_time/serenity_time.dart';

import '../../../testing/fakes/fake_dependencies.dart';

/// Lets futures and stream events (microtasks) run.
Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// A factory whose engine is ready only when [ready] completes.
final class _SlowFactory implements AudioEngineFactory {
  _SlowFactory(this.inner);

  final FakeAudioEngineFactory inner;
  final ready = Completer<void>();

  @override
  Future<Result<AudioEngine>> init(AudioProfile profile) async {
    await ready.future;
    return inner.init(profile);
  }
}

final class _Rig {
  _Rig() : clock = FakeClock(start: DateTime.utc(2026, 12, 29, 9)) {
    factory = FakeAudioEngineFactory(clock: clock);
    player = EngineCuePlayer(SharedAudioEngine(factory), clock: clock);
  }

  final FakeClock clock;
  late final FakeAudioEngineFactory factory;
  late final EngineCuePlayer player;

  FakeAudioEngine get engine => factory.engine!;

  /// Moves time in [step]s, so the scheduler's top-ups and the clock's
  /// boundaries fire as on a device, letting stream events through. Every
  /// time in these tests is a multiple of [step], so a boundary seen by a
  /// listener is seen at its own engine time.
  Future<void> elapse(
    Duration d, {
    Duration step = const Duration(milliseconds: 100),
  }) async {
    var left = d;
    while (left > Duration.zero) {
      final s = left < step ? left : step;
      clock.elapse(s);
      left -= s;
      await _flush();
    }
  }

  /// The sound each cue kind was loaded as.
  BreathCueSound kindOf(Sound s) =>
      cueSoundPaths.entries.firstWhere((e) => e.value == s.source).key;

  /// Voices scheduled and not cancelled: (engine ms, kind).
  List<(int, BreathCueSound)> get heard => [
    for (final v in engine.scheduled)
      if (!v.stopped) (v.at!.inMilliseconds, kindOf(v.sound!)),
  ];
}

const _cue = PlannedCue(
  offset: Duration(seconds: 1),
  sound: BreathCueSound.rise,
  volume: 0.6,
);

void main() {
  test('loads breathe’s tones and kit’s chime, then schedules on the engine '
      'clock at the cue volume', () async {
    final rig = _Rig();
    final done = await rig.player.schedule(const [
      PlannedCue(offset: Duration.zero, sound: BreathCueSound.rise, volume: .6),
      PlannedCue(
        offset: Duration(seconds: 4),
        sound: BreathCueSound.tick,
        volume: .6,
      ),
      PlannedCue(
        offset: Duration(seconds: 8),
        sound: BreathCueSound.fall,
        volume: .6,
      ),
    ]);
    expect(done, isA<Ok<void>>());
    expect(rig.engine.profile, AudioProfile.cues);
    expect(rig.engine.loaded.values.map((s) => s.source), [
      'assets/sounds/breathe_in.wav',
      'assets/sounds/breathe_out.wav',
      'assets/sounds/breathe_hold.wav',
      SerenitySounds.chime.path,
    ]);
    // 2 s horizon: the 4 s and 8 s cues wait for top-ups.
    expect(rig.heard, [(0, BreathCueSound.rise)]);
    expect(rig.engine.scheduled.single.volume, .6);
    await rig.elapse(const Duration(seconds: 9));
    expect(rig.heard, [
      (0, BreathCueSound.rise),
      (4000, BreathCueSound.tick),
      (8000, BreathCueSound.fall),
    ]);
    expect(rig.player.scheduler!.dropped, 0);
  });

  test('offsets count from the call, though loading took time', () async {
    final clock = FakeClock();
    final slow = _SlowFactory(FakeAudioEngineFactory(clock: clock));
    final player = EngineCuePlayer(SharedAudioEngine(slow), clock: clock);
    final scheduled = player.schedule(const [_cue]);
    clock.elapse(const Duration(milliseconds: 300));
    slow.ready.complete();
    await scheduled;
    // The engine clock starts at 0 when it opens, 300 ms after the call:
    // the cue 1 s after the call is 700 ms on the engine clock.
    expect(
      slow.inner.engine!.scheduled.single.at,
      const Duration(milliseconds: 700),
    );
  });

  test('a cancel or a newer schedule while loading wins', () async {
    final clock = FakeClock();
    final slow = _SlowFactory(FakeAudioEngineFactory(clock: clock));
    final player = EngineCuePlayer(SharedAudioEngine(slow), clock: clock);
    final first = player.schedule(const [_cue]);
    await player.cancelPending();
    slow.ready.complete();
    expect(await first, isA<Ok<void>>());
    expect(slow.inner.engine!.scheduled, isEmpty);
  });

  test('cancelPending silences voices that haven’t started', () async {
    final rig = _Rig();
    await rig.player.schedule(const [_cue]);
    await rig.player.cancelPending();
    expect(rig.engine.scheduled.single.stopped, isTrue);
    expect(rig.player.scheduler!.isActive, isFalse);
  });

  test('cancelPending before any schedule does nothing', () async {
    final rig = _Rig();
    await rig.player.cancelPending();
    expect(rig.factory.engines, isEmpty);
  });

  test('no engine: an error, and the next call tries again', () async {
    final rig = _Rig()
      ..factory.failWith = const AudioEngineUnavailable('no device');
    expect(await rig.player.schedule(const [_cue]), isA<Error<void>>());
    expect(await rig.player.test(.5), isA<Error<void>>());
    rig.factory.failWith = null;
    expect(await rig.player.schedule(const [_cue]), isA<Ok<void>>());
    expect(rig.engine.scheduled, hasLength(1));
  });

  test('a sound that doesn’t load: an error, the others freed', () async {
    final clock = FakeClock();
    final engine = FakeAudioEngine(profile: AudioProfile.cues, clock: clock)
      ..missingAssets.add('assets/sounds/breathe_hold.wav');
    final player = EngineCuePlayer(
      SharedAudioEngine(_Opened(engine)),
      clock: clock,
    );
    expect(await player.schedule(const [_cue]), isA<Error<void>>());
    expect(engine.loaded, isEmpty);
    expect(player.scheduler, isNull);
  });

  test('Test plays the breathe-in tone now at the given volume', () async {
    final rig = _Rig();
    expect(await rig.player.test(.3), isA<Ok<void>>());
    final played = rig.engine.starts.single;
    expect(played.at, isNull, reason: 'now, not scheduled');
    expect(played.volume, .3);
    expect(rig.kindOf(played.sound!), BreathCueSound.rise);
    // A sound the engine dropped: no voice.
    rig.engine.loaded.clear();
    expect(await rig.player.test(.3), isA<Error<void>>());
  });

  group('every cue on a phase boundary (F7, ±1 ms)', () {
    /// Box (2 cycles) through the real session on the fake engine: records
    /// the engine time of every displayed boundary.
    Future<
      ({
        _Rig rig,
        BreathSession session,
        List<(int, BreathCueSound)> boundaries,
      })
    >
    run(void Function(BreathSession s) setUp) async {
      final rig = _Rig();
      final prefs = memoryPrefs(appKey: 'breathe');
      final session = BreathSession.start(
        SessionPlanner.plan(Presets.box, const SessionLength.cycles(2)),
        settings: const BreatheSettings(),
        services: BreathSessionServices(
          clock: rig.clock,
          cues: rig.player,
          haptics: FakeHaptics(),
          screenAwake: FakeScreenAwake(),
          snapshots: PrefsSessionSnapshotRepository(prefs),
          audible: FakeAudibleSession(),
          mediaTexts: englishMediaTexts,
        ),
      );
      addTearDown(session.dispose);
      await _flush();
      final boundaries = <(int, BreathCueSound)>[
        (0, BreathCueSound.rise),
      ];
      session.segment.addListener(() {
        final tag = session.plan.segments[session.segment.value].tag;
        boundaries.add((
          rig.engine.engineTime.inMilliseconds,
          BreathCuePlanner.soundFor(tag)!,
        ));
      });
      session.status.addListener(() {
        if (session.status.value is SessionFinished) {
          boundaries.add((
            rig.engine.engineTime.inMilliseconds,
            BreathCueSound.chime,
          ));
        }
      });
      setUp(session);
      return (rig: rig, session: session, boundaries: boundaries);
    }

    test('straight through', () async {
      final r = await run((_) {});
      await r.rig.elapse(const Duration(seconds: 30));
      expect(r.session.status.value, const SessionFinished());
      expect(r.boundaries, hasLength(8));
      expect(r.rig.heard, r.boundaries);
    });

    test('through pause, resume, stop, Undo and Again', () async {
      final r = await run((_) {});
      final s = r.session;
      final rig = r.rig;
      await rig.elapse(const Duration(milliseconds: 5500));
      s.pause();
      await rig.elapse(const Duration(seconds: 7)); // paused: nothing sounds
      s.resume();
      await rig.elapse(const Duration(milliseconds: 6100));
      s.stop();
      await rig.elapse(const Duration(seconds: 3));
      s.undoStop();
      await rig.elapse(const Duration(seconds: 30));
      expect(s.status.value, const SessionFinished());
      s.again(); // back to the first inhale: the listener records it
      // The engine call runs in a microtask: on a device at once, here
      // before the fake clock moves (a cue read 50 ms late is dropped).
      await _flush();
      await rig.elapse(const Duration(seconds: 30));
      expect(r.rig.heard, r.boundaries);
      expect(rig.player.scheduler!.dropped, 0);
    });
  });

  test('the plan follows the clock through skip and extend', () async {
    // Breathe's session has no skip or extend in 1.0 (F6); the player
    // re-planned from the clock's position, as the session does on
    // resume, keeps every cue on a boundary when the clock jumps.
    final rig = _Rig();
    final segments = SessionPlanner.plan(
      Presets.box,
      const SessionLength.cycles(1),
    ).segments;
    final clock = SegmentClock(clock: rig.clock, segments: segments);
    addTearDown(clock.dispose);
    Future<void> replan() async {
      await rig.player.schedule(
        BreathCuePlanner.plan(clock, clock.position, volume: .6),
      );
    }

    final boundaries = <int>[0];
    clock.segmentChanges.listen(
      (_) => boundaries.add(rig.engine.engineTime.inMilliseconds),
    );
    clock.states.listen((state) {
      if (state is ClockFinished) {
        boundaries.add(rig.engine.engineTime.inMilliseconds);
      }
    });
    clock.start();
    await replan();
    await rig.elapse(const Duration(seconds: 1));
    clock.skip(); // to the hold at 1 s
    await replan();
    await rig.elapse(const Duration(seconds: 1));
    clock.extend(const Duration(seconds: 2)); // the hold ends at 7 s
    await replan();
    await rig.elapse(const Duration(seconds: 20));
    expect(clock.state, const ClockFinished());
    expect(boundaries, [0, 1000, 7000, 11000]);
    expect(rig.heard, [
      (0, BreathCueSound.rise),
      (1000, BreathCueSound.tick),
      (7000, BreathCueSound.fall),
      (11000, BreathCueSound.chime),
    ]);
    expect(rig.player.scheduler!.dropped, 0);
  });
}

/// A factory that hands out an already open engine.
final class _Opened implements AudioEngineFactory {
  _Opened(this.engine);

  final AudioEngine engine;

  @override
  Future<Result<AudioEngine>> init(AudioProfile profile) async =>
      Result.ok(engine);
}

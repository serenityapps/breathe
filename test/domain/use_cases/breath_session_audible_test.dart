import 'dart:async';

import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

import '../../../testing/fakes/fake_cue_player.dart';
import '../../../testing/fakes/fake_dependencies.dart';

/// Lets the clock's stream events and the session's futures run.
Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// An [AudibleSession] whose start completes only when [go] is called.
final class _SlowAudible implements AudibleSession {
  final inner = FakeAudibleSession();
  final _gate = Completer<void>();

  void go() => _gate.complete();

  @override
  Stream<SessionEvent> get events => inner.events;

  @override
  Future<Result<void>> start(
    MediaInfo info, {
    required Set<MediaControl> controls,
    bool keepAlive = false,
    ValueListenable<bool>? keepScreenOnWhile,
  }) async {
    await _gate.future;
    return inner.start(
      info,
      controls: controls,
      keepAlive: keepAlive,
      keepScreenOnWhile: keepScreenOnWhile,
    );
  }

  @override
  Future<void> update(MediaInfo info) => inner.update(info);

  @override
  Future<void> stop({Duration fade = Duration.zero}) => inner.stop(fade: fade);
}

final class _Rig {
  _Rig({AudibleSession? audible})
    : clock = FakeClock(start: DateTime.utc(2026, 12, 29, 10)),
      screen = FakeScreenAwake(),
      prefs = memoryPrefs(appKey: 'breathe') {
    this.audible = audible ?? FakeAudibleSession();
  }

  final FakeClock clock;
  final FakeScreenAwake screen;
  final Prefs prefs;
  late final AudibleSession audible;

  FakeAudibleSession get fake => switch (audible) {
    final _SlowAudible s => s.inner,
    final s => s as FakeAudibleSession,
  };

  BreathSessionServices get services => BreathSessionServices(
    clock: clock,
    cues: FakeCuePlayer(clock),
    haptics: FakeHaptics(),
    screenAwake: screen,
    snapshots: PrefsSessionSnapshotRepository(prefs),
    audible: audible,
    mediaTexts: englishMediaTexts,
  );

  BreathSession start({
    BreatheSettings settings = const BreatheSettings(leadIn: false),
    int cycles = 2,
  }) {
    final session = BreathSession.start(
      SessionPlanner.plan(
        Presets.box,
        SessionLength.cycles(cycles),
        leadIn: settings.leadIn,
      ),
      settings: settings,
      services: services,
    );
    addTearDown(session.dispose);
    return session;
  }

  Future<void> elapse(Duration d) async {
    clock.elapse(d);
    await _flush();
  }
}

void main() {
  test('Start with sound: the background session with Pause, Play and '
      'Stop, kept alive, on the lock screen (F9)', () async {
    final rig = _Rig();
    final session = rig.start();
    await _flush();
    final start = rig.fake.starts.single;
    expect(start.controls, {
      MediaControl.pause,
      MediaControl.play,
      MediaControl.stop,
    });
    expect(start.keepAlive, isTrue);
    expect(start.keepScreenOnWhile, same(session.keepsScreenOn));
    expect(
      start.info,
      const MediaInfo(
        title: 'Box breathing · Breathe in',
        subtitle: '0:28 left',
      ),
    );
    expect(rig.fake.keptAlive, isTrue);
    expect(session.audible, isTrue);
    expect(session.backgroundUnavailable.value, isFalse);

    await rig.elapse(const Duration(seconds: 1));
    expect(rig.fake.info!.subtitle, '0:27 left');
    await rig.elapse(const Duration(seconds: 3));
    expect(rig.fake.info!.title, 'Box breathing · Hold');
    expect(rig.fake.info!.subtitle, '0:24 left');
  });

  test('pause and resume show on the lock screen; the engine idles while '
      'paused', () async {
    final rig = _Rig();
    final session = rig.start();
    await rig.elapse(const Duration(seconds: 2));
    session.pause();
    await _flush();
    expect(rig.fake.info!.playing, isFalse);
    expect(rig.fake.keptAlive, isFalse);
    final updates = rig.fake.updates.length;
    await rig.elapse(const Duration(seconds: 5));
    expect(rig.fake.updates, hasLength(updates), reason: 'no ticks paused');
    session.resume();
    await _flush();
    expect(rig.fake.info!.playing, isTrue);
    expect(rig.fake.keptAlive, isTrue);
    expect(rig.fake.starts, hasLength(1));
  });

  test('lock-screen buttons pause, play and stop; Undo starts it again '
      '(F9)', () async {
    final rig = _Rig();
    final session = rig.start();
    await rig.elapse(const Duration(seconds: 1));
    rig.fake.emit(SessionEvent.pause);
    expect(session.status.value, const SessionPaused(PauseReason.user));
    rig.fake.emit(SessionEvent.play);
    expect(session.status.value, const SessionRunning());
    rig.fake
      ..emit(SessionEvent.next)
      ..emit(SessionEvent.previous)
      ..emit(SessionEvent.resumable);
    expect(session.status.value, const SessionRunning());
    rig.fake.emit(SessionEvent.stop);
    await _flush();
    expect(session.status.value, const SessionStopped());
    expect(rig.fake.running, isFalse);
    expect(rig.fake.stops, [Duration.zero]);
    expect(session.audible, isFalse);
    session.undoStop();
    await _flush();
    expect(rig.fake.running, isTrue);
    expect(rig.fake.starts, hasLength(2));
  });

  test('a call or unplugged headphones pause with the reason (F13)', () async {
    final rig = _Rig();
    final session = rig.start();
    await _flush();
    rig.fake.emit(SessionEvent.interrupted);
    expect(session.status.value, const SessionPaused(PauseReason.interrupted));
    rig.fake.emit(SessionEvent.resumable);
    expect(
      session.status.value,
      const SessionPaused(PauseReason.interrupted),
      reason: 'stays paused until the user resumes',
    );
    session.resume();
    rig.fake.emit(SessionEvent.becomingNoisy);
    expect(session.status.value, const SessionPaused(PauseReason.noisy));
  });

  test('sounds off: no background session, the screen held (F10)', () async {
    final rig = _Rig();
    final session = rig.start(
      settings: const BreatheSettings(
        leadIn: false,
        volume: 0,
        keepScreenOn: false,
      ),
    );
    await rig.elapse(const Duration(seconds: 3));
    expect(rig.fake.starts, isEmpty);
    expect(session.audible, isFalse);
    expect(rig.screen.isOn, isTrue);
  });

  test('sound on and Keep screen on off: the screen may sleep while the '
      'background session plays (F9, F11)', () async {
    final rig = _Rig();
    final session = rig.start(
      settings: const BreatheSettings(leadIn: false, keepScreenOn: false),
    );
    await _flush();
    expect(rig.screen.isOn, isFalse);
    expect(rig.fake.screenHeld, isFalse);
    expect(rig.fake.keptAlive, isTrue);
    expect(session.keepsScreenOn.value, isFalse);
  });

  test('the phone refuses the background session: the screen is held '
      '(F9)', () async {
    final rig = _Rig();
    rig.fake.startError = const BackgroundPlaybackUnavailable('no service');
    final session = rig.start(
      settings: const BreatheSettings(leadIn: false, keepScreenOn: false),
    );
    await _flush();
    expect(session.backgroundUnavailable.value, isTrue);
    expect(session.audible, isFalse);
    expect(rig.screen.isOn, isTrue);
  });

  test('one already running elsewhere is not a refusal', () async {
    final rig = _Rig();
    rig.fake.running = true;
    final session = rig.start();
    await _flush();
    expect(session.backgroundUnavailable.value, isFalse);
    expect(session.audible, isFalse);
  });

  test('the end: chime heard, then the background session ends; Again '
      'within the tail keeps it', () async {
    final rig = _Rig();
    final session = rig.start(cycles: 1);
    await rig.elapse(const Duration(seconds: 12));
    expect(session.status.value, const SessionFinished());
    expect(rig.fake.info!.playing, isFalse);
    expect(rig.fake.running, isTrue);
    await rig.elapse(const Duration(milliseconds: 1000));
    session.again();
    await _flush();
    expect(rig.fake.running, isTrue);
    expect(rig.fake.info!.playing, isTrue);
    expect(rig.fake.starts, hasLength(1));
    await rig.elapse(const Duration(seconds: 12));
    await rig.elapse(BreathSession.endTail);
    expect(rig.fake.running, isFalse);
    expect(session.audible, isFalse);
    session.close();
    expect(rig.fake.stops, hasLength(1));
  });

  test('restored: no background session until Resume', () async {
    final rig = _Rig();
    final first = rig.start();
    await rig.elapse(const Duration(seconds: 6));
    final snapshot = PrefsSessionSnapshotRepository(rig.prefs).read()!;
    first.dispose();
    await _flush();
    expect(rig.fake.running, isFalse, reason: 'dispose ends it');
    final restored = (BreathSession.restore(
      snapshot,
      first.plan,
      settings: first.settings,
      services: rig.services,
    ) as Ok<BreathSession>).value;
    addTearDown(restored.dispose);
    await _flush();
    expect(rig.fake.starts, hasLength(1));
    restored.resume();
    await _flush();
    expect(rig.fake.starts, hasLength(2));
    expect(rig.fake.info!.title, 'Box breathing · Hold');
  });

  group('while the background session is starting', () {
    test('paused meanwhile: shows paused once started', () async {
      final slow = _SlowAudible();
      final rig = _Rig(audible: slow);
      final session = rig.start()..pause();
      slow.go();
      await _flush();
      expect(session.audible, isTrue);
      expect(rig.fake.info!.playing, isFalse);
    });

    test('a second run while starting waits for it', () async {
      final slow = _SlowAudible();
      final rig = _Rig(audible: slow);
      final session = rig.start()
        ..pause()
        ..resume();
      slow.go();
      await _flush();
      expect(rig.fake.starts, hasLength(1));
      expect(session.audible, isTrue);
      expect(rig.fake.info!.playing, isTrue);
    });

    test('stopped meanwhile: ended once started', () async {
      final slow = _SlowAudible();
      final rig = _Rig(audible: slow);
      final session = rig.start()..stop();
      slow.go();
      await _flush();
      expect(session.audible, isFalse);
      expect(rig.fake.running, isFalse);
      expect(rig.fake.stops, hasLength(1));
    });

    test('finished meanwhile: ends after the tail', () async {
      final slow = _SlowAudible();
      final rig = _Rig(audible: slow);
      final session = rig.start(cycles: 1);
      await rig.elapse(const Duration(seconds: 12));
      expect(session.status.value, const SessionFinished());
      slow.go();
      await _flush();
      expect(rig.fake.running, isTrue);
      await rig.elapse(BreathSession.endTail);
      expect(rig.fake.running, isFalse);
    });

    test('disposed meanwhile: stopped once started', () async {
      final slow = _SlowAudible();
      final rig = _Rig(audible: slow);
      rig.start().dispose();
      slow.go();
      await _flush();
      expect(rig.fake.running, isFalse);
      expect(rig.fake.stops, hasLength(1));
    });

    test('disposed meanwhile and refused: nothing to stop', () async {
      final slow = _SlowAudible();
      slow.inner.startError = const BackgroundPlaybackUnavailable('no');
      final rig = _Rig(audible: slow);
      rig.start().dispose();
      slow.go();
      await _flush();
      expect(rig.fake.stops, isEmpty);
    });
  });
}

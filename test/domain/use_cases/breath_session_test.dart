import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/models/session_snapshot.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_time/serenity_time.dart';

import '../../../testing/fakes/fake_cue_player.dart';
import '../../../testing/fakes/fake_dependencies.dart';

/// Lets the clock's stream events (delivered as microtasks) arrive.
Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final class _Rig {
  _Rig({FakeHaptics? haptics})
    : clock = FakeClock(start: DateTime.utc(2026, 12, 28, 10)),
      haptics = haptics ?? FakeHaptics(),
      screen = FakeScreenAwake(),
      audible = FakeAudibleSession(),
      prefs = memoryPrefs(appKey: 'breathe') {
    cues = FakeCuePlayer(clock);
    snapshots = PrefsSessionSnapshotRepository(prefs);
  }

  final FakeClock clock;
  final FakeHaptics haptics;
  final FakeScreenAwake screen;
  final FakeAudibleSession audible;
  final Prefs prefs;
  late final FakeCuePlayer cues;
  late final PrefsSessionSnapshotRepository snapshots;

  BreathSessionServices get services => BreathSessionServices(
    clock: clock,
    cues: cues,
    haptics: haptics,
    screenAwake: screen,
    snapshots: snapshots,
    audible: audible,
    mediaTexts: englishMediaTexts,
  );

  BreathSession start(
    BreathPattern pattern,
    SessionLength length, {
    bool leadIn = false,
    BreatheSettings settings = const BreatheSettings(),
  }) {
    final session = BreathSession.start(
      SessionPlanner.plan(pattern, length, leadIn: leadIn),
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

PhaseTag _tag(BreathSession s) =>
    s.plan.segments[s.segment.value].tag as PhaseTag;

void main() {
  _statusEquality();

  test(
    'Start: running, cues from 0 s, screen kept on, snapshot saved',
    () async {
      final rig = _Rig();
      final session = rig.start(Presets.box, const SessionLength.cycles(2));
      await _flush();
      expect(session.status.value, const SessionRunning());
      expect(rig.cues.pending.map((c) => c.at.inMilliseconds), [
        0,
        4000,
        8000,
        12000,
        16000,
        20000,
        24000,
        28000,
      ]);
      expect(rig.screen.isOn, isTrue);
      expect(session.keepsScreenOn.value, isTrue);
      expect(rig.snapshots.read()?.clock.state, ClockSnapshotState.running);
      expect(session.visible, isTrue);
      expect(session.settings, const BreatheSettings());
    },
  );

  test('running → paused → resumed → finished, with haptics and cues '
      '(F6, F8, F12)', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.cycles(1));
    await rig.elapse(const Duration(seconds: 5));
    expect(_tag(session).kind, BreathStepKind.holdFull);
    expect(rig.haptics.played, ['tick']);

    session.pause();
    expect(session.status.value, const SessionPaused(PauseReason.user));
    expect(rig.cues.pending, isEmpty);
    expect(rig.cues.cancels, 1);
    await rig.elapse(const Duration(minutes: 3));
    expect(session.position.elapsedTotal, const Duration(seconds: 5));
    expect(rig.screen.isOn, isTrue, reason: 'paused still holds the screen');

    session.resume();
    expect(session.status.value, const SessionRunning());
    // Re-planned from the position: the exhale 3 s on, the chime 7 s on.
    expect(
      rig.cues.schedules.last.map((c) => (c.offset.inSeconds, c.sound)),
      [(3, BreathCueSound.fall), (7, BreathCueSound.chime)],
    );
    await rig.elapse(const Duration(seconds: 7));
    expect(session.status.value, const SessionFinished());
    expect(rig.haptics.played, ['tick', 'tick', 'success']);
    expect(rig.screen.isOn, isFalse);
    expect(rig.snapshots.read(), isNull);
  });

  test('no haptics in the background or with core Haptics off (F8)', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.cycles(1))
      ..visible = false;
    await rig.elapse(const Duration(seconds: 13));
    expect(session.status.value, const SessionFinished());
    expect(rig.haptics.played, isEmpty);

    final off = _Rig(haptics: FakeHaptics(enabled: false))
      ..start(Presets.box, const SessionLength.cycles(1));
    await off.elapse(const Duration(seconds: 13));
    expect(off.haptics.played, isEmpty);
  });

  test('Stop at 1:10 keeps the place; Undo runs on from 1:10 in the same '
      'phase (F6)', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.minutes(4));
    await rig.elapse(const Duration(seconds: 70));
    final phase = _tag(session);
    session.stop();
    expect(session.status.value, const SessionStopped());
    expect(rig.screen.isOn, isFalse);
    expect(rig.cues.pending, isEmpty);
    expect(rig.snapshots.read(), isNull);
    await rig.elapse(const Duration(seconds: 4));
    session.undoStop();
    expect(session.status.value, const SessionRunning());
    expect(session.position.elapsedTotal, const Duration(seconds: 70));
    expect(_tag(session), phase);
    expect(rig.screen.isOn, isTrue);
    expect(rig.cues.pending, isNotEmpty);
  });

  test('a paused session can be stopped; close ends it for good', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.minutes(1))
      ..pause()
      ..stop();
    expect(session.status.value, const SessionStopped());
    session.close();
    expect(session.status.value, const SessionClosed());
    expect(session.position.elapsedTotal, Duration.zero);
    expect(rig.snapshots.read(), isNull);
    await _flush();
  });

  test('commands that do not apply change nothing', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.cycles(1))
      ..resume()
      ..undoStop()
      ..close()
      ..again();
    expect(session.status.value, const SessionRunning());
    session
      ..pause()
      ..pause(reason: PauseReason.noisy);
    expect(session.status.value, const SessionPaused(PauseReason.user));
    session
      ..resume()
      ..stop()
      ..stop()
      ..pause()
      ..resume();
    expect(session.status.value, const SessionStopped());
    session
      ..close()
      ..close()
      ..stop();
    expect(session.status.value, const SessionClosed());
    await session.checkpoint();
    expect(rig.snapshots.read(), isNull);
  });

  test('Again after a stop starts over', () async {
    final rig = _Rig();
    final session = rig.start(Presets.box, const SessionLength.cycles(2));
    await rig.elapse(const Duration(seconds: 9));
    session
      ..stop()
      ..again();
    await _flush();
    expect(session.status.value, const SessionRunning());
    expect(session.position.elapsedTotal, Duration.zero);
    expect(rig.screen.isOn, isTrue);
  });

  test('Again restarts the same plan; Close after the end state', () async {
    final rig = _Rig();
    final session = rig.start(Presets.resonant, const SessionLength.cycles(1));
    await rig.elapse(const Duration(seconds: 11));
    expect(session.status.value, const SessionFinished());
    session.again();
    await _flush();
    expect(session.status.value, const SessionRunning());
    expect(session.segment.value, 0);
    expect(session.position.elapsedTotal, Duration.zero);
    expect(rig.cues.schedules.last.first.offset, Duration.zero);
    await rig.elapse(const Duration(seconds: 11));
    session.close();
    expect(session.status.value, const SessionClosed());
  });

  test('pausing right at the end finishes instead', () async {
    final rig = _Rig();
    final session = rig.start(Presets.resonant, const SessionLength.cycles(1));
    // The boundary timer hasn't fired yet when pause reads the position.
    rig.clock.elapse(const Duration(seconds: 11));
    expect(session.status.value, const SessionRunning());
    session.pause();
    await _flush();
    expect(session.status.value, const SessionFinished());
  });

  group('screen (F10, F11)', () {
    test('sounds off: held while running even with Keep screen on off, and '
        'no cue is scheduled', () async {
      final rig = _Rig();
      final session = rig.start(
        Presets.box,
        const SessionLength.cycles(1),
        settings: const BreatheSettings(volume: 0, keepScreenOn: false),
      );
      await _flush();
      expect(rig.screen.isOn, isTrue);
      expect(rig.cues.schedules, isEmpty);
      session.stop();
      expect(rig.screen.isOn, isFalse);
    });

    test('sounds on and Keep screen on off: never held', () async {
      final rig = _Rig()
        ..start(
          Presets.box,
          const SessionLength.cycles(1),
          settings: const BreatheSettings(keepScreenOn: false),
        );
      await _flush();
      expect(rig.screen.isOn, isFalse);
    });

    test('dispose releases the hold', () {
      final rig = _Rig();
      final session = BreathSession.start(
        SessionPlanner.plan(Presets.box, const SessionLength.cycles(1)),
        settings: const BreatheSettings(),
        services: rig.services,
      );
      expect(rig.screen.isOn, isTrue);
      session
        ..dispose()
        ..dispose();
      expect(rig.screen.isOn, isFalse);
    });
  });

  group('snapshots (F14)', () {
    test(
      'written every 10 s and when the app goes to the background',
      () async {
        final rig = _Rig();
        final session = rig.start(Presets.box, const SessionLength.minutes(4));
        // The 8 s boundary writes one too; its event arrives after the fake
        // elapse ends, at 9 s.
        await rig.elapse(const Duration(seconds: 9));
        expect(
          rig.snapshots.read()!.clock.elapsed,
          const Duration(seconds: 9),
        );
        await rig.elapse(const Duration(seconds: 1));
        expect(
          rig.snapshots.read()!.clock.elapsed,
          const Duration(seconds: 10),
        );
        await rig.elapse(const Duration(milliseconds: 500));
        session.visible = false;
        await _flush();
        expect(
          rig.snapshots.read()!.clock.elapsed,
          const Duration(milliseconds: 10500),
        );
        expect(
          rig.snapshots.read()!.savedAt,
          DateTime.utc(2026, 12, 28, 10, 0, 10, 500),
        );
        session.visible = false; // no change
      },
    );

    test('a failed write is logged, not thrown', () async {
      final rig = _Rig();
      final store = MemoryKeyValueStore()..writeError = Exception('full');
      final services = BreathSessionServices(
        clock: rig.clock,
        cues: rig.cues,
        haptics: rig.haptics,
        screenAwake: rig.screen,
        snapshots: PrefsSessionSnapshotRepository(
          Prefs(
            appKey: 'breathe',
            stores: KeyValueStores(
              backedUp: MemoryKeyValueStore(),
              deviceLocal: MemoryKeyValueStore(),
              session: store,
            ),
          ),
        ),
        audible: rig.audible,
        mediaTexts: englishMediaTexts,
      );
      final session = BreathSession.start(
        SessionPlanner.plan(Presets.box, const SessionLength.cycles(1)),
        settings: const BreatheSettings(),
        services: services,
      );
      addTearDown(session.dispose);
      await _flush();
      expect(Log.recent.last, contains('snapshot not saved'));
    });

    test('restore: paused where it was written, at the same phase', () async {
      final rig = _Rig();
      final first = rig.start(
        Presets.box,
        const SessionLength.minutes(4),
        leadIn: true,
      );
      // Cycle 6, 2.5 s into the exhale: lead-in 3 s + 5 cycles × 16 s + 8 s.
      await rig.elapse(const Duration(milliseconds: 3000 + 80000 + 10500));
      expect(
        _tag(first),
        const PhaseTag(
          kind: BreathStepKind.exhale,
          cycle: 6,
          cycles: 15,
        ),
      );
      first.visible = false;
      await _flush();
      final snapshot = rig.snapshots.read()!;
      first.dispose();
      await rig.elapse(const Duration(minutes: 20));

      final plan = SessionPlanner.plan(
        Presets.box,
        snapshot.length,
        leadIn: snapshot.leadIn,
      );
      final restored = (BreathSession.restore(
        snapshot,
        plan,
        settings: const BreatheSettings(),
        services: rig.services,
      ) as Ok<BreathSession>).value;
      addTearDown(restored.dispose);
      expect(restored.status.value, const SessionPaused(PauseReason.restored));
      expect(_tag(restored).kind, BreathStepKind.exhale);
      expect(_tag(restored).cycle, 6);
      expect(
        restored.position.elapsedInSegment,
        const Duration(milliseconds: 2500),
      );
      expect(rig.cues.pending, isEmpty);
      restored.resume();
      expect(rig.cues.pending.first.sound, BreathCueSound.tick);
      expect(
        rig.cues.pending.first.at - rig.cues.engineTime,
        const Duration(milliseconds: 1500),
      );
    });

    test('restore refuses old, finished or mismatched snapshots', () {
      final rig = _Rig();
      final plan = SessionPlanner.plan(
        Presets.box,
        const SessionLength.cycles(1),
      );
      SessionSnapshot snap(
        ClockSnapshot clock, {
        Duration age = Duration.zero,
      }) => SessionSnapshot(
        clock: clock,
        patternId: 'box',
        length: const SessionLength.cycles(1),
        leadIn: false,
        savedAt: rig.clock.now().toUtc().subtract(age),
      );
      final durations = [for (final s in plan.segments) s.duration];
      final paused = ClockSnapshot.of(
        state: ClockSnapshotState.paused,
        elapsed: const Duration(seconds: 1),
        wallAnchor: null,
        durations: durations,
      );
      RestoreProblem? problem(SessionSnapshot s) =>
          switch (BreathSession.restore(
            s,
            plan,
            settings: const BreatheSettings(),
            services: rig.services,
          )) {
            Ok(:final value) => () {
              value.dispose();
              return null;
            }(),
            Error(:final error) => restoreProblemOf(error),
          };
      expect(
        problem(snap(paused, age: const Duration(minutes: 61))),
        RestoreProblem.expired,
      );
      expect(problem(snap(paused, age: const Duration(minutes: 59))), isNull);
      expect(
        problem(
          snap(
            ClockSnapshot.of(
              state: ClockSnapshotState.finished,
              elapsed: plan.total,
              wallAnchor: null,
              durations: durations,
            ),
          ),
        ),
        RestoreProblem.notActive,
      );
      expect(
        problem(
          snap(
            ClockSnapshot.of(
              state: ClockSnapshotState.paused,
              elapsed: Duration.zero,
              wallAnchor: null,
              durations: const [Duration(seconds: 5)],
            ),
          ),
        ),
        RestoreProblem.mismatch,
      );
      expect(restoreProblemOf(Exception('other')), isNull);
      expect(
        (BreathSession.restore(
          snap(paused, age: const Duration(hours: 2)),
          plan,
          settings: const BreatheSettings(),
          services: rig.services,
        ) as Error<BreathSession>).error.toString(),
        'Restore failed: expired',
      );
    });
  });

  test('20 minutes on the fake clock: every cue lands on a displayed '
      'boundary within 1 ms (BRE-4)', () async {
    final rig = _Rig();
    final session = rig.start(
      Presets.resonant,
      const SessionLength.minutes(20),
      leadIn: true,
    );
    await _flush();
    final cues = [...rig.cues.pending];
    expect(cues, hasLength(session.plan.segments.length)); // − lead-in + chime
    var now = Duration.zero;
    for (final cue in cues) {
      // Just before the cue, the previous segment is still shown; at the cue
      // a new one (or the end) is.
      final before = cue.at - const Duration(milliseconds: 1);
      await rig.elapse(before - now);
      final shownBefore = session.position;
      await rig.elapse(const Duration(milliseconds: 1));
      now = cue.at;
      final shownAt = session.position;
      expect(
        shownAt.index != shownBefore.index || shownAt.finished,
        isTrue,
        reason: 'cue at ${cue.at}',
      );
      expect(
        shownAt.elapsedInSegment == Duration.zero || shownAt.finished,
        isTrue,
      );
    }
    expect(session.status.value, const SessionFinished());
    expect(cues.last.sound, BreathCueSound.chime);
    expect(cues.last.at, session.plan.total);
  });
}

void _statusEquality() {
  test('statuses compare by value', () {
    final all = <SessionStatus>[
      const SessionRunning(),
      const SessionPaused(PauseReason.user),
      const SessionPaused(PauseReason.restored),
      const SessionStopped(),
      const SessionFinished(),
      const SessionClosed(),
    ];
    for (var i = 0; i < all.length; i++) {
      for (var j = 0; j < all.length; j++) {
        expect(all[i] == all[j], i == j);
      }
    }
    expect(
      {for (final s in all) s.hashCode},
      hasLength(all.length),
    );
  });
}

import 'dart:async';

import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/session_snapshot.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_time/serenity_time.dart';

/// Why a session is paused (breathe.md §6 Session states, F13, F14).
enum PauseReason {
  /// The user paused it (button or a tap on the guide).
  user,

  /// It was restored after the app was killed ("Picked up where you left
  /// off").
  restored,

  /// A call or another app took the audio (F13, with serenity_audio).
  interrupted,

  /// Headphones were unplugged (F13, with serenity_audio).
  noisy,
}

/// What a [BreathSession] is doing.
@immutable
sealed class SessionStatus {
  const SessionStatus();
}

final class SessionRunning extends SessionStatus {
  const SessionRunning();

  @override
  bool operator ==(Object other) => other is SessionRunning;

  @override
  int get hashCode => (SessionRunning).hashCode;
}

final class SessionPaused extends SessionStatus {
  const SessionPaused(this.reason);

  final PauseReason reason;

  @override
  bool operator ==(Object other) =>
      other is SessionPaused && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}

/// Stopped by the user, with Undo still possible (F6): the clock waits where
/// it was until [BreathSession.undoStop] or [BreathSession.close].
final class SessionStopped extends SessionStatus {
  const SessionStopped();

  @override
  bool operator ==(Object other) => other is SessionStopped;

  @override
  int get hashCode => (SessionStopped).hashCode;
}

/// The last breath out is over: the end state (F12).
final class SessionFinished extends SessionStatus {
  const SessionFinished();

  @override
  bool operator ==(Object other) => other is SessionFinished;

  @override
  int get hashCode => (SessionFinished).hashCode;
}

/// Over for good (closed after a stop or the end state).
final class SessionClosed extends SessionStatus {
  const SessionClosed();

  @override
  bool operator ==(Object other) => other is SessionClosed;

  @override
  int get hashCode => (SessionClosed).hashCode;
}

/// Why a snapshot can't be restored.
enum RestoreProblem {
  /// Older than [BreathSession.restoreWindow].
  expired,

  /// Not a running or paused session.
  notActive,

  /// Its segments don't match the plan (the pattern changed or is gone).
  mismatch,
}

/// The services a [BreathSession] works through, from `AppDependencies`.
@immutable
final class BreathSessionServices {
  const BreathSessionServices({
    required this.clock,
    required this.cues,
    required this.haptics,
    required this.screenAwake,
    required this.snapshots,
  });

  final Clock clock;
  final CuePlayer cues;
  final Haptics haptics;
  final ScreenAwake screenAwake;
  final SessionSnapshotRepository snapshots;
}

/// One breathing session (breathe.md §8.1, F6, F8, F10, F11, F12, F14): a
/// [SegmentClock] over a [SessionPlan], its sound cues through a
/// [CuePlayer], a haptic tick at each phase change while visible, the screen
/// kept on, and a snapshot to come back after the app is killed.
///
/// The clock is the only time source: the UI samples [position] on each
/// frame and listens to [status] and [segment]. Audio in the background and
/// on the lock screen comes with serenity_audio's `AudibleSession` (BRE-7).
class BreathSession {
  BreathSession._(
    this.plan,
    this._settings,
    this._services,
    this._clock,
    SessionStatus status,
  ) : _status = ValueNotifier(status),
      _segment = ValueNotifier(_clock.position.index) {
    _keepAwake = ValueNotifier(_wantsScreen(status));
    _awakeHold = _services.screenAwake.keepOnWhile(_keepAwake);
    _subscriptions = [
      _clock.segmentChanges.listen(_onSegment),
      _clock.states.listen(_onClockState),
    ];
  }

  /// Starts [plan] now (F6 Start).
  factory BreathSession.start(
    SessionPlan plan, {
    required BreatheSettings settings,
    required BreathSessionServices services,
  }) {
    final clock = SegmentClock(clock: services.clock, segments: plan.segments);
    final session = BreathSession._(
      plan,
      settings,
      services,
      clock,
      const SessionRunning(),
    );
    clock.start();
    session._afterRun();
    return session;
  }

  /// How long a snapshot can be restored (F14).
  static const restoreWindow = Duration(hours: 1);

  /// How often a running session writes its snapshot, besides every state
  /// and phase change.
  static const snapshotEvery = Duration(seconds: 10);

  /// The session [snapshot] describes, paused where it was written (F14:
  /// "restores paused at the same phase and time"), for [plan] (rebuilt
  /// from the snapshot's pattern, length and lead-in). An error when the
  /// snapshot is older than [restoreWindow], isn't running or paused, or
  /// doesn't match [plan].
  static Result<BreathSession> restore(
    SessionSnapshot snapshot,
    SessionPlan plan, {
    required BreatheSettings settings,
    required BreathSessionServices services,
  }) {
    final age = services.clock.now().toUtc().difference(snapshot.savedAt);
    if (age > restoreWindow) {
      return const Result.error(_RestoreError(RestoreProblem.expired));
    }
    final saved = snapshot.clock;
    if (saved.state != ClockSnapshotState.running &&
        saved.state != ClockSnapshotState.paused) {
      return const Result.error(_RestoreError(RestoreProblem.notActive));
    }
    final paused = ClockSnapshot.of(
      state: ClockSnapshotState.paused,
      elapsed: saved.elapsed,
      wallAnchor: null,
      durations: saved.durations,
      extensions: saved.extensions,
    );
    switch (SegmentClock.restore(
      paused,
      clock: services.clock,
      segments: plan.segments,
    )) {
      case Ok(:final value):
        final session = BreathSession._(
          plan,
          settings,
          services,
          value,
          const SessionPaused(PauseReason.restored),
        );
        unawaited(session._saveSnapshot());
        return Result.ok(session);
      case Error():
        return const Result.error(_RestoreError(RestoreProblem.mismatch));
    }
  }

  /// The plan this session runs.
  final SessionPlan plan;
  final BreatheSettings _settings;
  final BreathSessionServices _services;
  final SegmentClock _clock;
  final ValueNotifier<SessionStatus> _status;
  final ValueNotifier<int> _segment;
  late final ValueNotifier<bool> _keepAwake;
  final ValueNotifier<bool> _soundUnavailable = ValueNotifier(false);
  late final ScreenAwakeHold _awakeHold;
  late final List<StreamSubscription<Object>> _subscriptions;
  Timer? _snapshotTimer;
  bool _visible = true;
  bool _disposed = false;

  /// What the session is doing.
  ValueListenable<SessionStatus> get status => _status;

  /// The index in [SessionPlan.segments] of the current segment; changes
  /// exactly once per boundary (the live region's source, F16).
  ValueListenable<int> get segment => _segment;

  /// Where the session is now: sample it each frame for the guide (F4).
  ClockPosition get position => _clock.position;

  /// The settings the session started with.
  BreatheSettings get settings => _settings;

  /// Whether the screen is being held on (F10, F11).
  ValueListenable<bool> get keepsScreenOn => _keepAwake;

  /// Whether sound was on but couldn't play (the audio engine or a cue
  /// sound didn't load): the session then runs as with sounds off, the
  /// screen held on (F10).
  ValueListenable<bool> get soundUnavailable => _soundUnavailable;

  /// Whether the app is in the foreground. Haptics play only then (F8);
  /// going to the background writes a snapshot (F14).
  bool get visible => _visible;

  set visible(bool value) {
    if (value == _visible) return;
    _visible = value;
    if (!value) unawaited(checkpoint());
  }

  /// Pauses a running session.
  void pause({PauseReason reason = PauseReason.user}) {
    if (_status.value is! SessionRunning) return;
    _clock.pause();
    if (_clock.state is ClockFinished) return; // paused right at the end
    _stopRunning();
    _setStatus(SessionPaused(reason));
  }

  /// Resumes a paused session where it was.
  void resume() {
    if (_status.value is! SessionPaused) return;
    _clock.resume();
    _setStatus(const SessionRunning());
    _afterRun();
  }

  /// Stops a running or paused session, keeping the place for Undo (F6).
  void stop() {
    final s = _status.value;
    if (s is! SessionRunning && s is! SessionPaused) return;
    if (s is SessionRunning) _clock.pause();
    _stopRunning();
    _setStatus(const SessionStopped());
    unawaited(_services.snapshots.clear());
  }

  /// Undo for [stop]: running again from the same place (F6).
  void undoStop() {
    if (_status.value is! SessionStopped) return;
    _clock.resume();
    _setStatus(const SessionRunning());
    _afterRun();
  }

  /// Ends a stopped or finished session for good.
  void close() {
    final s = _status.value;
    if (s is! SessionStopped && s is! SessionFinished) return;
    _clock.stop();
    _setStatus(const SessionClosed());
    unawaited(_services.snapshots.clear());
  }

  /// Again on the end state, or after a stop: the same plan from the start
  /// (F12).
  void again() {
    final s = _status.value;
    if (s is! SessionFinished && s is! SessionStopped) return;
    _clock
      ..stop()
      ..start();
    _segment.value = _clock.position.index;
    _setStatus(const SessionRunning());
    _afterRun();
  }

  /// Writes the snapshot now if the session can be restored.
  Future<void> checkpoint() async {
    final s = _status.value;
    if (s is SessionRunning || s is SessionPaused) await _saveSnapshot();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _snapshotTimer?.cancel();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _awakeHold.dispose();
    _clock.dispose();
    unawaited(_services.cues.cancelPending());
    _status.dispose();
    _segment.dispose();
    _keepAwake.dispose();
    _soundUnavailable.dispose();
  }

  bool _wantsScreen(SessionStatus s) =>
      (s is SessionRunning || s is SessionPaused) &&
      (_settings.keepScreenOn || !_settings.soundOn || _soundUnavailable.value);

  void _setStatus(SessionStatus next) {
    _status.value = next;
    _keepAwake.value = _wantsScreen(next);
  }

  /// After the clock starts running: cues from here, the periodic snapshot.
  void _afterRun() {
    final cues = BreathCuePlanner.plan(
      _clock,
      _clock.position,
      volume: _settings.volume,
    );
    if (cues.isNotEmpty) unawaited(_scheduleCues(cues));
    _snapshotTimer?.cancel();
    _snapshotTimer = _services.clock.periodic(
      snapshotEvery,
      (_) => unawaited(_saveSnapshot()),
    );
    unawaited(_saveSnapshot());
  }

  Future<void> _scheduleCues(List<PlannedCue> cues) async {
    final scheduled = await _services.cues.schedule(cues);
    if (_disposed || scheduled is! Error) return;
    _soundUnavailable.value = true;
    _keepAwake.value = _wantsScreen(_status.value);
  }

  void _stopRunning() {
    _snapshotTimer?.cancel();
    _snapshotTimer = null;
    unawaited(_services.cues.cancelPending());
    unawaited(_saveSnapshot());
  }

  void _onSegment(int index) {
    if (_disposed) return;
    _segment.value = index;
    if (_status.value is SessionRunning) {
      if (_visible) unawaited(_services.haptics.tick());
      unawaited(_saveSnapshot());
    }
  }

  void _onClockState(ClockState state) {
    if (_disposed || state is! ClockFinished) return;
    if (_status.value is! SessionRunning) return;
    _snapshotTimer?.cancel();
    _snapshotTimer = null;
    _setStatus(const SessionFinished());
    if (_visible) unawaited(_services.haptics.success());
    unawaited(_services.snapshots.clear());
  }

  Future<void> _saveSnapshot() async {
    final s = _status.value;
    if (_disposed || (s is! SessionRunning && s is! SessionPaused)) return;
    final clock = _clock.snapshot();
    if (clock.state == ClockSnapshotState.finished) return;
    final saved = await _services.snapshots.save(
      SessionSnapshot(
        clock: clock,
        patternId: plan.pattern.id,
        length: plan.length,
        leadIn: plan.leadIn > Duration.zero,
        savedAt: _services.clock.now().toUtc(),
      ),
    );
    if (saved case Error(:final error)) {
      Log.warn('Session snapshot not saved', error);
    }
  }
}

/// The [Error] value of a failed [BreathSession.restore].
@immutable
final class _RestoreError implements Exception {
  const _RestoreError(this.problem);

  final RestoreProblem problem;

  @override
  String toString() => 'Restore failed: ${problem.name}';
}

/// What went wrong in a failed [BreathSession.restore], from its error.
RestoreProblem? restoreProblemOf(Object error) =>
    error is _RestoreError ? error.problem : null;

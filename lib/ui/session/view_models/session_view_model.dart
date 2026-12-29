import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_time/serenity_time.dart';

/// What the session screen shows in its label (breathe.md F4).
enum PhaseLabel { getReady, breatheIn, aLittleMore, hold, breatheOut }

/// The session screen (breathe.md §6 Session, F4–F6, F12, F16): adapts a
/// [BreathSession] for the view. The guide and the countdown sample
/// [position] themselves; this notifies at status and phase changes only.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this.session) {
    session.status.addListener(notifyListeners);
    session.segment.addListener(notifyListeners);
    session.soundUnavailable.addListener(notifyListeners);
  }

  final BreathSession session;

  SessionPlan get plan => session.plan;

  BreathPattern get pattern => plan.pattern;

  SessionStatus get status => session.status.value;

  /// Where the session is now (sample it per frame).
  ClockPosition get position => session.position;

  /// The current segment's index; changes once per boundary.
  int get segment => session.segment.value;

  Segment get _segment => plan.segments[segment];

  /// The current phase's label.
  PhaseLabel get label => switch (_segment.tag) {
    PhaseTag(kind: BreathStepKind.inhale) => PhaseLabel.breatheIn,
    PhaseTag(kind: BreathStepKind.topUp) => PhaseLabel.aLittleMore,
    PhaseTag(kind: BreathStepKind.holdFull || BreathStepKind.holdEmpty) =>
      PhaseLabel.hold,
    PhaseTag(kind: BreathStepKind.exhale) => PhaseLabel.breatheOut,
    _ => PhaseLabel.getReady,
  };

  /// The current phase's whole length (the live region says it once).
  Duration get phaseDuration => _segment.duration;

  /// The current cycle (from 1), or null during the lead-in.
  int? get cycle => switch (_segment.tag) {
    PhaseTag(:final cycle) => cycle,
    _ => null,
  };

  int get cycles => plan.cycles;

  /// The settings the session runs with (sound, guide).
  BreatheSettings get settings => session.settings;

  bool get soundOn => settings.soundOn;

  /// Sound was on but couldn't play: the screen is held on (F10).
  bool get soundUnavailable => session.soundUnavailable.value;

  /// Breathing time behind [p], the lead-in left out: the end states' time.
  Duration breathedAt(ClockPosition p) {
    final breathed = p.elapsedTotal - plan.leadIn;
    return breathed.isNegative ? Duration.zero : breathed;
  }

  /// Whether the clock moves (the guide's ticker runs only then).
  bool get running => status is SessionRunning;

  /// The end state shows (finished or stopped).
  bool get ended => status is SessionFinished || status is SessionStopped;

  void pause() => session.pause();

  void resume() => session.resume();

  void stop() => session.stop();

  void undoStop() => session.undoStop();

  void again() => session.again();

  /// Close on the end state, or leaving with Back: the session is over.
  void close() {
    final s = status;
    if (s is SessionRunning || s is SessionPaused) session.stop();
    session.close();
  }

  /// Whether the app is in the foreground: false when it goes to the
  /// background, true when it comes back.
  bool get visible => session.visible;

  set visible(bool value) => session.visible = value;

  @override
  void dispose() {
    session.status.removeListener(notifyListeners);
    session.segment.removeListener(notifyListeners);
    session.soundUnavailable.removeListener(notifyListeners);
    super.dispose();
  }
}

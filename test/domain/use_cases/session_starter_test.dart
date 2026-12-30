import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

/// Composes the app's dependencies for each launch as `main` does, over the
/// launch's real preferences file; the widget is a placeholder (the session
/// screen does the same lifecycle wiring in BRE-6). Returns the current
/// launch's dependencies and the first launch.
Future<(AppDependencies Function(), TestLaunch)> _launch(
  WidgetTester tester,
) async {
  late AppDependencies current;
  final first = await launchApp(
    tester,
    (launch) => SizedBox.shrink(
      key: ObjectKey(
        current = AppDependencies.create(
          prefs: Prefs(appKey: appKey, stores: launch.stores),
          clock: launch.clock,
          store: FakeSupporterStore(),
          haptics: FakeHaptics(),
          screenAwake: FakeScreenAwake(),
        ),
      ),
    ),
    clock: FakeClock(start: DateTime.utc(2026, 12, 28, 10)),
  );
  return (() => current, first);
}

/// Ends [session] the way the app's process does when it is killed: the
/// screen goes to the background (a snapshot), then everything is gone.
void _dieWith(TestLaunch launch, BreathSession session) =>
    launch.onDispose(() async {
      session.visible = false;
      await session.checkpoint();
      session.dispose();
    });

/// Moves the launch's fake clock and lets the session's stream events in.
Future<void> _elapse(
  WidgetTester tester,
  AppDependencies d,
  Duration by,
) async {
  (d.clock as FakeClock).elapse(by);
  await tester.pump();
}

void main() {
  testWidgets('the plan follows the lead-in setting; Start remembers the '
      'pattern', (tester) async {
    final (deps, first) = await _launch(tester);
    final d = deps();
    final withLeadIn = d.sessions.planFor(
      Presets.box,
      const SessionLength.minutes(4),
    );
    expect(withLeadIn.leadIn, SessionPlanner.leadInDuration);
    expect(withLeadIn.breathing, const Duration(minutes: 3, seconds: 56));
    await d.settings.save(const BreatheSettings(leadIn: false));
    expect(
      d.sessions.planFor(Presets.box, const SessionLength.minutes(4)).leadIn,
      Duration.zero,
    );
    final session = d.sessions.start(
      Presets.resonant,
      const SessionLength.minutes(5),
    );
    addTearDown(session.dispose);
    expect(session.plan.cycles, 27);
    expect(d.patterns.last, Presets.resonant);
    final saved = d.sessions.restoreSaved();
    addTearDown(() => saved?.dispose());
    expect(saved?.status.value, const SessionPaused(PauseReason.restored));
  });

  testWidgets('relaunch at cycle 6, 2.5 s into the exhale → paused there '
      '(F14)', (tester) async {
    final (deps, first) = await _launch(tester);
    final session = deps().sessions.start(
      Presets.box,
      const SessionLength.minutes(4),
    );
    _dieWith(first, session);
    // Lead-in 3 s + 5 cycles of 16 s + in 4 + hold 4 + 2.5 s of the exhale.
    await _elapse(
      tester,
      deps(),
      const Duration(milliseconds: 3000 + 80000 + 10500),
    );
    final launch = await relaunch(tester, advance: const Duration(minutes: 5));
    expect(launch.number, 2);
    final restored = deps().sessions.restoreSaved()!;
    addTearDown(restored.dispose);
    expect(restored.status.value, const SessionPaused(PauseReason.restored));
    final tag = restored.plan.segments[restored.segment.value].tag as PhaseTag;
    expect(
      tag,
      const PhaseTag(
        kind: BreathStepKind.exhale,
        cycle: 6,
        cycles: 15,
      ),
    );
    expect(
      (restored.position.elapsedInSegment - const Duration(milliseconds: 2500))
          .abs(),
      lessThanOrEqualTo(const Duration(milliseconds: 250)),
    );
  });

  testWidgets('relaunch after 61 min → nothing to restore (Home)', (
    tester,
  ) async {
    final (deps, first) = await _launch(tester);
    final session = deps().sessions.start(
      Presets.box,
      const SessionLength.minutes(4),
    );
    _dieWith(first, session);
    await _elapse(tester, deps(), const Duration(seconds: 30));
    await relaunch(tester, advance: const Duration(minutes: 61));
    expect(deps().sessions.restoreSaved(), isNull);
  });

  testWidgets('a snapshot whose custom pattern is gone or changed is '
      'dropped', (tester) async {
    final (deps, first) = await _launch(tester);
    final mine = BreathPattern.custom(
      id: 'mine',
      name: 'Mine',
      inMs: 6000,
      holdFullMs: 0,
      outMs: 6000,
      holdEmptyMs: 0,
    );
    await deps().patterns.replaceCustom([mine]);
    final session = deps().sessions.start(mine, const SessionLength.cycles(3));
    await _elapse(tester, deps(), const Duration(seconds: 7));
    session.visible = false;
    await tester.pump();
    // Edited meanwhile: the saved segments no longer match.
    await deps().patterns.replaceCustom([
      mine.copyWith(
        steps: const [
          BreathStep(BreathStepKind.inhale, 5000),
          BreathStep(BreathStepKind.holdFull, 0),
          BreathStep(BreathStepKind.exhale, 5000),
          BreathStep(BreathStepKind.holdEmpty, 0),
        ],
      ),
    ]);
    expect(deps().sessions.restoreSaved(), isNull);
    expect(deps().snapshots.read(), isNull);

    await session.checkpoint();
    expect(deps().snapshots.read(), isNotNull);
    await deps().patterns.replaceCustom(const []);
    expect(deps().sessions.restoreSaved(), isNull);
    expect(deps().snapshots.read(), isNull);
    session.dispose();
  });
}

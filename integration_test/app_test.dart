import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_core/testing.dart';

import '../testing/fakes/fake_cue_player.dart';

/// Runs on a device or emulator (integration-test.yml): real storage, real
/// app, the fake cue player and serenity_audio's fake background session
/// (no sound on the CI emulator). Each feature item adds the integration
/// test for its own ACs here.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<AppDependencies> open(
    FakeCuePlayer cues, {
    FakeAudibleSession? audible,
  }) async {
    const clock = SystemClock();
    final stores = await KeyValueStoreOpener(now: clock.now).open();
    final prefs = Prefs(
      appKey: appKey,
      stores: (stores as Ok<KeyValueStores>).value,
    );
    // The real store needs a Play or App Store account; the fake has a
    // price, so the Settings rows and the card can be reached.
    return AppDependencies.create(
      prefs: prefs,
      clock: clock,
      store: FakeSupporterStore(),
      cues: cues,
      audio: FakeAudioEngineFactory(clock: clock),
      audible: audible ?? FakeAudibleSession(),
    );
  }

  testWidgets('BRE-5: cold start shows Box at 4 min; Start in one tap '
      'plans the cues (D01, D02, F1)', (tester) async {
    final cues = FakeCuePlayer(const SystemClock());
    final d = await open(cues);
    await d.snapshots.clear();
    await tester.pumpWidget(
      BreatheApp(dependencies: d, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Box breathing'), findsOneWidget);
    expect(find.text('15 cycles · 3:56'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(cues.schedules, isNotEmpty);
    // The lead-in is silent; the first breath in is cued 3 s after Start.
    expect(cues.schedules.first.first.sound, BreathCueSound.rise);
    expect(cues.schedules.first.first.offset, const Duration(seconds: 3));

    // BRE-6: the session screen (F4, F6, F12). Real time, so only coarse
    // checks; the exact timing is in the widget tests on a fake clock.
    expect(find.text('Get ready'), findsOneWidget);
    // The session runs on the real clock: wait out the 3 s lead-in.
    await Future<void>.delayed(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pause').last);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Stopped ·'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('BRE-7: Start with sound runs the background session with '
      'Pause, Play and Stop, kept alive; the lock screen pauses and stops '
      'it (F9)', (tester) async {
    final audible = FakeAudibleSession();
    final d = await open(FakeCuePlayer(const SystemClock()), audible: audible);
    await d.snapshots.clear();
    await tester.pumpWidget(
      BreatheApp(dependencies: d, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    final start = audible.starts.single;
    expect(start.controls, {
      MediaControl.pause,
      MediaControl.play,
      MediaControl.stop,
    });
    expect(start.keepAlive, isTrue);
    expect(start.info.title, 'Box breathing · Get ready');
    audible.emit(SessionEvent.pause);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Paused'), findsOneWidget);
    expect(audible.info!.playing, isFalse);
    audible.emit(SessionEvent.stop);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Stopped ·'), findsOneWidget);
    expect(audible.running, isFalse);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('the gear opens core Settings; Back returns', (tester) async {
    await tester.pumpWidget(
      BreatheApp(
        dependencies: await open(FakeCuePlayer(const SystemClock())),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Support and rate'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });
}

import 'package:breathe/app.dart';
import 'package:breathe/app_dependencies.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_core/testing.dart';

import '../testing/fakes/fake_cue_player.dart';

/// Runs on a device or emulator (integration-test.yml): real storage, real
/// app, the fake cue player (serenity_audio isn't on kit main yet). Each
/// feature item adds the integration test for its own ACs here.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<AppDependencies> open(FakeCuePlayer cues) async {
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

import 'package:breathe/data/services/cue_player.dart';
import 'package:breathe/domain/cues/breath_cue_planner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';

void main() {
  test('the silent player accepts everything and plays nothing', () async {
    const player = SilentCuePlayer();
    expect(
      await player.schedule(const [
        PlannedCue(
          offset: Duration.zero,
          sound: BreathCueSound.rise,
          volume: 1,
        ),
      ]),
      isA<Ok<void>>(),
    );
    await player.cancelPending();
    expect(await player.test(0.6), isA<Ok<void>>());
  });
}

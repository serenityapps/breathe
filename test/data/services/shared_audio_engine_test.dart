import 'package:breathe/data/services/shared_audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

void main() {
  test('opens one engine with the cues profile (mixes with others)', () async {
    final factory = FakeAudioEngineFactory(clock: FakeClock());
    final shared = SharedAudioEngine(factory);
    final first = await shared.open();
    final second = await shared.open();
    expect(factory.engines, hasLength(1));
    expect(factory.engine!.profile, AudioProfile.cues);
    expect(
      AudioProfile.cues.sessionPolicy,
      AudioSessionPolicy.mixWithOthers,
    );
    expect((first as Ok<AudioEngine>).value, same(factory.engine));
    expect((second as Ok<AudioEngine>).value, same(factory.engine));
  });

  test('a failure is returned and the next open tries again', () async {
    final factory = FakeAudioEngineFactory(
      clock: FakeClock(),
      failWith: const AudioEngineUnavailable('no device'),
    );
    final shared = SharedAudioEngine(factory);
    expect(await shared.open(), isA<Error<AudioEngine>>());
    factory.failWith = null;
    expect(await shared.open(), isA<Ok<AudioEngine>>());
    expect(factory.engines, hasLength(1));
  });
}

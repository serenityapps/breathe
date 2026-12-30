import 'package:breathe/data/services/shared_audio_engine.dart';
import 'package:breathe/data/services/shared_engine_audible_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_audio/testing.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';

const _info = MediaInfo(title: 'Box breathing · Breathe in', subtitle: '4:00');

void main() {
  test('opens the shared engine on the first start and runs serenity_audio’s '
      'session on it', () async {
    final clock = FakeClock();
    final factory = FakeAudioEngineFactory(clock: clock);
    final background = FakeBackgroundPlayback();
    final screen = FakeScreenAwake();
    final session = SharedEngineAudibleSession(
      SharedAudioEngine(factory),
      background: background,
      screen: screen,
      clock: clock,
    );
    await session.update(_info); // nothing before a start
    await session.stop();
    expect(factory.engines, isEmpty);

    final events = <SessionEvent>[];
    session.events.listen(events.add);
    final keepOn = ValueNotifier(true);
    final started = await session.start(
      _info,
      controls: {MediaControl.pause, MediaControl.play, MediaControl.stop},
      keepAlive: true,
      keepScreenOnWhile: keepOn,
    );
    expect(started, isA<Ok<void>>());
    expect(background.calls, [
      'start(Box breathing · Breathe in, pause|play|stop)',
    ]);
    expect(factory.engine!.keptAlive, isTrue);
    expect(screen.isOn, isTrue);

    background.press(MediaControl.pause);
    factory.engine!.becomeNoisy();
    expect(events, [SessionEvent.pause, SessionEvent.becomingNoisy]);

    await session.update(_info.copyWith(playing: false));
    expect(factory.engine!.keptAlive, isFalse);
    await session.stop();
    expect(background.calls.last, 'stop');
    expect(screen.isOn, isFalse);

    // A second session reuses the same engine and session.
    expect(
      await session.start(_info, controls: {MediaControl.stop}),
      isA<Ok<void>>(),
    );
    expect(factory.engines, hasLength(1));
    background.press(MediaControl.stop);
    expect(events.last, SessionEvent.stop);
    await session.stop();
  });

  test('no engine: the start fails and holds nothing', () async {
    final clock = FakeClock();
    final background = FakeBackgroundPlayback();
    final session = SharedEngineAudibleSession(
      SharedAudioEngine(
        FakeAudioEngineFactory(
          clock: clock,
          failWith: const AudioEngineUnavailable('no device'),
        ),
      ),
      background: background,
      screen: FakeScreenAwake(),
      clock: clock,
    );
    expect(
      await session.start(_info, controls: {MediaControl.stop}),
      isA<Error<void>>(),
    );
    expect(background.calls, isEmpty);
  });
}

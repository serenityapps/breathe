import 'dart:async';

import 'package:breathe/data/services/shared_audio_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_core/serenity_core.dart';

/// The app's [AudibleSession] (BRE-7): serenity_audio's
/// [EngineAudibleSession] on the [SharedAudioEngine] the cues play on,
/// made when the first session with sound starts, so nothing opens the
/// engine at launch. Events are forwarded from then on.
class SharedEngineAudibleSession implements AudibleSession {
  SharedEngineAudibleSession(
    this._audio, {
    required this._background,
    required this._screen,
    required this._clock,
  });

  final SharedAudioEngine _audio;
  final BackgroundPlayback _background;
  final ScreenAwake _screen;
  final Clock _clock;
  final _events = StreamController<SessionEvent>.broadcast(sync: true);
  EngineAudibleSession? _session;

  @override
  Stream<SessionEvent> get events => _events.stream;

  @override
  Future<Result<void>> start(
    MediaInfo info, {
    required Set<MediaControl> controls,
    bool keepAlive = false,
    ValueListenable<bool>? keepScreenOnWhile,
  }) async {
    final AudioEngine engine;
    switch (await _audio.open()) {
      case Error(:final error, :final stackTrace):
        return Result.error(error, stackTrace);
      case Ok(:final value):
        engine = value;
    }
    final session = _session ??= _make(engine);
    return session.start(
      info,
      controls: controls,
      keepAlive: keepAlive,
      keepScreenOnWhile: keepScreenOnWhile,
    );
  }

  EngineAudibleSession _make(AudioEngine engine) {
    final session = EngineAudibleSession(
      engine,
      background: _background,
      screen: _screen,
      clock: _clock,
    );
    session.events.listen(_events.add);
    return session;
  }

  @override
  Future<void> update(MediaInfo info) async => _session?.update(info);

  @override
  Future<void> stop({Duration fade = Duration.zero}) async =>
      _session?.stop(fade: fade);
}

import 'package:serenity_audio/serenity_audio.dart';
import 'package:serenity_core/serenity_core.dart';

/// The app's one audio engine (breathe.md §8.2): profile
/// [AudioProfile.cues], so the cues mix with other apps' audio and never
/// pause the user's music (on Android it takes no audio focus).
///
/// Opened on first use, which is a Start with sound on or a tap on Test,
/// never at launch (ANTI-FEATURES 26), and kept open for the process:
/// SoLoud idles the output device on its own between sessions. The cue
/// player and the background session share it.
class SharedAudioEngine {
  SharedAudioEngine(this._factory);

  final AudioEngineFactory _factory;
  Future<Result<AudioEngine>>? _opening;

  /// The engine, opened now if it isn't yet. A failure is returned (and
  /// logged) and the next call tries again.
  Future<Result<AudioEngine>> open() => _opening ??= _open();

  Future<Result<AudioEngine>> _open() async {
    final opened = await _factory.init(AudioProfile.cues);
    if (opened case Error(:final error, :final stackTrace)) {
      Log.warn('Audio engine did not start', error, stackTrace);
      _opening = null;
    }
    return opened;
  }
}

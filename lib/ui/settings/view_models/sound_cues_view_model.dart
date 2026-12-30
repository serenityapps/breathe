import 'dart:async';

import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/data/services/cue_player.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_core/serenity_core.dart';

/// Settings › Sound cues (breathe.md §6 Settings, F7): the cue volume, 0 to
/// 1 (0 turns the cues off, and sessions then keep the screen on, F10), and
/// Test, which plays the breathe-in tone once at that volume, only when
/// tapped (ANTI-FEATURES 26).
class SoundCuesViewModel extends ChangeNotifier {
  SoundCuesViewModel({
    required SettingsRepository settings,
    required this._cues,
  }) : _settings = settings,
       _volume = settings.settings.value.volume;

  final SettingsRepository _settings;
  final CuePlayer _cues;
  double _volume;
  bool _testFailed = false;

  /// The volume shown: follows a drag before it is saved.
  double get volume => _volume;

  /// Sound cues off (0 %).
  bool get off => _volume <= 0;

  /// The last Test couldn't play (the audio engine didn't start).
  bool get testFailed => _testFailed;

  /// While dragging: shows [value] without saving it.
  void preview(double value) {
    if (value == _volume) return;
    _volume = value;
    notifyListeners();
  }

  /// The drag or step ended at [value]: saved (backed-up prefs).
  Future<void> save(double value) async {
    preview(value);
    final current = _settings.settings.value;
    if (current.volume == value) return;
    await _settings.save(current.copyWith(volume: value));
  }

  /// Plays one cue at the volume shown.
  Future<void> test() async {
    if (off) return;
    final played = await _cues.test(_volume);
    final failed = played is Error;
    if (failed == _testFailed) return;
    _testFailed = failed;
    notifyListeners();
  }

  /// Fires [test] without waiting (a button's callback).
  void testNow() => unawaited(test());
}

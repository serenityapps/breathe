import 'dart:async';

import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

/// Settings › Session's switches and choice (breathe.md §6 Settings, F3, F5,
/// F11): Guide (Shape, Bar or Color) and its colour, Lead-in and Keep screen
/// on. Each change is
/// saved at once (backed-up prefs) and shows at once; a failed write keeps
/// the change for this session (the repository's rule).
class SessionSettingsViewModel extends ChangeNotifier {
  SessionSettingsViewModel({required this._settings}) {
    _settings.settings.addListener(notifyListeners);
  }

  final SettingsRepository _settings;

  BreatheSettings get _current => _settings.settings.value;

  /// The guide the user picked; Reduce Motion shows the bar in place of the
  /// shape (F5) and keeps the colour guide (ADR 0005).
  GuideStyle get guide => _current.guide;

  /// The colour guide's colour (opaque).
  Color get guideColor => Color(_current.guideColor);

  /// The 3 s "Get ready" before the first breath (F3).
  bool get leadIn => _current.leadIn;

  /// Keep the screen on during a session (F11); with sound cues off the
  /// session keeps it on anyway (F10).
  bool get keepScreenOn => _current.keepScreenOn;

  void setGuide(GuideStyle guide) => _save(_current.copyWith(guide: guide));

  /// Saves [color] as the colour guide's, opaque.
  void setGuideColor(Color color) =>
      _save(_current.copyWith(guideColor: color.toARGB32() | 0xFF000000));

  void setLeadIn(bool on) => _save(_current.copyWith(leadIn: on));

  void setKeepScreenOn(bool on) => _save(_current.copyWith(keepScreenOn: on));

  void _save(BreatheSettings next) {
    if (next == _current) return;
    unawaited(_settings.save(next));
  }

  @override
  void dispose() {
    _settings.settings.removeListener(notifyListeners);
    super.dispose();
  }
}

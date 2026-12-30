import 'dart:async';

import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/domain/models/breathe_settings.dart';
import 'package:flutter/foundation.dart';

/// Settings › Session's switches and choice (breathe.md §6 Settings, F3, F5,
/// F11): Guide (Shape or Bar), Lead-in and Keep screen on. Each change is
/// saved at once (backed-up prefs) and shows at once; a failed write keeps
/// the change for this session (the repository's rule).
class SessionSettingsViewModel extends ChangeNotifier {
  SessionSettingsViewModel({required this._settings}) {
    _settings.settings.addListener(notifyListeners);
  }

  final SettingsRepository _settings;

  BreatheSettings get _current => _settings.settings.value;

  /// The guide the user picked; Reduce Motion shows the bar whatever this
  /// says (F5).
  GuideStyle get guide => _current.guide;

  /// The 3 s "Get ready" before the first breath (F3).
  bool get leadIn => _current.leadIn;

  /// Keep the screen on during a session (F11); with sound cues off the
  /// session keeps it on anyway (F10).
  bool get keepScreenOn => _current.keepScreenOn;

  void setGuide(GuideStyle guide) => _save(_current.copyWith(guide: guide));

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

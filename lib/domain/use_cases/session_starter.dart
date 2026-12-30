import 'dart:async';

import 'package:breathe/data/repositories/pattern_repository.dart';
import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:serenity_core/serenity_core.dart';

/// Makes [BreathSession]s: a fresh one on Start (F6), or the one the app was
/// killed in (F14). Held by `AppDependencies`.
class SessionStarter {
  SessionStarter({
    required this._patterns,
    required this._settings,
    required this._services,
  });

  final PatternRepository _patterns;
  final SettingsRepository _settings;
  final BreathSessionServices _services;

  /// The plan Start would run for [pattern] at [length], with the lead-in
  /// setting: what Home shows before Start ("15 cycles · 3:56").
  SessionPlan planFor(BreathPattern pattern, SessionLength length) =>
      SessionPlanner.plan(
        pattern,
        length,
        leadIn: _settings.settings.value.leadIn,
      );

  /// Starts [pattern] at [length] now and remembers it as the last pattern.
  BreathSession start(BreathPattern pattern, SessionLength length) {
    unawaited(_patterns.saveLast(pattern));
    return BreathSession.start(
      planFor(pattern, length),
      settings: _settings.settings.value,
      services: _services,
    );
  }

  /// The session the app was killed in, paused where it was, or null (no
  /// snapshot, older than an hour, or its pattern changed or is gone; the
  /// snapshot is then cleared).
  BreathSession? restoreSaved() {
    final snapshot = _services.snapshots.read();
    if (snapshot == null) return null;
    final pattern = _patterns.byId(snapshot.patternId);
    if (pattern != null) {
      final plan = SessionPlanner.plan(
        pattern,
        snapshot.length,
        leadIn: snapshot.leadIn,
      );
      final restored = BreathSession.restore(
        snapshot,
        plan,
        settings: _settings.settings.value,
        services: _services,
      );
      switch (restored) {
        case Ok(:final value):
          return value;
        case Error(:final error):
          Log.info('Saved session not restored: $error');
      }
    }
    unawaited(_services.snapshots.clear());
    return null;
  }
}

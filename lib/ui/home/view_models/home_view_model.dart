import 'dart:async';

import 'package:breathe/data/codecs/pattern_codecs.dart';
import 'package:breathe/data/repositories/pattern_repository.dart';
import 'package:breathe/data/repositories/settings_repository.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/planner/session_planner.dart';
import 'package:breathe/domain/use_cases/breath_session.dart';
import 'package:breathe/domain/use_cases/session_starter.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_core/serenity_core.dart';

/// Home (breathe.md §6, F1, F2; D01, D02): the pattern, its length, what
/// Start runs, and Start.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required PatternRepository patterns,
    required this._settings,
    required this._sessions,
    required this._ids,
    required this._clock,
  }) : _patterns = patterns,
       _pattern = patterns.last {
    _length = patterns.lengthFor(_pattern);
    _plan = _sessions.planFor(_pattern, _length);
    saveCustom = Command1(_saveCustom);
    _patterns.custom.addListener(_onCustom);
    _settings.settings.addListener(_replan);
    _restartIdle();
  }

  /// How long Home goes without a tap before it is idle (PLATFORM §7.5 a).
  static const idleAfter = Duration(seconds: 2);

  final PatternRepository _patterns;
  final SettingsRepository _settings;
  final SessionStarter _sessions;
  final IdGenerator _ids;
  final Clock _clock;
  BreathPattern _pattern;
  late SessionLength _length;
  late SessionPlan _plan;
  Timer? _idleTimer;
  bool _covered = false;
  final _idle = ValueNotifier<bool>(false);

  /// Saves a new custom pattern from the editor and selects it.
  late final Command1<void, BreathPattern> saveCustom;

  /// The selected pattern; the last used on launch, Box on first launch.
  BreathPattern get pattern => _pattern;

  SessionLength get length => _length;

  /// What Start runs now ("15 cycles · 3:56").
  SessionPlan get plan => _plan;

  List<BreathPattern> get presets => Presets.all;

  List<BreathPattern> get custom => _patterns.custom.value;

  /// Whether the user has as many patterns as there is room for.
  bool get atCustomLimit => custom.length >= maxCustomPatterns;

  /// The length stepper's bounds for the current mode and pattern.
  int get minValue => switch (_length.mode) {
    LengthMode.minutes => SessionLength.minMinutes,
    LengthMode.cycles => SessionLength.minCycles,
  };

  int get maxValue => switch (_length.mode) {
    LengthMode.minutes => SessionLength.maxMinutes,
    LengthMode.cycles => SessionLength.maxCyclesFor(_pattern),
  };

  /// Picks [pattern] with its saved length.
  void select(BreathPattern pattern) {
    if (pattern == _pattern) return;
    _pattern = pattern;
    _length = _patterns.lengthFor(pattern);
    unawaited(_patterns.saveLast(pattern));
    _replan();
  }

  /// Minutes or cycles; the session stays the same length (F2).
  void setMode(LengthMode mode) {
    if (mode == _length.mode) return;
    _setLength(
      mode == LengthMode.cycles
          ? _length.inCycles(_pattern)
          : _length.inMinutes(_pattern),
    );
  }

  /// The stepper's new value in the current mode.
  void setValue(int value) =>
      _setLength(SessionLength(_length.mode, value.clamp(minValue, maxValue)));

  /// Starts the session Start shows.
  BreathSession start() => _sessions.start(_pattern, _length);

  /// The session the app was killed in, if any (F14). Call once, at launch.
  BreathSession? restoreSaved() => _sessions.restoreSaved();

  /// A new custom pattern's id.
  String newId() => _ids.uuidV4();

  /// The screen's idle moment for the supporter card (PLATFORM §7.5 a):
  /// [idleAfter] with no tap, and Home not covered by a session or a sheet.
  ValueListenable<bool> get idle => _idle;

  /// Any tap on Home: not idle until [idleAfter] passes again.
  void touched() => _restartIdle();

  /// A session or sheet covers Home (true) or is gone (false).
  set covered(bool value) {
    if (value == _covered) return;
    _covered = value;
    _restartIdle();
  }

  bool get covered => _covered;

  void _restartIdle() {
    _idle.value = false;
    _idleTimer?.cancel();
    if (_covered) return;
    _idleTimer = _clock.timer(idleAfter, () => _idle.value = true);
  }

  void _setLength(SessionLength length) {
    if (length == _length) return;
    _length = length;
    unawaited(_patterns.saveLength(_pattern, length));
    _replan();
  }

  void _replan() {
    _plan = _sessions.planFor(_pattern, _length);
    notifyListeners();
  }

  void _onCustom() {
    // The selected custom pattern was removed: back to Box.
    if (!_pattern.isPreset && _patterns.byId(_pattern.id) == null) {
      _pattern = Presets.box;
      _length = _patterns.lengthFor(_pattern);
    }
    _replan();
  }

  Future<Result<void>> _saveCustom(BreathPattern pattern) async {
    // A failed write keeps the pattern for this session (the repository's
    // rule), so it is selected either way; the error is shown.
    final saved = await _patterns.replaceCustom([...custom, pattern]);
    select(pattern);
    return saved;
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _idle.dispose();
    _patterns.custom.removeListener(_onCustom);
    _settings.settings.removeListener(_replan);
    saveCustom.dispose();
    super.dispose();
  }
}

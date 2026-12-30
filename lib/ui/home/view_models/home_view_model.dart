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
    renameCustom = Command1(_renameCustom);
    deleteCustom = Command1(_deleteCustom);
    undoDelete = Command0(_undoDelete);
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
  DeletedPattern? _deleted;

  /// Saves a custom pattern from the editor and selects it: a new one (New
  /// pattern, Customize) goes last; an edited one keeps its place (F15).
  late final Command1<void, BreathPattern> saveCustom;

  /// Gives a custom pattern a new name (trimmed; empty takes the name away)
  /// and keeps it where it is; the selection doesn't change.
  late final Command1<void, ({BreathPattern pattern, String name})>
  renameCustom;

  /// Removes a custom pattern; [undoDelete] puts it back (F15). Deleting the
  /// selected pattern selects Box.
  late final Command1<void, BreathPattern> deleteCustom;

  /// Puts the last deleted pattern back in its place, selected again if it
  /// was; does nothing when there is none or no room ([canUndoDelete]).
  late final Command0<void> undoDelete;

  /// Every command that writes the custom patterns: Home shows a failed
  /// write once, whichever it was.
  List<Command<void>> get customWrites => [
    saveCustom,
    renameCustom,
    deleteCustom,
    undoDelete,
  ];

  /// Whether the last write of the custom patterns failed (the change stays
  /// for this session, the repository's rule).
  bool get saveFailed => customWrites.any((c) => c.error);

  /// The clock Home's toasts time out on.
  Clock get clock => _clock;

  /// The selected pattern; the last used on launch, Box on first launch.
  BreathPattern get pattern => _pattern;

  SessionLength get length => _length;

  /// What Start runs now ("15 cycles · 3:56").
  SessionPlan get plan => _plan;

  List<BreathPattern> get presets => Presets.all;

  List<BreathPattern> get custom => _patterns.custom.value;

  /// Whether the user has as many patterns as there is room for.
  bool get atCustomLimit => custom.length >= maxCustomPatterns;

  /// Whether [pattern] offers Customize: Box, 4-7-8 and Resonant. The sigh's
  /// top-up step is preset-only in 1.0 (F15), and a custom pattern is edited
  /// instead.
  bool canCustomize(BreathPattern pattern) =>
      pattern.isPreset && pattern.preset != PresetId.sigh;

  /// The pattern [deleteCustom] removed last, while Undo can bring it back.
  DeletedPattern? get deleted => _deleted;

  /// Whether [undoDelete] can put the last deleted pattern back: one was
  /// deleted and there is room for it.
  bool get canUndoDelete => _deleted != null && !atCustomLimit;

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
    if (!_pattern.isPreset) {
      // The selected custom pattern was renamed or edited (same id): show
      // the new one. Removed: back to Box.
      final current = _patterns.byId(_pattern.id);
      _pattern = current ?? Presets.box;
      if (current == null) _length = _patterns.lengthFor(_pattern);
    }
    _replan();
  }

  int _indexOf(String id) => custom.indexWhere((p) => p.id == id);

  Future<Result<void>> _saveCustom(BreathPattern pattern) async {
    final list = [...custom];
    final at = _indexOf(pattern.id);
    if (at < 0) {
      list.add(pattern);
    } else {
      list[at] = pattern;
    }
    // A failed write keeps the pattern for this session (the repository's
    // rule), so it is selected either way; the error is shown.
    final saved = await _patterns.replaceCustom(list);
    select(pattern);
    return saved;
  }

  Future<Result<void>> _renameCustom(
    ({BreathPattern pattern, String name}) rename,
  ) {
    final at = _indexOf(rename.pattern.id);
    if (at < 0) return Future.value(const Result.ok(null));
    final list = [...custom];
    list[at] = list[at].copyWith(name: rename.name.trim());
    return _patterns.replaceCustom(list);
  }

  Future<Result<void>> _deleteCustom(BreathPattern pattern) {
    final at = _indexOf(pattern.id);
    if (at < 0) return Future.value(const Result.ok(null));
    // The length saved for it stays, so Undo brings that back too.
    _deleted = DeletedPattern(
      pattern: custom[at],
      index: at,
      wasSelected: _pattern.id == pattern.id,
    );
    return _patterns.replaceCustom([...custom]..removeAt(at));
  }

  Future<Result<void>> _undoDelete() async {
    final deleted = _deleted;
    if (deleted == null || !canUndoDelete) return const Result.ok(null);
    _deleted = null;
    final list = [...custom]
      ..insert(deleted.index.clamp(0, custom.length), deleted.pattern);
    final saved = await _patterns.replaceCustom(list);
    if (deleted.wasSelected) select(deleted.pattern);
    return saved;
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _idle.dispose();
    _patterns.custom.removeListener(_onCustom);
    _settings.settings.removeListener(_replan);
    for (final c in customWrites) {
      c.dispose();
    }
    super.dispose();
  }
}

/// A custom pattern [HomeViewModel.deleteCustom] removed: where it was and
/// whether it was selected, so Undo puts it back as it was.
@immutable
final class DeletedPattern {
  const DeletedPattern({
    required this.pattern,
    required this.index,
    required this.wasSelected,
  });

  final BreathPattern pattern;

  /// Its place in the list.
  final int index;
  final bool wasSelected;
}

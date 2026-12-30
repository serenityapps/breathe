import 'package:breathe/data/codecs/pattern_codecs.dart';
import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/presets.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter/foundation.dart';
import 'package:serenity_core/serenity_core.dart';

/// The patterns a user can pick (presets and their own), the length saved
/// per pattern and the last pattern used (breathe.md F2, F15, §8.5). Writes
/// show at once; a failed write is returned and the change stays for this
/// session.
abstract interface class PatternRepository {
  /// The user's own patterns, oldest first; at most [maxCustomPatterns].
  ValueListenable<List<BreathPattern>> get custom;

  /// The preset or custom pattern with [id], or null.
  BreathPattern? byId(String id);

  /// Puts back the whole list of custom patterns (save, rename, delete,
  /// Undo). Only the first [maxCustomPatterns] are kept.
  Future<Result<void>> replaceCustom(List<BreathPattern> patterns);

  /// The length saved for [pattern], or its default ([Presets.defaultLength]).
  SessionLength lengthFor(BreathPattern pattern);

  Future<Result<void>> saveLength(BreathPattern pattern, SessionLength length);

  /// The last pattern started or picked; Box on first launch (D01) or when
  /// the saved one is gone.
  BreathPattern get last;

  Future<Result<void>> saveLast(BreathPattern pattern);
}

/// `breathe.v1.patterns`: the custom patterns as a JSON list; corrupt or
/// missing → empty.
const patternsKey = PrefKey<List<BreathPattern>>(
  'patterns',
  version: 1,
  fallback: [],
  codec: JsonPrefCodec(fromJson: patternsFromJson, toJson: _patternsToJson),
);

/// `breathe.v1.lengths`: pattern id → `{mode, value}`; corrupt or missing →
/// empty (every pattern on its default).
const lengthsKey = PrefKey<Map<String, SessionLength>>(
  'lengths',
  version: 1,
  fallback: {},
  codec: JsonPrefCodec(fromJson: lengthsFromJson, toJson: _lengthsToJson),
);

/// `breathe.v1.last`: the last pattern's id; missing → Box.
const lastKey = PrefKey<String>(
  'last',
  version: 1,
  fallback: 'box',
  codec: PrefCodec.string,
);

Object? _patternsToJson(List<BreathPattern> patterns) => [
  for (final p in patterns) patternToJson(p),
];

Object? _lengthsToJson(Map<String, SessionLength> lengths) => {
  for (final MapEntry(:key, :value) in lengths.entries)
    key: lengthToJson(value),
};

/// [PatternRepository] on backed-up [Prefs].
class PrefsPatternRepository implements PatternRepository {
  PrefsPatternRepository(this._prefs)
    : _custom = ValueNotifier(_prefs.read(patternsKey)),
      _lengths = _prefs.read(lengthsKey),
      _lastId = _prefs.read(lastKey);

  final Prefs _prefs;
  final ValueNotifier<List<BreathPattern>> _custom;
  Map<String, SessionLength> _lengths;
  String _lastId;

  @override
  ValueListenable<List<BreathPattern>> get custom => _custom;

  @override
  BreathPattern? byId(String id) {
    final preset = Presets.byId(id);
    if (preset != null) return preset;
    for (final p in _custom.value) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<Result<void>> replaceCustom(List<BreathPattern> patterns) {
    final kept = patterns.take(maxCustomPatterns).toList();
    _custom.value = List.unmodifiable(kept);
    return _prefs.write(patternsKey, _custom.value);
  }

  @override
  SessionLength lengthFor(BreathPattern pattern) =>
      _lengths[pattern.id] ?? Presets.defaultLength(pattern);

  @override
  Future<Result<void>> saveLength(BreathPattern pattern, SessionLength length) {
    _lengths = Map.unmodifiable({..._lengths, pattern.id: length});
    return _prefs.write(lengthsKey, _lengths);
  }

  @override
  BreathPattern get last => byId(_lastId) ?? Presets.box;

  @override
  Future<Result<void>> saveLast(BreathPattern pattern) {
    _lastId = pattern.id;
    return _prefs.write(lastKey, pattern.id);
  }
}

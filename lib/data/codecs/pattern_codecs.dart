import 'package:breathe/domain/models/breath_pattern.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:serenity_core/serenity_core.dart';

/// The most custom patterns kept (breathe.md F15, §8.5).
const maxCustomPatterns = 10;

/// The stored shape of one custom pattern, version 1:
/// `{"v":1,"id":"…","name":"…","steps":[{"kind":"inhale","ms":4000},…]}`.
Map<String, Object?> patternToJson(BreathPattern p) => {
  'v': 1,
  'id': p.id,
  'name': p.name ?? '',
  'steps': [
    for (final s in p.steps) {'kind': s.kind.name, 'ms': s.ms},
  ],
};

/// One stored custom pattern, or null when it isn't a valid version 1
/// pattern within the editor's ranges.
BreathPattern? patternFromJson(Object? json) {
  if (json is! Map<String, Object?>) return null;
  final id = json['id'];
  final name = json['name'];
  final steps = json['steps'];
  if (json['v'] != 1 || id is! String || id.isEmpty) return null;
  if (name is! String || steps is! List<Object?>) return null;
  final parsed = <BreathStep>[];
  for (final s in steps) {
    if (s is! Map<String, Object?>) return null;
    final kind = BreathStepKind.values
        .where((k) => k.name == s['kind'])
        .firstOrNull;
    final ms = s['ms'];
    if (kind == null || ms is! int || ms < 0) return null;
    parsed.add(BreathStep(kind, ms));
  }
  if (parsed.isEmpty || parsed.every((s) => s.ms == 0)) return null;
  final pattern = BreathPattern(id: id, name: name, steps: parsed);
  return pattern.validate() == null ? pattern : null;
}

/// The list of custom patterns. Not a list → an error ([Prefs] then reads
/// the fallback); an entry that isn't valid, a repeated id, or one past
/// [maxCustomPatterns] is dropped with a warning (never a crash,
/// ANTI-FEATURES 34).
Result<List<BreathPattern>> patternsFromJson(Object? json) {
  if (json is! List<Object?>) {
    return const Result.error(FormatException('patterns: not a list'));
  }
  final patterns = <BreathPattern>[];
  final ids = <String>{};
  var dropped = 0;
  for (final entry in json) {
    final p = patternFromJson(entry);
    if (p == null ||
        ids.contains(p.id) ||
        patterns.length >= maxCustomPatterns) {
      dropped++;
      continue;
    }
    ids.add(p.id);
    patterns.add(p);
  }
  if (dropped > 0) Log.warn('Dropped $dropped stored pattern(s) out of range');
  return Result.ok(List.unmodifiable(patterns));
}

/// `{"mode":"minutes","value":4}`.
Map<String, Object?> lengthToJson(SessionLength l) => {
  'mode': l.mode.name,
  'value': l.value,
};

/// A stored length, or null when it isn't one within its mode's range.
SessionLength? lengthFromJson(Object? json) {
  if (json is! Map<String, Object?>) return null;
  final mode = LengthMode.values
      .where((m) => m.name == json['mode'])
      .firstOrNull;
  final value = json['value'];
  if (mode == null || value is! int) return null;
  final length = SessionLength(mode, value);
  return length.isValid ? length : null;
}

/// Lengths by pattern id. Not a map → an error; an entry out of range is
/// dropped with a warning.
Result<Map<String, SessionLength>> lengthsFromJson(Object? json) {
  if (json is! Map<String, Object?>) {
    return const Result.error(FormatException('lengths: not a map'));
  }
  final lengths = <String, SessionLength>{};
  var dropped = 0;
  for (final MapEntry(:key, :value) in json.entries) {
    final length = lengthFromJson(value);
    if (key.isEmpty || length == null) {
      dropped++;
      continue;
    }
    lengths[key] = length;
  }
  if (dropped > 0) Log.warn('Dropped $dropped stored length(s) out of range');
  return Result.ok(Map.unmodifiable(lengths));
}

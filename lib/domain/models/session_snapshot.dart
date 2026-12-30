import 'package:breathe/domain/models/session_length.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:serenity_time/serenity_time.dart';

/// A running or paused session written down to survive process death
/// (breathe.md F14, §8.1). Versioned JSON, version 1:
///
/// ```json
/// {"v": 1, "clock": {<ClockSnapshot v1>}, "patternId": "box",
///  "length": {"mode": "minutes", "value": 4}, "leadIn": true,
///  "savedAt": "2026-12-28T10:00:00.000Z"}
/// ```
///
/// [fromJson] reads every version ever written; the v1 fixture under
/// `test/fixtures/formats/` is kept forever (ARC-05).
@immutable
final class SessionSnapshot {
  const SessionSnapshot({
    required this.clock,
    required this.patternId,
    required this.length,
    required this.leadIn,
    required this.savedAt,
  });

  static const version = 1;

  final ClockSnapshot clock;
  final String patternId;
  final SessionLength length;
  final bool leadIn;

  /// When it was written, in UTC.
  final DateTime savedAt;

  Map<String, Object?> toJson() => {
    'v': version,
    'clock': clock.toJson(),
    'patternId': patternId,
    'length': {'mode': length.mode.name, 'value': length.value},
    'leadIn': leadIn,
    'savedAt': savedAt.toUtc().toIso8601String(),
  };

  /// Reads a snapshot of any version; an [Error] for anything else.
  static Result<SessionSnapshot> fromJson(Object? json) {
    if (json is! Map<String, Object?>) return _bad('not an object');
    if (json['v'] != 1) return _bad('unknown version ${json['v']}');
    final clockJson = json['clock'];
    final patternId = json['patternId'];
    final length = json['length'];
    final leadIn = json['leadIn'];
    final savedAt = json['savedAt'];
    if (clockJson is! Map<String, Object?> ||
        patternId is! String ||
        patternId.isEmpty ||
        length is! Map<String, Object?> ||
        leadIn is! bool ||
        savedAt is! String) {
      return _bad('missing or mistyped fields');
    }
    final mode = LengthMode.values
        .where((m) => m.name == length['mode'])
        .firstOrNull;
    final value = length['value'];
    final saved = DateTime.tryParse(savedAt);
    if (mode == null || value is! int || saved == null) {
      return _bad('bad length or time');
    }
    final parsedLength = SessionLength(mode, value);
    if (!parsedLength.isValid) return _bad('length out of range');
    return switch (ClockSnapshot.fromJson(clockJson)) {
      Ok(:final value) => Result.ok(
        SessionSnapshot(
          clock: value,
          patternId: patternId,
          length: parsedLength,
          leadIn: leadIn,
          savedAt: saved.toUtc(),
        ),
      ),
      Error(:final error) => Result.error(error),
    };
  }

  static Result<SessionSnapshot> _bad(String why) =>
      Result.error(FormatException('SessionSnapshot: $why'));

  @override
  bool operator ==(Object other) =>
      other is SessionSnapshot &&
      other.clock == clock &&
      other.patternId == patternId &&
      other.length == length &&
      other.leadIn == leadIn &&
      other.savedAt == savedAt;

  @override
  int get hashCode => Object.hash(clock, patternId, length, leadIn, savedAt);
}

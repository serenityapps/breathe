import 'dart:convert';
import 'dart:io';

import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/models/session_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_time/serenity_time.dart';

SessionSnapshot _snapshot() => SessionSnapshot(
  clock: ClockSnapshot.of(
    state: ClockSnapshotState.paused,
    elapsed: const Duration(seconds: 5),
    wallAnchor: null,
    durations: const [Duration(seconds: 4), Duration(seconds: 4)],
  ),
  patternId: 'box',
  length: const SessionLength.minutes(4),
  leadIn: false,
  savedAt: DateTime.utc(2026, 12, 28, 10),
);

void main() {
  test('round-trips through version 1 JSON', () {
    final s = _snapshot();
    final json = jsonDecode(jsonEncode(s.toJson()));
    expect((SessionSnapshot.fromJson(json) as Ok<SessionSnapshot>).value, s);
    expect(s.toJson()['savedAt'], '2026-12-28T10:00:00.000Z');
    expect(s.hashCode, _snapshot().hashCode);
  });

  test('reads the frozen v1 fixture (ARC-05)', () {
    final json = jsonDecode(
      File('test/fixtures/formats/snapshot.v1.json').readAsStringSync(),
    );
    final s = (SessionSnapshot.fromJson(json) as Ok<SessionSnapshot>).value;
    expect(s.patternId, 'box');
    expect(s.length, const SessionLength.cycles(2));
    expect(s.leadIn, isTrue);
    expect(s.clock.state, ClockSnapshotState.running);
    expect(s.clock.elapsed, const Duration(milliseconds: 9500));
  });

  test('anything else is an error', () {
    final good = _snapshot().toJson();
    for (final bad in <Object?>[
      null,
      [1],
      {...good, 'v': 2},
      {...good, 'clock': 'x'},
      {...good, 'patternId': ''},
      {...good, 'patternId': 3},
      {...good, 'length': 3},
      {...good, 'leadIn': 'yes'},
      {...good, 'savedAt': 3},
      {...good, 'savedAt': 'yesterday'},
      {
        ...good,
        'length': {'mode': 'hours', 'value': 1},
      },
      {
        ...good,
        'length': {'mode': 'minutes', 'value': '1'},
      },
      {
        ...good,
        'length': {'mode': 'minutes', 'value': 61},
      },
      {
        ...good,
        'clock': {'v': 1, 'state': 'flying'},
      },
    ]) {
      expect(
        SessionSnapshot.fromJson(bad),
        isA<Error<SessionSnapshot>>(),
        reason: '$bad',
      );
    }
  });
}

import 'package:breathe/data/repositories/session_snapshot_repository.dart';
import 'package:breathe/domain/models/session_length.dart';
import 'package:breathe/domain/models/session_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serenity_core/serenity_core.dart';
import 'package:serenity_test/serenity_test.dart';
import 'package:serenity_time/serenity_time.dart';

SessionSnapshot _snapshot(int seconds) => SessionSnapshot(
  clock: ClockSnapshot.of(
    state: ClockSnapshotState.paused,
    elapsed: Duration(seconds: seconds),
    wallAnchor: null,
    durations: const [Duration(seconds: 4), Duration(seconds: 4)],
  ),
  patternId: 'box',
  length: const SessionLength.cycles(1),
  leadIn: false,
  savedAt: DateTime.utc(2026, 12, 28, 10),
);

void main() {
  test('breathe.v1.snapshot contract, in the session store', () async {
    expect(snapshotKey.store, PrefStore.session);
    await expectPrefKeyContract(
      snapshotKey,
      appKey: 'breathe',
      samples: [_snapshot(1), _snapshot(5)],
      corrupt: ['[1]', '{"v":9}', 'not json', 3, 'null'],
    );
  });

  test('read, save and clear', () async {
    final repo = PrefsSessionSnapshotRepository(memoryPrefs(appKey: 'breathe'));
    expect(repo.read(), isNull);
    expect(await repo.save(_snapshot(2)), isA<Ok<void>>());
    expect(repo.read(), _snapshot(2));
    expect(await repo.clear(), isA<Ok<void>>());
    expect(repo.read(), isNull);
  });
}

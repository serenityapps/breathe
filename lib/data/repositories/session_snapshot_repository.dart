import 'package:breathe/domain/models/session_snapshot.dart';
import 'package:serenity_core/serenity_core.dart';

/// The running session's snapshot (breathe.md F14): in the session store,
/// never backed up (SEC-12).
abstract interface class SessionSnapshotRepository {
  /// The saved snapshot, or null when there is none or it is unreadable.
  SessionSnapshot? read();

  Future<Result<void>> save(SessionSnapshot snapshot);

  Future<Result<void>> clear();
}

/// `breathe.v1.snapshot` in [PrefStore.session]; corrupt or missing → null.
const snapshotKey = PrefKey<SessionSnapshot?>(
  'snapshot',
  version: 1,
  fallback: null,
  codec: JsonPrefCodec(fromJson: _fromJson, toJson: _toJson),
  store: PrefStore.session,
);

Result<SessionSnapshot?> _fromJson(Object? json) =>
    switch (SessionSnapshot.fromJson(json)) {
      Ok(:final value) => Result.ok(value),
      Error(:final error) => Result.error(error),
    };

Object? _toJson(SessionSnapshot? s) => s?.toJson();

/// [SessionSnapshotRepository] on [Prefs].
class PrefsSessionSnapshotRepository implements SessionSnapshotRepository {
  PrefsSessionSnapshotRepository(this._prefs);

  final Prefs _prefs;

  @override
  SessionSnapshot? read() => _prefs.read(snapshotKey);

  @override
  Future<Result<void>> save(SessionSnapshot snapshot) =>
      _prefs.write(snapshotKey, snapshot);

  @override
  Future<Result<void>> clear() => _prefs.remove(snapshotKey);
}

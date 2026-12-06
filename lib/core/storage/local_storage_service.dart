import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../errors/app_failure.dart';
import '../network/cancellation_signal.dart';
import 'local_data_store.dart';

enum LocalStorageIssueKind { operation, cleanup }

final class LocalStorageIssue {
  const LocalStorageIssue({required this.failure, required this.kind});

  final AppFailure failure;
  final LocalStorageIssueKind kind;
}

/// Orders account changes and local operations through one database owner.
final class LocalStorageService {
  LocalStorageService(this._store);

  final LocalDataStore _store;
  final _issues = StreamController<LocalStorageIssue?>.broadcast();
  final _pendingCleanup = <String>{};
  Future<void> _pending = Future.value();
  LocalStorageSession? _current;
  LocalStorageIssue? _issue;
  bool _closed = false;

  LocalStorageIssue? get issue => _issue;
  Stream<LocalStorageIssue?> get issues => _issues.stream;

  LocalStorageSession openSession(String accountScope) {
    if (_closed) throw const AppFailure(AppFailureKind.storage);
    final previous = _current;
    previous?.invalidate();
    if (previous != null) _pendingCleanup.add(previous._scope);
    final scope = sha256.convert(utf8.encode(accountScope)).toString();
    final session = LocalStorageSession._(this, scope);
    _current = session;
    if (_pendingCleanup.isNotEmpty) {
      unawaited(_enqueue(_cleanPreviousAccounts).catchError((Object _) {}));
    }
    return session;
  }

  Future<void> retryCleanup() => _enqueue(_cleanPreviousAccounts);

  void acknowledgeIssue() {
    if (_issue?.kind == LocalStorageIssueKind.operation) _setIssue(null);
  }

  Future<void> _cleanPreviousAccounts() async {
    try {
      for (final scope in _pendingCleanup.toList()) {
        await _store.clearSnapshots(scope);
        _pendingCleanup.remove(scope);
      }
    } catch (_) {
      throw const _StorageCleanupFailure();
    }
    if (_issue?.kind == LocalStorageIssueKind.cleanup) {
      _setIssue(null);
    }
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) async {
      try {
        return await action();
      } on RequestCancelled {
        rethrow;
      } on _StorageCleanupFailure {
        const failure = AppFailure(AppFailureKind.storage);
        _setIssue(
          const LocalStorageIssue(
            failure: failure,
            kind: LocalStorageIssueKind.cleanup,
          ),
        );
        throw failure;
      } catch (_) {
        const failure = AppFailure(AppFailureKind.storage);
        _setIssue(
          const LocalStorageIssue(
            failure: failure,
            kind: LocalStorageIssueKind.operation,
          ),
        );
        throw failure;
      }
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _setIssue(LocalStorageIssue? value) {
    if (_issue?.kind == LocalStorageIssueKind.cleanup &&
        value?.kind == LocalStorageIssueKind.operation &&
        _pendingCleanup.isNotEmpty) {
      return;
    }
    _issue = value;
    if (!_issues.isClosed) _issues.add(value);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _current?.invalidate();
    await _pending;
    try {
      await _store.close();
    } catch (_) {
      throw const AppFailure(AppFailureKind.storage);
    } finally {
      await _issues.close();
    }
  }
}

final class _StorageCleanupFailure implements Exception {
  const _StorageCleanupFailure();
}

/// A handle becomes unusable immediately when its account leaves the app.
final class LocalStorageSession {
  LocalStorageSession._(this._service, this._scope);

  final LocalStorageService _service;
  final String _scope;
  bool _active = true;
  int _snapshotRevision = 0;
  final _removedSnapshots = <String>{};
  bool _snapshotsCleared = false;
  final _writtenSnapshots = <String>{};

  bool get isActive => _active && !_service._closed;
  int get snapshotRevision => _snapshotRevision;

  void invalidate() {
    _active = false;
    _snapshotRevision++;
  }

  Future<T> _run<T>(Future<T> Function(LocalDataStore store) action) {
    return _service._enqueue(() async {
      _checkActive();
      final result = await action(_service._store);
      _checkActive();
      return result;
    });
  }

  void _checkActive() {
    if (!isActive) throw const RequestCancelled();
  }

  Future<LocalHistoryPreferences> readPreferences() =>
      _run((store) => store.readPreferences(_scope));

  Future<void> writePreferences(LocalHistoryPreferences preferences) =>
      _run((store) => store.writePreferences(_scope, preferences));

  Future<String?> readContentControls() =>
      _run((store) => store.readContentControls(_scope));

  Future<void> writeContentControls(String payload) =>
      _run((store) => store.writeContentControls(_scope, payload));

  Future<List<StoredReadingState>> readReadingStates() =>
      _run((store) => store.readReadingStates(_scope));
  Future<void> writeReadingState(StoredReadingState value) =>
      _run((store) => store.writeReadingState(_scope, value));
  Future<void> removeReadingState(String key) =>
      _run((store) => store.removeReadingState(_scope, key));

  Future<List<StoredArtworkVisit>> readBrowsingHistory() =>
      _run((store) => store.readBrowsingHistory(_scope));

  Future<void> recordArtwork(
    StoredArtworkVisit visit, {
    bool Function()? shouldWrite,
  }) => _run((store) async {
    if (shouldWrite?.call() == false) return;
    await store.recordArtwork(_scope, visit, shouldWrite: shouldWrite);
  });

  Future<void> removeArtwork(String artworkId) =>
      _run((store) => store.removeArtwork(_scope, artworkId));

  Future<void> clearBrowsing() => _run((store) => store.clearBrowsing(_scope));

  Future<List<StoredSearchEntry>> readSearchHistory() =>
      _run((store) => store.readSearchHistory(_scope));

  Future<void> recordSearch(
    StoredSearchEntry entry, {
    bool Function()? shouldWrite,
  }) => _run((store) async {
    if (shouldWrite?.call() == false) return;
    await store.recordSearch(_scope, entry, shouldWrite: shouldWrite);
  });

  Future<void> removeSearch(String word, String kind) =>
      _run((store) => store.removeSearch(_scope, word, kind));

  Future<void> clearSearches() => _run((store) => store.clearSearches(_scope));

  Future<StoredSnapshot?> readSnapshot(String key) => _run((store) async {
    if (_service._pendingCleanup.contains(_scope) ||
        _removedSnapshots.contains(key) ||
        (_snapshotsCleared && !_writtenSnapshots.contains(key))) {
      return null;
    }
    final revision = _snapshotRevision;
    final snapshot = await store.readSnapshot(_scope, key);
    return revision == _snapshotRevision ? snapshot : null;
  });

  Future<void> writeSnapshot(
    StoredSnapshot snapshot, {
    required int expectedRevision,
    bool Function()? shouldWrite,
  }) => _run((store) async {
    if (expectedRevision != _snapshotRevision || shouldWrite?.call() == false) {
      return;
    }
    if (_service._pendingCleanup.contains(_scope)) {
      await _service._cleanPreviousAccounts();
    }
    _checkActive();
    if (expectedRevision != _snapshotRevision || shouldWrite?.call() == false) {
      return;
    }
    await store.writeSnapshot(_scope, snapshot);
    if (expectedRevision == _snapshotRevision) {
      _removedSnapshots.remove(snapshot.key);
      _writtenSnapshots.add(snapshot.key);
    }
  });

  Future<void> deleteSnapshot(String key) {
    _checkActive();
    _snapshotRevision++;
    _removedSnapshots.add(key);
    _writtenSnapshots.remove(key);
    return _run((store) => store.deleteSnapshot(_scope, key));
  }

  Future<void> clearSnapshots() {
    _checkActive();
    _snapshotRevision++;
    _snapshotsCleared = true;
    _writtenSnapshots.clear();
    return _run((store) => store.clearSnapshots(_scope));
  }
}

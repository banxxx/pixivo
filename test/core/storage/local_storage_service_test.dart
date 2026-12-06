import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';

void main() {
  late _ControlledStore store;
  late LocalStorageService service;

  setUp(() {
    store = _ControlledStore();
    service = LocalStorageService(store);
  });
  tearDown(() async {
    await service.close();
    await store.memory.close();
  });

  test('switching accounts discards a late read and never starts queued old writes', () async {
    final alice = service.openSession('alice');
    await alice.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: alice.snapshotRevision,
    );
    store.readGate = Completer<void>();
    final oldRead = alice.readSnapshot('feed');
    final readResult = expectLater(oldRead, throwsA(isA<RequestCancelled>()));
    await store.readStarted.future;
    final oldWrite = alice.recordArtwork(_visit('discarded'));
    final writeResult = expectLater(oldWrite, throwsA(isA<RequestCancelled>()));
    final bob = service.openSession('bob');
    expect(alice.isActive, isFalse);
    expect(bob.isActive, isTrue);
    store.readGate!.complete();
    await Future.wait([readResult, writeResult]);
    expect(await bob.readBrowsingHistory(), isEmpty);
    expect(await store.memory.readBrowsingHistory(_scope('alice')), isEmpty);
    expect(await store.memory.readSnapshot(_scope('alice'), 'feed'), isNull);
  });

  test(
    'switch waits for an already started write then removes the old snapshot',
    () async {
      final alice = service.openSession('alice');
      store.writeGate = Completer<void>();
      final writing = alice.writeSnapshot(
        _snapshot('late'),
        expectedRevision: alice.snapshotRevision,
      );
      final result = expectLater(writing, throwsA(isA<RequestCancelled>()));
      await store.writeStarted.future;
      final bob = service.openSession('bob');
      store.writeGate!.complete();
      await result;
      expect(await bob.readSnapshot('late'), isNull);
      expect(await store.memory.readSnapshot(_scope('alice'), 'late'), isNull);
    },
  );

  test('account switch retains scoped histories and preferences and clears snapshots', () async {
    final alice = service.openSession('alice');
    await alice.recordArtwork(_visit('alice-work'));
    await alice.recordSearch(_search('alice word'));
    await alice.writePreferences(
      const LocalHistoryPreferences(searchEnabled: false),
    );
    await alice.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: alice.snapshotRevision,
    );
    final bob = service.openSession('bob');
    expect(await bob.readBrowsingHistory(), isEmpty);
    expect(await bob.readSearchHistory(), isEmpty);
    await bob.recordArtwork(_visit('bob-work'));
    final restored = service.openSession('alice');
    expect(
      (await restored.readBrowsingHistory()).single.artworkId,
      'alice-work',
    );
    expect((await restored.readSearchHistory()).single.word, 'alice word');
    expect((await restored.readPreferences()).searchEnabled, isFalse);
    expect(await restored.readSnapshot('feed'), isNull);
    expect(
      (await store.memory.readBrowsingHistory(_scope('bob'))).single.artworkId,
      'bob-work',
    );
  });

  test(
    'same account reactivation replaces the handle and keeps histories',
    () async {
      final first = service.openSession('alice');
      await first.recordArtwork(_visit('one'));
      await first.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: first.snapshotRevision,
      );
      final second = service.openSession('alice');
      expect(first.isActive, isFalse);
      await expectLater(
        first.readBrowsingHistory(),
        throwsA(isA<RequestCancelled>()),
      );
      expect((await second.readBrowsingHistory()).single.artworkId, 'one');
      expect(await second.readSnapshot('feed'), isNull);
      await second.writeSnapshot(
        _snapshot('fresh'),
        expectedRevision: second.snapshotRevision,
      );
      expect(await second.readSnapshot('fresh'), isNotNull);
    },
  );

  test(
    'clear revision prevents a pre-clear request from reviving snapshots',
    () async {
      final session = service.openSession('alice');
      final revision = session.snapshotRevision;
      await session.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: revision,
      );
      await session.clearSnapshots();
      await session.writeSnapshot(
        _snapshot('late'),
        expectedRevision: revision,
      );
      expect(await session.readSnapshot('feed'), isNull);
      expect(await session.readSnapshot('late'), isNull);
      await session.writeSnapshot(
        _snapshot('new'),
        expectedRevision: session.snapshotRevision,
      );
      expect(await session.readSnapshot('new'), isNotNull);
    },
  );

  test('clear immediately hides an in-progress snapshot read', () async {
    final session = service.openSession('alice');
    await session.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: session.snapshotRevision,
    );
    store.readGate = Completer<void>();
    final reading = session.readSnapshot('feed');
    await store.readStarted.future;
    final clearing = session.clearSnapshots();
    store.readGate!.complete();
    expect(await reading, isNull);
    await clearing;
    expect(await session.readSnapshot('feed'), isNull);
  });

  test('delete failure hides the cached key and permits a fresh successful replacement', () async {
    final session = service.openSession('alice');
    final oldRevision = session.snapshotRevision;
    await session.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: oldRevision,
    );
    store.failDelete = true;
    await expectLater(session.deleteSnapshot('feed'), throwsA(_storageFailure));
    expect(await store.memory.readSnapshot(_scope('alice'), 'feed'), isNotNull);
    expect(await session.readSnapshot('feed'), isNull);
    await session.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: oldRevision,
    );
    expect(await session.readSnapshot('feed'), isNull);
    store.failDelete = false;
    await session.writeSnapshot(
      _snapshot('feed'),
      expectedRevision: session.snapshotRevision,
    );
    expect(await session.readSnapshot('feed'), isNotNull);
  });

  test(
    'clear failure keeps all old snapshots hidden but allows new records',
    () async {
      final session = service.openSession('alice');
      await session.writeSnapshot(
        _snapshot('old'),
        expectedRevision: session.snapshotRevision,
      );
      store.failClear = true;
      await expectLater(session.clearSnapshots(), throwsA(_storageFailure));
      expect(
        await store.memory.readSnapshot(_scope('alice'), 'old'),
        isNotNull,
      );
      expect(await session.readSnapshot('old'), isNull);
      await session.writeSnapshot(
        _snapshot('fresh'),
        expectedRevision: session.snapshotRevision,
      );
      expect(await session.readSnapshot('fresh'), isNotNull);
      expect(await session.readSnapshot('old'), isNull);
      store.failClear = false;
      await session.clearSnapshots();
      expect(await session.readSnapshot('fresh'), isNull);
    },
  );

  test(
    'failed account cleanup hides snapshots until a successful retry',
    () async {
      final first = service.openSession('alice');
      await first.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: first.snapshotRevision,
      );
      store.failClear = true;
      final second = service.openSession('alice');
      expect(await second.readSnapshot('feed'), isNull);
      expect(service.issue?.kind, LocalStorageIssueKind.cleanup);
      service.acknowledgeIssue();
      expect(service.issue?.kind, LocalStorageIssueKind.cleanup);
      await expectLater(
        second.writeSnapshot(
          _snapshot('new'),
          expectedRevision: second.snapshotRevision,
        ),
        throwsA(_storageFailure),
      );
      store.failClear = false;
      await service.retryCleanup();
      expect(service.issue, isNull);
      expect(await store.memory.readSnapshot(_scope('alice'), 'feed'), isNull);
      await second.writeSnapshot(
        _snapshot('new'),
        expectedRevision: second.snapshotRevision,
      );
      expect(await second.readSnapshot('new'), isNotNull);
    },
  );

  test('cleanup retry does not acknowledge a failed ordinary write', () async {
    final session = service.openSession('alice');
    store.failWrite = true;
    await expectLater(
      session.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: session.snapshotRevision,
      ),
      throwsA(_storageFailure),
    );
    expect(service.issue?.kind, LocalStorageIssueKind.operation);
    expect(service.issue?.failure.kind, AppFailureKind.storage);
    await service.retryCleanup();
    expect(service.issue?.kind, LocalStorageIssueKind.operation);
    service.acknowledgeIssue();
    expect(service.issue, isNull);
    expect(store.clearCount, 0);
    expect(await session.readSnapshot('feed'), isNull);
  });

  test(
    'closing the application preserves successful snapshots for reopening',
    () async {
      final session = service.openSession('alice');
      await session.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: session.snapshotRevision,
      );
      await session.recordArtwork(_visit('one'));
      await service.close();
      expect(session.isActive, isFalse);
      expect(store.closeCount, 1);
      expect(store.clearCount, 0);
      service = LocalStorageService(store);
      final reopened = service.openSession('alice');
      expect(await reopened.readSnapshot('feed'), isNotNull);
      expect((await reopened.readBrowsingHistory()).single.artworkId, 'one');
    },
  );

  test(
    'closing waits for started work and cancels queued operations',
    () async {
      final session = service.openSession('alice');
      store.writeGate = Completer<void>();
      final writing = session.writeSnapshot(
        _snapshot('feed'),
        expectedRevision: session.snapshotRevision,
      );
      final writingResult = expectLater(
        writing,
        throwsA(isA<RequestCancelled>()),
      );
      await store.writeStarted.future;
      final queued = session.recordArtwork(_visit('discarded'));
      final queuedResult = expectLater(
        queued,
        throwsA(isA<RequestCancelled>()),
      );
      final closing = service.close();
      expect(store.closeCount, 0);
      store.writeGate!.complete();
      await Future.wait([writingResult, queuedResult, closing]);
      expect(store.closeCount, 1);
      expect(
        await store.memory.readSnapshot(_scope('alice'), 'feed'),
        isNotNull,
      );
      expect(await store.memory.readBrowsingHistory(_scope('alice')), isEmpty);
      expect(() => service.openSession('bob'), throwsA(_storageFailure));
    },
  );

  test('a failing store close still closes the issue stream', () async {
    service.openSession('alice');
    final closed = Completer<void>();
    final subscription = service.issues.listen((_) {}, onDone: closed.complete);
    store.failClose = true;
    await expectLater(service.close(), throwsA(_storageFailure));
    await closed.future;
    await subscription.cancel();
    expect(store.closeCount, 1);
  });
}

final _storageFailure = isA<AppFailure>().having(
  (failure) => failure.kind,
  'kind',
  AppFailureKind.storage,
);

String _scope(String account) =>
    sha256.convert(utf8.encode(account)).toString();

StoredArtworkVisit _visit(String id) => StoredArtworkVisit(
  artworkId: id,
  payload: 'synthetic',
  visitedAt: DateTime.utc(2026, 12, 4),
);

StoredSearchEntry _search(String word) => StoredSearchEntry(
  word: word,
  kind: 'artworks',
  searchedAt: DateTime.utc(2026, 12, 4),
);

StoredSnapshot _snapshot(String key) => StoredSnapshot(
  key: key,
  kind: 'feed',
  payload: 'synthetic',
  savedAt: DateTime.utc(2026, 12, 4),
);

final class _ControlledStore implements LocalDataStore {
  final memory = MemoryLocalDataStore();

  @override
  Future<List<StoredReadingState>> readReadingStates(String scope) =>
      memory.readReadingStates(scope);
  @override
  Future<void> writeReadingState(String scope, StoredReadingState value) =>
      memory.writeReadingState(scope, value);
  @override
  Future<void> removeReadingState(String scope, String key) =>
      memory.removeReadingState(scope, key);

  @override
  Future<String?> readContentControls(String scope) =>
      memory.readContentControls(scope);

  @override
  Future<void> writeContentControls(String scope, String payload) =>
      memory.writeContentControls(scope, payload);
  final readStarted = Completer<void>();
  final writeStarted = Completer<void>();
  Completer<void>? readGate;
  Completer<void>? writeGate;
  bool failDelete = false;
  bool failWrite = false;
  bool failClear = false;
  bool failClose = false;
  int closeCount = 0;
  int clearCount = 0;

  @override
  Future<StoredSnapshot?> readSnapshot(String scope, String key) async {
    final snapshot = await memory.readSnapshot(scope, key);
    if (!readStarted.isCompleted) readStarted.complete();
    await readGate?.future;
    return snapshot;
  }

  @override
  Future<void> writeSnapshot(String scope, StoredSnapshot snapshot) async {
    if (!writeStarted.isCompleted) writeStarted.complete();
    await writeGate?.future;
    if (failWrite) throw StateError('synthetic write failure');
    await memory.writeSnapshot(scope, snapshot);
  }

  @override
  Future<void> deleteSnapshot(String scope, String key) async {
    if (failDelete) throw StateError('synthetic delete failure');
    await memory.deleteSnapshot(scope, key);
  }

  @override
  Future<void> clearSnapshots(String scope) async {
    clearCount++;
    if (failClear) throw StateError('synthetic clear failure');
    await memory.clearSnapshots(scope);
  }

  @override
  Future<void> close() async {
    closeCount++;
    if (failClose) throw StateError('synthetic close failure');
  }

  @override
  Future<LocalHistoryPreferences> readPreferences(String scope) =>
      memory.readPreferences(scope);

  @override
  Future<void> writePreferences(String scope, LocalHistoryPreferences value) =>
      memory.writePreferences(scope, value);

  @override
  Future<List<StoredArtworkVisit>> readBrowsingHistory(String scope) =>
      memory.readBrowsingHistory(scope);

  @override
  Future<void> recordArtwork(
    String scope,
    StoredArtworkVisit visit, {
    bool Function()? shouldWrite,
  }) => memory.recordArtwork(scope, visit, shouldWrite: shouldWrite);

  @override
  Future<void> removeArtwork(String scope, String artworkId) =>
      memory.removeArtwork(scope, artworkId);

  @override
  Future<void> clearBrowsing(String scope) => memory.clearBrowsing(scope);

  @override
  Future<List<StoredSearchEntry>> readSearchHistory(String scope) =>
      memory.readSearchHistory(scope);

  @override
  Future<void> recordSearch(
    String scope,
    StoredSearchEntry entry, {
    bool Function()? shouldWrite,
  }) => memory.recordSearch(scope, entry, shouldWrite: shouldWrite);

  @override
  Future<void> removeSearch(String scope, String word, String kind) =>
      memory.removeSearch(scope, word, kind);

  @override
  Future<void> clearSearches(String scope) => memory.clearSearches(scope);
}

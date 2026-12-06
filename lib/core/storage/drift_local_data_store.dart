import 'package:drift/drift.dart';

import '../errors/app_failure.dart';
import 'app_database.dart';
import 'local_data_store.dart';

final class DriftLocalDataStore implements LocalDataStore {
  DriftLocalDataStore(this.database, {this.beforeClose});

  final AppDatabase database;
  final Future<void> Function()? beforeClose;
  bool _closed = false;

  Future<T> _run<T>(Future<T> Function() operation) async {
    if (_closed) throw const AppFailure(AppFailureKind.storage);
    try {
      return await operation();
    } catch (_) {
      throw const AppFailure(AppFailureKind.storage);
    }
  }

  Future<void> _recordIfAllowed(
    bool Function()? allowed,
    Future<void> Function() action,
  ) => _run(() async {
    try {
      await database.transaction(() async {
        if (allowed?.call() == false) return;
        await action();
        // A privacy change while SQLite was writing rolls the transaction back,
        // including deduplication and limit pruning of earlier history.
        if (allowed?.call() == false) throw const _HistoryWriteSkipped();
      });
    } on _HistoryWriteSkipped {
      // Pausing a record is not a storage failure.
    }
  });
  @override
  Future<List<StoredReadingState>> readReadingStates(String scope) =>
      _run(() async {
        final rows =
            await (database.select(database.readingStates)
                  ..where((row) => row.accountScope.equals(scope))
                  ..orderBy([
                    (row) => OrderingTerm.desc(row.updatedAt),
                    (row) => OrderingTerm.asc(row.entryKey),
                  ]))
                .get();
        return [
          for (final row in rows)
            StoredReadingState(
              key: row.entryKey,
              payload: row.payload,
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                row.updatedAt,
                isUtc: true,
              ),
            ),
        ];
      });

  @override
  Future<void> writeReadingState(String scope, StoredReadingState value) =>
      _run(
        () => database.transaction(() async {
          final previous =
              await (database.select(database.readingStates)..where(
                    (row) =>
                        row.accountScope.equals(scope) &
                        row.entryKey.equals(value.key),
                  ))
                  .getSingleOrNull();
          if (previous != null &&
              previous.updatedAt > value.updatedAt.millisecondsSinceEpoch) {
            return;
          }
          await database
              .into(database.readingStates)
              .insertOnConflictUpdate(
                ReadingStatesCompanion.insert(
                  accountScope: scope,
                  entryKey: value.key,
                  payload: value.payload,
                  updatedAt: value.updatedAt.millisecondsSinceEpoch,
                ),
              );
          final expired =
              await (database.select(database.readingStates)
                    ..where(
                      (row) =>
                          row.accountScope.equals(scope) &
                          row.entryKey.like(
                            value.key.startsWith('novel:') ||
                                    value.key == 'novel-preferences'
                                ? 'novel:%'
                                : 'artwork:%',
                          ),
                    )
                    ..orderBy([
                      (row) => OrderingTerm.desc(row.updatedAt),
                      (row) => OrderingTerm.asc(row.entryKey),
                    ])
                    ..limit(10000, offset: readingProgressLimit))
                  .get();
          for (final entry in expired) {
            await (database.delete(database.readingStates)..where(
                  (row) =>
                      row.accountScope.equals(scope) &
                      row.entryKey.equals(entry.entryKey),
                ))
                .go();
          }
        }),
      );

  @override
  Future<void> removeReadingState(String scope, String key) => _run(() async {
    await (database.delete(database.readingStates)..where(
          (row) => row.accountScope.equals(scope) & row.entryKey.equals(key),
        ))
        .go();
  });

  Future<LocalHistoryPreferences> _readPreferences(String scope) async {
    final row = await (database.select(
      database.localPreferences,
    )..where((row) => row.accountScope.equals(scope))).getSingleOrNull();
    return row == null
        ? const LocalHistoryPreferences()
        : LocalHistoryPreferences(
            browsingEnabled: row.browsingEnabled,
            searchEnabled: row.searchEnabled,
          );
  }

  @override
  Future<LocalHistoryPreferences> readPreferences(String scope) =>
      _run(() => _readPreferences(scope));

  @override
  Future<String?> readContentControls(String scope) => _run(() async {
    final row = await (database.select(
      database.contentControls,
    )..where((row) => row.accountScope.equals(scope))).getSingleOrNull();
    return row?.payload;
  });

  @override
  Future<void> writeContentControls(String scope, String payload) =>
      _run(() async {
        await database
            .into(database.contentControls)
            .insertOnConflictUpdate(
              ContentControlsCompanion.insert(
                accountScope: scope,
                payload: payload,
              ),
            );
      });

  @override
  Future<void> writePreferences(String scope, LocalHistoryPreferences value) =>
      _run(() async {
        await database
            .into(database.localPreferences)
            .insertOnConflictUpdate(
              LocalPreferencesCompanion.insert(
                accountScope: scope,
                browsingEnabled: Value(value.browsingEnabled),
                searchEnabled: Value(value.searchEnabled),
              ),
            );
      });

  @override
  Future<List<StoredArtworkVisit>> readBrowsingHistory(String scope) =>
      _run(() async {
        final rows =
            await (database.select(database.browsingVisits)
                  ..where((row) => row.accountScope.equals(scope))
                  ..orderBy([
                    (row) => OrderingTerm.desc(row.visitedAt),
                    (row) => OrderingTerm.asc(row.artworkId),
                  ]))
                .get();
        return List.unmodifiable(
          rows.map(
            (row) => StoredArtworkVisit(
              artworkId: row.artworkId,
              payload: row.payload,
              visitedAt: _date(row.visitedAt),
            ),
          ),
        );
      });

  @override
  Future<void> recordArtwork(
    String scope,
    StoredArtworkVisit visit, {
    bool Function()? shouldWrite,
  }) => _recordIfAllowed(shouldWrite, () async {
    if (!(await _readPreferences(scope)).browsingEnabled) return;
    final previous =
        await (database.select(database.browsingVisits)..where(
              (row) =>
                  row.accountScope.equals(scope) &
                  row.artworkId.equals(visit.artworkId),
            ))
            .getSingleOrNull();
    final timestamp = visit.visitedAt.microsecondsSinceEpoch;
    if (previous != null && previous.visitedAt > timestamp) return;
    if (shouldWrite?.call() == false) return;
    await database
        .into(database.browsingVisits)
        .insertOnConflictUpdate(
          BrowsingVisitsCompanion.insert(
            accountScope: scope,
            artworkId: visit.artworkId,
            payload: visit.payload,
            visitedAt: timestamp,
          ),
        );
    await database.customStatement(
      'DELETE FROM browsing_visits WHERE account_scope = ? '
      'AND artwork_id IN (SELECT artwork_id FROM browsing_visits '
      'WHERE account_scope = ? ORDER BY visited_at DESC, artwork_id ASC '
      'LIMIT -1 OFFSET ?)',
      [scope, scope, browsingHistoryLimit],
    );
  });

  @override
  Future<void> removeArtwork(String scope, String artworkId) => _run(() async {
    await (database.delete(database.browsingVisits)..where(
          (row) =>
              row.accountScope.equals(scope) & row.artworkId.equals(artworkId),
        ))
        .go();
  });

  @override
  Future<void> clearBrowsing(String scope) => _run(() async {
    await (database.delete(
      database.browsingVisits,
    )..where((row) => row.accountScope.equals(scope))).go();
  });

  @override
  Future<List<StoredSearchEntry>> readSearchHistory(String scope) =>
      _run(() async {
        final rows =
            await (database.select(database.searchEntries)
                  ..where((row) => row.accountScope.equals(scope))
                  ..orderBy([
                    (row) => OrderingTerm.desc(row.searchedAt),
                    (row) => OrderingTerm.asc(row.word),
                    (row) => OrderingTerm.asc(row.kind),
                  ]))
                .get();
        return List.unmodifiable(
          rows.map(
            (row) => StoredSearchEntry(
              word: row.word,
              kind: row.kind,
              searchedAt: _date(row.searchedAt),
            ),
          ),
        );
      });

  @override
  Future<void> recordSearch(
    String scope,
    StoredSearchEntry entry, {
    bool Function()? shouldWrite,
  }) => _recordIfAllowed(shouldWrite, () async {
    if (entry.word.isEmpty || !(await _readPreferences(scope)).searchEnabled) {
      return;
    }
    final previous =
        await (database.select(database.searchEntries)..where(
              (row) =>
                  row.accountScope.equals(scope) &
                  row.word.equals(entry.word) &
                  row.kind.equals(entry.kind),
            ))
            .getSingleOrNull();
    final timestamp = entry.searchedAt.microsecondsSinceEpoch;
    if (previous != null && previous.searchedAt > timestamp) return;
    if (shouldWrite?.call() == false) return;
    await database
        .into(database.searchEntries)
        .insertOnConflictUpdate(
          SearchEntriesCompanion.insert(
            accountScope: scope,
            word: entry.word,
            kind: entry.kind,
            searchedAt: timestamp,
          ),
        );
    await database.customStatement(
      'DELETE FROM search_entries WHERE account_scope = ? '
      'AND rowid IN (SELECT rowid FROM search_entries '
      'WHERE account_scope = ? ORDER BY searched_at DESC, word ASC, kind ASC '
      'LIMIT -1 OFFSET ?)',
      [scope, scope, searchHistoryLimit],
    );
  });

  @override
  Future<void> removeSearch(String scope, String word, String kind) =>
      _run(() async {
        await (database.delete(database.searchEntries)..where(
              (row) =>
                  row.accountScope.equals(scope) &
                  row.word.equals(normalizeHistoryWord(word)) &
                  row.kind.equals(kind),
            ))
            .go();
      });

  @override
  Future<void> clearSearches(String scope) => _run(() async {
    await (database.delete(
      database.searchEntries,
    )..where((row) => row.accountScope.equals(scope))).go();
  });

  @override
  Future<StoredSnapshot?> readSnapshot(String scope, String key) =>
      _run(() async {
        final row =
            await (database.select(database.metadataSnapshots)..where(
                  (row) =>
                      row.accountScope.equals(scope) &
                      row.snapshotKey.equals(key),
                ))
                .getSingleOrNull();
        return row == null
            ? null
            : StoredSnapshot(
                key: row.snapshotKey,
                kind: row.kind,
                payload: row.payload,
                savedAt: _date(row.savedAt),
              );
      });

  @override
  Future<void> writeSnapshot(String scope, StoredSnapshot snapshot) => _run(
    () => database.transaction(() async {
      final previous =
          await (database.select(database.metadataSnapshots)..where(
                (row) =>
                    row.accountScope.equals(scope) &
                    row.snapshotKey.equals(snapshot.key),
              ))
              .getSingleOrNull();
      final timestamp = snapshot.savedAt.microsecondsSinceEpoch;
      if (previous != null && previous.savedAt > timestamp) return;
      await database
          .into(database.metadataSnapshots)
          .insertOnConflictUpdate(
            MetadataSnapshotsCompanion.insert(
              accountScope: scope,
              snapshotKey: snapshot.key,
              kind: snapshot.kind,
              payload: snapshot.payload,
              savedAt: timestamp,
            ),
          );
      await database.customStatement(
        'DELETE FROM metadata_snapshots WHERE account_scope = ? '
        'AND snapshot_key IN (SELECT snapshot_key FROM metadata_snapshots '
        'WHERE account_scope = ? AND kind = ? '
        'ORDER BY saved_at DESC, snapshot_key ASC LIMIT -1 OFFSET ?)',
        [
          scope,
          scope,
          snapshot.kind,
          snapshot.kind == 'detail' ? detailSnapshotLimit : feedSnapshotLimit,
        ],
      );
    }),
  );

  @override
  Future<void> deleteSnapshot(String scope, String key) => _run(() async {
    await (database.delete(database.metadataSnapshots)..where(
          (row) => row.accountScope.equals(scope) & row.snapshotKey.equals(key),
        ))
        .go();
  });

  @override
  Future<void> clearSnapshots(String scope) => _run(() async {
    await (database.delete(
      database.metadataSnapshots,
    )..where((row) => row.accountScope.equals(scope))).go();
  });

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      try {
        await beforeClose?.call();
      } finally {
        await database.close();
      }
    } catch (_) {
      throw const AppFailure(AppFailureKind.storage);
    }
  }
}

DateTime _date(int microseconds) =>
    DateTime.fromMicrosecondsSinceEpoch(microseconds, isUtc: true);

class _HistoryWriteSkipped implements Exception {
  const _HistoryWriteSkipped();
}

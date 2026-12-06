import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/storage/app_database.dart';
import 'package:pixivo/core/storage/drift_local_data_store.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';

final _baseTime = DateTime.utc(2026, 12, 4);

void main() {
  final factories = <String, LocalDataStore Function()>{
    'memory': MemoryLocalDataStore.new,
    'drift': () => DriftLocalDataStore(AppDatabase(NativeDatabase.memory())),
  };

  for (final factory in factories.entries) {
    group(factory.key, () {
      late LocalDataStore store;

      setUp(() => store = factory.value());
      tearDown(() => store.close());

      test('recording guard preserves existing history without accepting a new row', () async {
        await store.recordArtwork('synthetic', _visit('saved', 1));
        await store.recordArtwork(
          'synthetic',
          _visit('blocked', 2),
          shouldWrite: () => false,
        );
        await store.recordSearch(
          'synthetic',
          StoredSearchEntry(
            word: 'blocked',
            kind: 'artworks',
            searchedAt: _baseTime,
          ),
          shouldWrite: () => false,
        );
        expect(
          (await store.readBrowsingHistory('synthetic')).single.artworkId,
          'saved',
        );
        expect(await store.readSearchHistory('synthetic'), isEmpty);
      });

      if (factory.key == 'drift') {
        test(
          'privacy closing during the transaction rolls back the replacement',
          () async {
            await store.recordArtwork(
              'synthetic',
              _visit('saved', 1, payload: 'old'),
            );
            var checks = 0;
            await store.recordArtwork(
              'synthetic',
              _visit('saved', 2, payload: 'new'),
              shouldWrite: () => ++checks < 3,
            );
            expect(
              (await store.readBrowsingHistory('synthetic')).single.payload,
              'old',
            );
            checks = 0;
            await store.recordSearch(
              'synthetic',
              StoredSearchEntry(
                word: 'blocked',
                kind: 'artworks',
                searchedAt: _baseTime,
              ),
              shouldWrite: () => ++checks < 3,
            );
            expect(await store.readSearchHistory('synthetic'), isEmpty);
          },
        );
      }

      test(
        'new accounts have independent default recording preferences',
        () async {
          expect(
            await store.readPreferences('alice'),
            const LocalHistoryPreferences(),
          );
          await store.writePreferences(
            'alice',
            const LocalHistoryPreferences(browsingEnabled: false),
          );
          expect(
            (await store.readPreferences('alice')).browsingEnabled,
            isFalse,
          );
          expect(
            await store.readPreferences('bob'),
            const LocalHistoryPreferences(),
          );
        },
      );

      test(
        'repeat visits replace content and move to most recent position',
        () async {
          await store.recordArtwork('alice', _visit('one', 1));
          await store.recordArtwork('alice', _visit('two', 2));
          await store.recordArtwork(
            'alice',
            _visit('one', 3, payload: 'updated'),
          );
          final visits = await store.readBrowsingHistory('alice');
          expect(visits.map((entry) => entry.artworkId), ['one', 'two']);
          expect(visits.first.payload, 'updated');
          expect(
            visits.first.visitedAt,
            _baseTime.add(const Duration(microseconds: 3)),
          );
          expect(visits.first.visitedAt.isUtc, isTrue);
        },
      );

      test('late records cannot replace newer content or timestamps', () async {
        await store.recordArtwork('alice', _visit('one', 9, payload: 'new'));
        await store.recordArtwork('alice', _visit('one', 2, payload: 'old'));
        await store.recordSearch('alice', _search('word', 9));
        await store.recordSearch('alice', _search('word', 2));
        await store.writeSnapshot(
          'alice',
          _snapshot('feed', 9, payload: 'new'),
        );
        await store.writeSnapshot(
          'alice',
          _snapshot('feed', 2, payload: 'old'),
        );
        expect(
          (await store.readBrowsingHistory('alice')).single.payload,
          'new',
        );
        expect(
          (await store.readSearchHistory('alice')).single.searchedAt,
          _baseTime.add(const Duration(microseconds: 9)),
        );
        expect((await store.readSnapshot('alice', 'feed'))!.payload, 'new');
      });

      test(
        'disabling either recording option preserves existing records',
        () async {
          await store.recordArtwork('alice', _visit('one', 1));
          await store.recordSearch('alice', _search('first', 1));
          await store.writePreferences(
            'alice',
            const LocalHistoryPreferences(
              browsingEnabled: false,
              searchEnabled: false,
            ),
          );
          await store.recordArtwork('alice', _visit('two', 2));
          await store.recordSearch('alice', _search('second', 2));
          expect(
            (await store.readBrowsingHistory('alice')).single.artworkId,
            'one',
          );
          expect((await store.readSearchHistory('alice')).single.word, 'first');
          await store.writePreferences(
            'alice',
            const LocalHistoryPreferences(),
          );
          await store.recordArtwork('alice', _visit('two', 2));
          await store.recordSearch('alice', _search('second', 2));
          expect(await store.readBrowsingHistory('alice'), hasLength(2));
          expect(await store.readSearchHistory('alice'), hasLength(2));
        },
      );

      test('normalized searches deduplicate by word and result kind', () async {
        await store.recordSearch('alice', _search('  blue\n sky ', 1));
        await store.recordSearch('alice', _search('blue   sky', 2));
        await store.recordSearch(
          'alice',
          _search('blue sky', 3, kind: 'artists'),
        );
        await store.recordSearch('alice', _search('   ', 4));
        final searches = await store.readSearchHistory('alice');
        expect(searches.map((entry) => entry.word), ['blue sky', 'blue sky']);
        expect(searches.map((entry) => entry.kind), ['artists', 'artworks']);
        await store.removeSearch('alice', ' blue\t sky ', 'artists');
        expect(
          (await store.readSearchHistory('alice')).single.kind,
          'artworks',
        );
      });

      test(
        'individual and complete deletion stay within an account and category',
        () async {
          for (final account in ['alice', 'bob']) {
            await store.recordArtwork(account, _visit('one', 1));
            await store.recordArtwork(account, _visit('two', 2));
            await store.recordSearch(account, _search('first', 1));
            await store.recordSearch(account, _search('second', 2));
            await store.writeSnapshot(account, _snapshot('feed', 1));
            await store.writeSnapshot(
              account,
              _snapshot('detail', 2, kind: 'detail'),
            );
          }
          await store.removeArtwork('alice', 'one');
          await store.removeSearch('alice', 'first', 'artworks');
          await store.deleteSnapshot('alice', 'feed');
          expect(
            (await store.readBrowsingHistory('alice')).single.artworkId,
            'two',
          );
          expect(
            (await store.readSearchHistory('alice')).single.word,
            'second',
          );
          expect(await store.readSnapshot('alice', 'feed'), isNull);
          expect(await store.readSnapshot('alice', 'detail'), isNotNull);
          await store.clearBrowsing('alice');
          expect(await store.readBrowsingHistory('alice'), isEmpty);
          expect(await store.readSearchHistory('alice'), hasLength(1));
          await store.clearSearches('alice');
          await store.clearSnapshots('alice');
          expect(await store.readSearchHistory('alice'), isEmpty);
          expect(await store.readSnapshot('alice', 'detail'), isNull);
          expect(await store.readBrowsingHistory('bob'), hasLength(2));
          expect(await store.readSearchHistory('bob'), hasLength(2));
          expect(await store.readSnapshot('bob', 'feed'), isNotNull);
          expect(await store.readSnapshot('bob', 'detail'), isNotNull);
        },
      );

      test('clear operations retain recording preferences', () async {
        const preferences = LocalHistoryPreferences(
          browsingEnabled: false,
          searchEnabled: false,
        );
        await store.writePreferences('alice', preferences);
        await store.clearBrowsing('alice');
        await store.clearSearches('alice');
        await store.clearSnapshots('alice');
        expect(await store.readPreferences('alice'), preferences);
      });

      test(
        'history limits retain the newest records for each account',
        () async {
          await store.recordArtwork('bob', _visit('other', 0));
          await store.recordSearch('bob', _search('other', 0));
          for (var index = 0; index <= browsingHistoryLimit; index++) {
            await store.recordArtwork('alice', _visit('work-$index', index));
          }
          for (var index = 0; index <= searchHistoryLimit; index++) {
            await store.recordSearch('alice', _search('word-$index', index));
          }
          final visits = await store.readBrowsingHistory('alice');
          final searches = await store.readSearchHistory('alice');
          expect(visits, hasLength(browsingHistoryLimit));
          expect(visits.first.artworkId, 'work-$browsingHistoryLimit');
          expect(visits.last.artworkId, 'work-1');
          expect(searches, hasLength(searchHistoryLimit));
          expect(searches.last.word, 'word-1');
          expect(await store.readBrowsingHistory('bob'), hasLength(1));
          expect(await store.readSearchHistory('bob'), hasLength(1));
        },
      );

      test('feed and detail snapshot limits are independent', () async {
        await store.writeSnapshot('bob', _snapshot('feed-0', 0));
        for (var index = 0; index <= feedSnapshotLimit; index++) {
          await store.writeSnapshot('alice', _snapshot('feed-$index', index));
        }
        for (var index = 0; index <= detailSnapshotLimit; index++) {
          await store.writeSnapshot(
            'alice',
            _snapshot('detail-$index', index, kind: 'detail'),
          );
        }
        expect(await store.readSnapshot('alice', 'feed-0'), isNull);
        expect(await store.readSnapshot('alice', 'detail-0'), isNull);
        expect(await store.readSnapshot('alice', 'feed-1'), isNotNull);
        expect(await store.readSnapshot('alice', 'detail-1'), isNotNull);
        expect(await store.readSnapshot('bob', 'feed-0'), isNotNull);
      });

      test(
        'closed storage rejects reads and writes with a safe failure',
        () async {
          await store.close();
          await expectLater(
            store.readPreferences('alice'),
            throwsA(_storageFailure),
          );
          await expectLater(
            store.recordSearch('alice', _search('word', 1)),
            throwsA(_storageFailure),
          );
        },
      );
    });
  }

  group('SQLite lifecycle', () {
    late Directory directory;
    late File file;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'pixivo-s13-synthetic-',
      );
      file = File('${directory.path}${Platform.pathSeparator}synthetic.sqlite');
    });
    tearDown(() => directory.delete(recursive: true));

    test(
      'closing and reopening restores all synthetic data and preferences',
      () async {
        var store = DriftLocalDataStore(AppDatabase(NativeDatabase(file)));
        await store.recordArtwork('alice', _visit('one', 1));
        await store.recordSearch('alice', _search('synthetic flower', 2));
        await store.writeSnapshot('alice', _snapshot('feed', 3));
        await store.writePreferences(
          'alice',
          const LocalHistoryPreferences(searchEnabled: false),
        );
        await store.close();
        store = DriftLocalDataStore(AppDatabase(NativeDatabase(file)));
        try {
          expect(
            (await store.readBrowsingHistory('alice')).single.artworkId,
            'one',
          );
          expect(
            (await store.readSearchHistory('alice')).single.word,
            'synthetic flower',
          );
          expect(
            (await store.readSnapshot('alice', 'feed'))!.payload,
            'synthetic',
          );
          expect((await store.readPreferences('alice')).searchEnabled, isFalse);
          expect(await store.readBrowsingHistory('bob'), isEmpty);
        } finally {
          await store.close();
        }
      },
    );

    test('v1 migration preserves histories and preferences while adding snapshot storage', () async {
      final legacy = _LegacyDatabase(NativeDatabase(file));
      await legacy.customStatement(
        'INSERT INTO local_preferences (account_scope, browsing_enabled, search_enabled) '
        'VALUES (?, ?, ?)',
        ['alice', 0, 1],
      );
      await legacy.customStatement(
        'INSERT INTO browsing_visits (account_scope, artwork_id, payload, visited_at) '
        'VALUES (?, ?, ?, ?)',
        [
          'alice',
          'legacy-work',
          'legacy-synthetic',
          _baseTime.microsecondsSinceEpoch,
        ],
      );
      await legacy.customStatement(
        'INSERT INTO search_entries (account_scope, word, kind, searched_at) '
        'VALUES (?, ?, ?, ?)',
        ['alice', 'legacy word', 'artworks', _baseTime.microsecondsSinceEpoch],
      );
      await legacy.close();
      final database = AppDatabase(NativeDatabase(file));
      final store = DriftLocalDataStore(database);
      try {
        expect((await store.readPreferences('alice')).browsingEnabled, isFalse);
        expect(
          (await store.readBrowsingHistory('alice')).single.payload,
          'legacy-synthetic',
        );
        expect(
          (await store.readSearchHistory('alice')).single.word,
          'legacy word',
        );
        expect(
          await store.readPreferences('bob'),
          const LocalHistoryPreferences(),
        );
        await store.writeSnapshot('alice', _snapshot('new-feed', 1));
        expect(await store.readSnapshot('alice', 'new-feed'), isNotNull);
        final version = await database
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 5);
        final indexes = await database
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE '%_recent'",
            )
            .get();
        expect(indexes, hasLength(4));
      } finally {
        await store.close();
      }
    });

    test('failed writes leave earlier data and preferences readable', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final store = DriftLocalDataStore(database);
      try {
        await store.recordArtwork('alice', _visit('one', 1));
        await database.customStatement('PRAGMA query_only = ON');
        await expectLater(
          store.recordArtwork('alice', _visit('two', 2)),
          throwsA(_storageFailure),
        );
        await expectLater(
          store.writePreferences(
            'alice',
            const LocalHistoryPreferences(browsingEnabled: false),
          ),
          throwsA(_storageFailure),
        );
        expect(
          (await store.readBrowsingHistory('alice')).single.artworkId,
          'one',
        );
        expect(
          await store.readPreferences('alice'),
          const LocalHistoryPreferences(),
        );
        await database.customStatement('PRAGMA query_only = OFF');
        await store.recordArtwork('alice', _visit('two', 2));
        expect(await store.readBrowsingHistory('alice'), hasLength(2));
      } finally {
        await store.close();
      }
    });

    test(
      'an injected unavailable executor becomes a safe storage error',
      () async {
        final executor = LazyDatabase(() async {
          throw const FileSystemException('synthetic unavailable disk');
        });
        final store = DriftLocalDataStore(AppDatabase(executor));
        try {
          await expectLater(
            store.readPreferences('alice'),
            throwsA(_storageFailure),
          );
          await expectLater(
            store.recordArtwork('alice', _visit('one', 1)),
            throwsA(_storageFailure),
          );
        } finally {
          await expectLater(store.close(), throwsA(_storageFailure));
        }
      },
    );

    test('a pruning failure rolls back the newly inserted snapshot', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final store = DriftLocalDataStore(database);
      try {
        for (var index = 0; index < feedSnapshotLimit; index++) {
          await store.writeSnapshot('alice', _snapshot('feed-$index', index));
        }
        await database.customStatement(
          'CREATE TRIGGER synthetic_prune_failure BEFORE DELETE ON metadata_snapshots '
          "BEGIN SELECT RAISE(ABORT, 'synthetic failed write'); END",
        );
        await expectLater(
          store.writeSnapshot(
            'alice',
            _snapshot('additional', feedSnapshotLimit),
          ),
          throwsA(_storageFailure),
        );
        expect(await store.readSnapshot('alice', 'additional'), isNull);
        expect(await store.readSnapshot('alice', 'feed-0'), isNotNull);
        await database.customStatement('DROP TRIGGER synthetic_prune_failure');
        await store.writeSnapshot(
          'alice',
          _snapshot('additional', feedSnapshotLimit),
        );
        expect(await store.readSnapshot('alice', 'additional'), isNotNull);
        expect(await store.readSnapshot('alice', 'feed-0'), isNull);
      } finally {
        await store.close();
      }
    });
  });
}

final _storageFailure = isA<AppFailure>().having(
  (failure) => failure.kind,
  'kind',
  AppFailureKind.storage,
);

StoredArtworkVisit _visit(
  String id,
  int offset, {
  String payload = 'synthetic',
}) => StoredArtworkVisit(
  artworkId: id,
  payload: payload,
  visitedAt: _baseTime.add(Duration(microseconds: offset)),
);

StoredSearchEntry _search(
  String word,
  int offset, {
  String kind = 'artworks',
}) => StoredSearchEntry(
  word: word,
  kind: kind,
  searchedAt: _baseTime.add(Duration(microseconds: offset)),
);

StoredSnapshot _snapshot(
  String key,
  int offset, {
  String kind = 'feed',
  String payload = 'synthetic',
}) => StoredSnapshot(
  key: key,
  kind: kind,
  payload: payload,
  savedAt: _baseTime.add(Duration(microseconds: offset)),
);

/// A fixed, synthetic v1 schema is independent of the current generated tables.
class _LegacyDatabase extends GeneratedDatabase {
  _LegacyDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE local_preferences ('
        'account_scope TEXT NOT NULL PRIMARY KEY, '
        'browsing_enabled INTEGER NOT NULL DEFAULT 1, '
        'search_enabled INTEGER NOT NULL DEFAULT 1)',
      );
      await customStatement(
        'CREATE TABLE browsing_visits ('
        'account_scope TEXT NOT NULL, artwork_id TEXT NOT NULL, '
        'payload TEXT NOT NULL, visited_at INTEGER NOT NULL, '
        'PRIMARY KEY (account_scope, artwork_id))',
      );
      await customStatement(
        'CREATE TABLE search_entries ('
        'account_scope TEXT NOT NULL, word TEXT NOT NULL, kind TEXT NOT NULL, '
        'searched_at INTEGER NOT NULL, PRIMARY KEY (account_scope, word, kind))',
      );
    },
  );
}

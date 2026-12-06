import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/storage/app_database.dart';
import 'package:pixivo/core/storage/drift_local_data_store.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/manga/data/stored_manga_reading_repository.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

MangaReadingProgress progress(int page) => MangaReadingProgress(
  artwork: demoMangaDetails.first.artwork,
  pageIndex: page,
  pageCount: 4,
  updatedAt: DateTime.utc(2026, 12, 4, 0, 0, page),
);

void main() {
  test(
    'progress and direction are isolated by account and survive reopen',
    () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      var repository = StoredMangaReadingRepository(
        service.openSession('synthetic-A'),
      );
      await repository.saveProgress(progress(2));
      await repository.savePreferences(
        const MangaReadingPreferences(
          mode: MangaReadingMode.continuous,
          doublePage: true,
        ),
      );
      repository = StoredMangaReadingRepository(
        service.openSession('synthetic-B'),
      );
      expect((await repository.read()).entries, isEmpty);
      repository = StoredMangaReadingRepository(
        service.openSession('synthetic-A'),
      );
      final library = await repository.read();
      expect(library.entries.single.pageIndex, 2);
      expect(library.entries.single.artwork.series?.id, 'demo-manga');
      expect(library.preferences.mode, MangaReadingMode.continuous);
      expect(library.preferences.doublePage, isTrue);
    },
  );
  test('stale progress timestamp cannot replace newer record', () async {
    final service = LocalStorageService(MemoryLocalDataStore());
    addTearDown(service.close);
    final repository = StoredMangaReadingRepository(
      service.openSession('synthetic-A'),
    );
    await repository.saveProgress(progress(3));
    await repository.saveProgress(progress(1));
    expect((await repository.read()).entries.single.pageIndex, 3);
    await repository.removeProgress('demo-chapter-1');
    expect((await repository.read()).entries, isEmpty);
  });
  for (final raw in [
    'broken',
    '{"version":2}',
    '{"version":1,"mode":"future","doublePage":false}',
  ]) {
    test('damaged or future reading state is retained $raw', () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final session = service.openSession('synthetic-A');
      await session.writeReadingState(
        StoredReadingState(
          key: 'preferences',
          payload: raw,
          updatedAt: DateTime.utc(2026),
        ),
      );
      await expectLater(
        StoredMangaReadingRepository(session).read(),
        throwsA(isA<AppFailure>()),
      );
      expect((await session.readReadingStates()).single.payload, raw);
    });
  }
  test(
    'temporary SQLite restores reading state without real personal data',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'pixivo-s16-synthetic-',
      );
      final file = File('${directory.path}/reading.sqlite');
      try {
        var service = LocalStorageService(
          DriftLocalDataStore(AppDatabase(NativeDatabase(file))),
        );
        await StoredMangaReadingRepository(service.openSession('synthetic-A'))
            .saveProgress(progress(3));
        await service.close();
        service = LocalStorageService(
          DriftLocalDataStore(AppDatabase(NativeDatabase(file))),
        );
        try {
          expect(
            (await StoredMangaReadingRepository(
              service.openSession('synthetic-A'),
            ).read()).entries.single.pageIndex,
            3,
          );
        } finally {
          await service.close();
        }
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );
  for (final useSqlite in [false, true]) {
    test(
      'reading records are bounded for sqlite=$useSqlite without removing preferences',
      () async {
        final store = useSqlite
            ? DriftLocalDataStore(AppDatabase(NativeDatabase.memory()))
            : MemoryLocalDataStore();
        addTearDown(store.close);
        await store.writeReadingState(
          'synthetic',
          StoredReadingState(
            key: 'preferences',
            payload: 'synthetic',
            updatedAt: DateTime.utc(2025),
          ),
        );
        for (var index = 0; index < 205; index++) {
          await store.writeReadingState(
            'synthetic',
            StoredReadingState(
              key: 'artwork:$index',
              payload: 'synthetic',
              updatedAt: DateTime.utc(2026).add(Duration(seconds: index)),
            ),
          );
        }
        final rows = await store.readReadingStates('synthetic');
        expect(rows.length, 201);
        expect(rows.any((row) => row.key == 'preferences'), isTrue);
        expect(rows.any((row) => row.key == 'artwork:0'), isFalse);
        expect(rows.any((row) => row.key == 'artwork:204'), isTrue);
      },
    );
  }
  test('schema 4 upgrades to 5 while retaining content policy', () async {
    final directory = await Directory.systemTemp.createTemp(
      'pixivo-s16-migration-',
    );
    final file = File('${directory.path}/legacy.sqlite');
    try {
      final legacy = _Schema4(NativeDatabase(file));
      await legacy.customStatement(
        'INSERT INTO content_controls VALUES (?, ?)',
        ['synthetic-A', 'synthetic-policy'],
      );
      await legacy.close();
      final database = AppDatabase(NativeDatabase(file));
      try {
        expect(
          (await database
                  .customSelect('SELECT payload FROM content_controls')
                  .get())
              .single
              .data['payload'],
          'synthetic-policy',
        );
        expect(
          (await database
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE name='reading_states'",
                  )
                  .get())
              .length,
          1,
        );
        expect(
          (await database.customSelect('PRAGMA user_version').getSingle())
              .read<int>('user_version'),
          5,
        );
      } finally {
        await database.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}

class _Schema4 extends GeneratedDatabase {
  _Schema4(super.executor);
  @override
  int get schemaVersion => 4;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      for (final sql in [
        'CREATE TABLE content_controls (account_scope TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL)',
        'CREATE TABLE local_preferences (account_scope TEXT PRIMARY KEY, browsing_enabled INTEGER NOT NULL DEFAULT 1, search_enabled INTEGER NOT NULL DEFAULT 1)',
        'CREATE TABLE browsing_visits (account_scope TEXT, artwork_id TEXT, payload TEXT, visited_at INTEGER, PRIMARY KEY(account_scope, artwork_id))',
        'CREATE TABLE search_entries (account_scope TEXT, word TEXT, kind TEXT, searched_at INTEGER, PRIMARY KEY(account_scope, word, kind))',
        'CREATE TABLE metadata_snapshots (account_scope TEXT, snapshot_key TEXT, kind TEXT, payload TEXT, saved_at INTEGER, PRIMARY KEY(account_scope, snapshot_key))',
        'CREATE TABLE download_jobs (account_scope TEXT, job_id TEXT, payload TEXT, updated_at INTEGER, PRIMARY KEY(account_scope, job_id))',
        'CREATE TABLE download_preferences (account_scope TEXT PRIMARY KEY, wifi_only INTEGER NOT NULL DEFAULT 0, max_concurrent INTEGER NOT NULL DEFAULT 2, quality TEXT NOT NULL DEFAULT \'original\')',
      ]) {
        await customStatement(sql);
      }
    },
  );
}

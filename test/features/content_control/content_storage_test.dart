import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/storage/app_database.dart';
import 'package:pixivo/core/storage/drift_local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/artworks/data/artwork_snapshot_codec.dart';
import 'package:pixivo/features/artworks/data/mappers/artwork_mapper.dart';
import 'package:pixivo/features/content_control/data/stored_content_controls_repository.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';

void main() {
  final rule = HiddenContentRule(kind: HiddenContentKind.tag, value: '雪 夜');
  test(
    'policies persist per synthetic account and across reopened sessions',
    () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      var repository = StoredContentControlsRepository(
        service.openSession('synthetic-A'),
      );
      await repository.write(
        LocalContentControls(hideAi: true, hideBookmarked: true, rules: [rule]),
      );
      repository = StoredContentControlsRepository(
        service.openSession('synthetic-B'),
      );
      expect((await repository.read()).rules, isEmpty);
      expect((await repository.read()).hideBookmarked, isFalse);
      repository = StoredContentControlsRepository(
        service.openSession('synthetic-A'),
      );
      expect((await repository.read()).rules, [rule]);
      expect((await repository.read()).hideAi, isTrue);
      expect((await repository.read()).hideBookmarked, isTrue);
    },
  );
  for (final raw in [
    'broken',
    '{"version":2}',
    '{"version":1,"reduceSensitive":false,"confirmSensitive":true,"hideAi":false,"hideBookmarked":null,"rules":[]}',
    '{"version":1,"reduceSensitive":false,"confirmSensitive":true,"hideAi":false,"hideBookmarked":"true","rules":[]}',
    '{"version":1,"reduceSensitive":false,"confirmSensitive":true,"hideAi":false,"rules":[{"kind":"future","value":"x","label":"x"}]}',
  ]) {
    test('invalid policy never overwrites the stored record: $raw', () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final session = service.openSession('synthetic-A');
      await session.writeContentControls(raw);
      await expectLater(
        StoredContentControlsRepository(session).read(),
        throwsA(isA<AppFailure>()),
      );
      expect(await session.readContentControls(), raw);
    });
  }
  test(
    'legacy policies default to showing saved works and preserve other fields',
    () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final session = service.openSession('synthetic-old');
      await session.writeContentControls(
        '{"version":1,"reduceSensitive":true,"confirmSensitive":false,"hideAi":true,"rules":[]}',
      );
      final repository = StoredContentControlsRepository(session);
      final value = await repository.read();
      expect(value.hideBookmarked, isFalse);
      expect(
        (value.reduceSensitive, value.confirmSensitive, value.hideAi),
        (true, false, true),
      );
      await repository.write(value.copyWith(hideBookmarked: true));
      final restored = await repository.read();
      expect(restored.hideBookmarked, isTrue);
      expect(
        (restored.reduceSensitive, restored.confirmSensitive, restored.hideAi),
        (true, false, true),
      );
    },
  );
  test('SQLite survives process-style close and reopen without reading existing app data', () async {
    final dir = await Directory.systemTemp.createTemp('pixivo-s15-synthetic-');
    final file = File('${dir.path}/policies.sqlite');
    try {
      var service = LocalStorageService(
        DriftLocalDataStore(AppDatabase(NativeDatabase(file))),
      );
      await StoredContentControlsRepository(service.openSession('synthetic-A'))
          .write(
            LocalContentControls(
              reduceSensitive: true,
              hideBookmarked: true,
              rules: [rule],
            ),
          );
      await service.close();
      service = LocalStorageService(
        DriftLocalDataStore(AppDatabase(NativeDatabase(file))),
      );
      try {
        final value = await StoredContentControlsRepository(
          service.openSession('synthetic-A'),
        ).read();
        expect(value.reduceSensitive, isTrue);
        expect(value.hideBookmarked, isTrue);
        expect(value.rules, [rule]);
      } finally {
        await service.close();
      }
    } finally {
      await dir.delete(recursive: true);
    }
  });
  test(
    'schema 3 migration adds policies and retains every existing table',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'pixivo-s15-migration-',
      );
      final file = File('${dir.path}/legacy.sqlite');
      try {
        final legacy = _Schema3(NativeDatabase(file));
        for (final table in [
          'local_preferences',
          'browsing_visits',
          'search_entries',
          'metadata_snapshots',
          'download_jobs',
          'download_preferences',
        ]) {
          await legacy.customStatement(
            'INSERT INTO $table (account_scope) VALUES (?)',
            ['synthetic-A'],
          );
        }
        await legacy.close();
        final next = AppDatabase(NativeDatabase(file));
        try {
          for (final table in [
            'local_preferences',
            'browsing_visits',
            'search_entries',
            'metadata_snapshots',
            'download_jobs',
            'download_preferences',
          ]) {
            final row = await next
                .customSelect('SELECT account_scope FROM $table')
                .getSingle();
            expect(row.read<String>('account_scope'), 'synthetic-A');
          }
          final store = DriftLocalDataStore(next);
          await store.writeContentControls('synthetic-A', 'synthetic-policy');
          expect(
            await store.readContentControls('synthetic-A'),
            'synthetic-policy',
          );
          expect(
            (await next.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version'),
            5,
          );
        } finally {
          await next.close();
        }
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
  test('content metadata keeps raw unknown values and survives bookmarks and snapshots', () {
    final mapper = ArtworkMapper();
    final artwork = mapper.mapArtwork({
      'id': 100000001,
      'illust_ai_type': 2,
      'x_restrict': 1,
      'sanity_level': 6,
      'is_muted': true,
    });
    expect(artwork.isAiGenerated, isTrue);
    expect(artwork.isSensitive, isTrue);
    final bookmarked = artwork.withBookmark(true);
    expect(
      (
        bookmarked.aiType,
        bookmarked.ageRestriction,
        bookmarked.sanityLevel,
        bookmarked.isMuted,
      ),
      (2, 1, 6, true),
    );
    final codec = ArtworkSnapshotCodec();
    final restored = codec.decodeArtwork(codec.encodeArtwork(bookmarked));
    expect(
      (restored.aiType, restored.ageRestriction, restored.sanityLevel),
      (2, 1, 6),
    );
    expect(restored.isMuted, isNull);
    final unknown = mapper.mapArtwork({
      'id': 100000002,
      'illust_ai_type': 99,
      'x_restrict': 0,
      'sanity_level': 0,
    });
    expect(unknown.aiType, 99);
    expect(unknown.isAiGenerated, isFalse);
    final old = codec.decodeArtwork(
      '{"version":1,"artwork":{"id":"legacy","title":"synthetic"}}',
    );
    expect(old.aiType, isNull);
    expect(old.ageRestriction, isNull);
  });
}

/// Independent literal version-3 tables; all rows above are newly synthesized.
class _Schema3 extends GeneratedDatabase {
  _Schema3(super.executor);
  @override
  int get schemaVersion => 3;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE local_preferences (account_scope TEXT PRIMARY KEY, browsing_enabled INTEGER NOT NULL DEFAULT 1, search_enabled INTEGER NOT NULL DEFAULT 1)',
      );
      await customStatement(
        "CREATE TABLE browsing_visits (account_scope TEXT NOT NULL, artwork_id TEXT NOT NULL DEFAULT 'synthetic', payload TEXT NOT NULL DEFAULT 'synthetic', visited_at INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(account_scope, artwork_id))",
      );
      await customStatement(
        "CREATE TABLE search_entries (account_scope TEXT NOT NULL, word TEXT NOT NULL DEFAULT 'synthetic', kind TEXT NOT NULL DEFAULT 'artworks', searched_at INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(account_scope, word, kind))",
      );
      await customStatement(
        "CREATE TABLE metadata_snapshots (account_scope TEXT NOT NULL, snapshot_key TEXT NOT NULL DEFAULT 'synthetic', kind TEXT NOT NULL DEFAULT 'feed', payload TEXT NOT NULL DEFAULT 'synthetic', saved_at INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(account_scope, snapshot_key))",
      );
      await customStatement(
        "CREATE TABLE download_jobs (account_scope TEXT NOT NULL, job_id TEXT NOT NULL DEFAULT 'synthetic', payload TEXT NOT NULL DEFAULT 'synthetic', updated_at INTEGER NOT NULL DEFAULT 1, PRIMARY KEY(account_scope, job_id))",
      );
      await customStatement(
        "CREATE TABLE download_preferences (account_scope TEXT PRIMARY KEY, wifi_only INTEGER NOT NULL DEFAULT 0, max_concurrent INTEGER NOT NULL DEFAULT 2, quality TEXT NOT NULL DEFAULT 'original')",
      );
    },
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/storage/app_database.dart' hide DownloadPreferences;
import 'package:pixivo/core/storage/drift_local_data_store.dart';
import 'package:pixivo/features/downloads/data/download_codec.dart';
import 'package:pixivo/features/downloads/data/drift_download_store.dart';
import 'package:pixivo/features/downloads/data/memory_download_store.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

final _time = DateTime.utc(2026, 12, 4);

void main() {
  for (final persistent in [false, true]) {
    group(persistent ? 'Drift downloads' : 'memory downloads', () {
      late DownloadStore store;
      AppDatabase? database;

      setUp(() {
        if (persistent) {
          database = AppDatabase(NativeDatabase.memory());
          store = DriftDownloadStore(database!);
        } else {
          store = MemoryDownloadStore();
        }
      });
      tearDown(() async => database?.close());

      test(
        'preferences default and persist independently by account',
        () async {
          final defaults = await store.readPreferences('alice');
          expect(defaults.wifiOnly, isFalse);
          expect(defaults.maxConcurrent, 2);
          expect(defaults.quality, DownloadQuality.original);
          await store.writePreferences(
            'alice',
            const DownloadPreferences(
              wifiOnly: true,
              maxConcurrent: 4,
              quality: DownloadQuality.large,
            ),
          );
          final saved = await store.readPreferences('alice');
          expect(saved.wifiOnly, isTrue);
          expect(saved.maxConcurrent, 4);
          expect(saved.quality, DownloadQuality.large);
          expect((await store.readPreferences('bob')).wifiOnly, isFalse);
        },
      );

      test('upserts a whole job and keeps the latest state first', () async {
        await store.saveJob('alice', _job('one'));
        await store.saveJob('alice', _job('two', offset: 1));
        await store.saveJob(
          'alice',
          _job('one', offset: 2, status: DownloadPageStatus.completed),
        );
        final jobs = await store.readJobs('alice');
        expect(jobs.map((job) => job.id), ['one', 'two']);
        expect(jobs.first.isCompleted, isTrue);
        expect(jobs.first.pages.single.byteCount, 42);
        expect(
          jobs.first.pages.single.relativePath,
          'pixivo_downloads/alice/one/0.jpg',
        );
        expect(jobs.first.createdAt.isUtc, isTrue);
        expect(jobs.first.updatedAt, _time.add(const Duration(seconds: 2)));
      });

      test('late older writes cannot replace a completed job', () async {
        await store.saveJob(
          'alice',
          _job('one', offset: 3, status: DownloadPageStatus.completed),
        );
        await store.saveJob('alice', _job('one', offset: 1));
        final saved = (await store.readJobs('alice')).single;
        expect(saved.isCompleted, isTrue);
        expect(saved.updatedAt, _time.add(const Duration(seconds: 3)));
      });

      test('deletion targets only the requested account and job', () async {
        await store.saveJob('alice', _job('one'));
        await store.saveJob('alice', _job('two'));
        await store.saveJob('bob', _job('one', scope: 'bob'));
        await store.deleteJob('alice', 'one');
        expect((await store.readJobs('alice')).single.id, 'two');
        expect((await store.readJobs('bob')).single.id, 'one');
        await store.deleteJob('alice', 'unknown');
        expect(await store.readJobs('alice'), hasLength(1));
      });

      test(
        'unsafe paths and cross-account file references are rejected',
        () async {
          for (final path in [
            '../outside.jpg',
            'C:/external.jpg',
            'pixivo_downloads/alice/one/../outside.jpg',
            r'pixivo_downloads\alice\one\0.jpg',
            'pixivo_downloads/bob/one/0.jpg',
            'pixivo_downloads/alice/other/0.jpg',
          ]) {
            await expectLater(
              store.saveJob('alice', _job('one', path: path)),
              throwsA(_failure(DownloadFailureKind.invalidFile)),
            );
          }
          expect(await store.readJobs('alice'), isEmpty);
        },
      );

      test('same-time state updates replace prior contents', () async {
        await store.saveJob('alice', _job('one'));
        await store.saveJob(
          'alice',
          _job('one', status: DownloadPageStatus.paused),
        );
        expect((await store.readJobs('alice')).single.isPaused, isTrue);
      });
    });
  }

  group('download record codec', () {
    final codec = DownloadCodec();

    test('round trip retains page attempts and original conversion source', () {
      final job = _job('work').copyWith(
        pages: [
          DownloadPage(
            index: 2,
            source: Uri.parse('https://i.pximg.net/synthetic.png'),
            status: DownloadPageStatus.failed,
            attempt: 4,
            transferId: 'scope-work-p2-a4',
            originalRelativePath: 'pixivo_downloads/alice/work/2.source.png',
            receivedBytes: 200,
            totalBytes: 200,
            speedBytesPerSecond: 52,
            remainingSeconds: 2,
            failure: const DownloadFailure(DownloadFailureKind.conversion),
          ),
          DownloadPage(
            index: 0,
            source: Uri.parse('asset:///assets/demo/night.webp'),
          ),
        ],
      );
      final decoded = codec.decode(codec.encode(job));
      expect(decoded.pages.map((page) => page.index), [0, 2]);
      final page = decoded.pages.last;
      expect(page.attempt, 4);
      expect(page.transferId, 'scope-work-p2-a4');
      expect(
        page.originalRelativePath,
        'pixivo_downloads/alice/work/2.source.png',
      );
      expect(page.failure?.kind, DownloadFailureKind.conversion);
      expect(page.speedBytesPerSecond, isNull);
      expect(page.remainingSeconds, isNull);
    });

    test(
      'unknown versions and enum values fail without interpreting as success',
      () {
        for (final field in ['version', 'quality', 'format']) {
          final json = _jobJson();
          json[field] = field == 'version' ? 2 : 'future';
          expect(
            () => codec.decode(jsonEncode(json)),
            throwsA(_failure(DownloadFailureKind.invalidFile)),
          );
        }
        final json = _jobJson();
        (json['pages'] as List).single['status'] = 'future';
        expect(
          () => codec.decode(jsonEncode(json)),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
      },
    );

    test('optional counters in earliest schema default to zero', () {
      final json = _jobJson();
      final page = (json['pages'] as List).single as Map<String, dynamic>;
      for (final key in [
        'attempt',
        'receivedBytes',
        'totalBytes',
        'byteCount',
      ]) {
        page.remove(key);
      }
      final restored = codec.decode(jsonEncode(json)).pages.single;
      expect(restored.attempt, 0);
      expect(restored.receivedBytes, 0);
      expect(restored.totalBytes, isNull);
      expect(restored.byteCount, 0);
    });

    test(
      'negative counters, duplicate pages, and incomplete completed files fail',
      () {
        for (final field in [
          'index',
          'attempt',
          'receivedBytes',
          'totalBytes',
          'byteCount',
        ]) {
          final json = _jobJson();
          (json['pages'] as List).single[field] = -1;
          expect(
            () => codec.decode(jsonEncode(json)),
            throwsA(_failure(DownloadFailureKind.invalidFile)),
          );
        }
        final duplicate = _jobJson();
        final pages = duplicate['pages'] as List;
        pages.add(Map<String, dynamic>.from(pages.first));
        expect(
          () => codec.decode(jsonEncode(duplicate)),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
        final incomplete = _jobJson();
        (incomplete['pages'] as List).single['status'] = 'completed';
        expect(
          () => codec.decode(jsonEncode(incomplete)),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
      },
    );

    test('unsafe sources and timestamps are rejected', () {
      for (final uri in [
        'file:///private/image.jpg',
        'https://unapproved.invalid/image.jpg',
        'https://user:pass@i.pximg.net/image.jpg',
        'http://i.pximg.net/image.jpg',
        'asset:///private/image.jpg',
      ]) {
        final json = _jobJson();
        (json['pages'] as List).single['source'] = uri;
        expect(
          () => codec.decode(jsonEncode(json)),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
      }
      final json = _jobJson()..['updatedAt'] = '2026-12-03T00:00:00Z';
      expect(
        () => codec.decode(jsonEncode(json)),
        throwsA(_failure(DownloadFailureKind.invalidFile)),
      );
    });
  });

  group('SQLite download durability', () {
    late Directory directory;
    late File file;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'pixivo-s14-synthetic-',
      );
      file = File('${directory.path}${Platform.pathSeparator}downloads.sqlite');
    });
    tearDown(() => directory.delete(recursive: true));

    test('jobs and settings survive database close and reopen', () async {
      var database = AppDatabase(NativeDatabase(file));
      var store = DriftDownloadStore(database);
      await store.saveJob(
        'alice',
        _job('one', status: DownloadPageStatus.completed),
      );
      await store.writePreferences(
        'alice',
        const DownloadPreferences(wifiOnly: true),
      );
      await database.close();
      database = AppDatabase(NativeDatabase(file));
      store = DriftDownloadStore(database);
      try {
        expect((await store.readJobs('alice')).single.isCompleted, isTrue);
        expect((await store.readPreferences('alice')).wifiOnly, isTrue);
        expect(await store.readJobs('bob'), isEmpty);
      } finally {
        await database.close();
      }
    });

    test(
      'v2 migration preserves all history and snapshots while adding downloads',
      () async {
        final old = _LegacyV2Database(NativeDatabase(file));
        await old.customStatement(
          'INSERT INTO local_preferences VALUES (?, ?, ?)',
          ['alice', 0, 1],
        );
        await old.customStatement(
          'INSERT INTO browsing_visits VALUES (?, ?, ?, ?)',
          [
            'alice',
            'synthetic-work',
            'synthetic-artwork',
            _time.microsecondsSinceEpoch,
          ],
        );
        await old.customStatement(
          'INSERT INTO search_entries VALUES (?, ?, ?, ?)',
          ['alice', 'synthetic word', 'artworks', _time.microsecondsSinceEpoch],
        );
        await old.customStatement(
          'INSERT INTO metadata_snapshots VALUES (?, ?, ?, ?, ?)',
          [
            'alice',
            'feed-one',
            'feed',
            'synthetic-snapshot',
            _time.microsecondsSinceEpoch,
          ],
        );
        await old.close();
        final database = AppDatabase(NativeDatabase(file));
        final store = DriftDownloadStore(database);
        final history = DriftLocalDataStore(database);
        try {
          expect(
            (await history.readPreferences('alice')).browsingEnabled,
            isFalse,
          );
          expect(
            (await history.readBrowsingHistory('alice')).single.artworkId,
            'synthetic-work',
          );
          expect(
            (await history.readSearchHistory('alice')).single.word,
            'synthetic word',
          );
          expect(
            (await history.readSnapshot('alice', 'feed-one'))?.payload,
            'synthetic-snapshot',
          );
          await store.saveJob('alice', _job('one'));
          expect((await store.readJobs('alice')).single.id, 'one');
          final version = await database
              .customSelect('PRAGMA user_version')
              .getSingle();
          expect(version.read<int>('user_version'), 5);
        } finally {
          await database.close();
        }
      },
    );

    test('write failure preserves earlier job and settings', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final store = DriftDownloadStore(database);
      try {
        await store.saveJob('alice', _job('one'));
        await database.customStatement('PRAGMA query_only = ON');
        await expectLater(
          store.saveJob('alice', _job('two')),
          throwsA(_failure(DownloadFailureKind.storage)),
        );
        await expectLater(
          store.writePreferences(
            'alice',
            const DownloadPreferences(wifiOnly: true),
          ),
          throwsA(_failure(DownloadFailureKind.storage)),
        );
        expect((await store.readJobs('alice')).single.id, 'one');
        expect((await store.readPreferences('alice')).wifiOnly, isFalse);
        await database.customStatement('PRAGMA query_only = OFF');
        await store.saveJob('alice', _job('two'));
        expect(await store.readJobs('alice'), hasLength(2));
      } finally {
        await database.close();
      }
    });

    test(
      'unsupported payload remains intact after read and overwrite attempts',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        final store = DriftDownloadStore(database);
        final payload = jsonEncode(_jobJson()..['version'] = 2);
        try {
          await database
              .into(database.downloadJobs)
              .insert(
                DownloadJobsCompanion.insert(
                  accountScope: 'alice',
                  jobId: 'one',
                  payload: payload,
                  updatedAt: _time.microsecondsSinceEpoch,
                ),
              );
          await expectLater(
            store.readJobs('alice'),
            throwsA(_failure(DownloadFailureKind.invalidFile)),
          );
          await expectLater(
            store.saveJob('alice', _job('one', offset: 1)),
            throwsA(_failure(DownloadFailureKind.invalidFile)),
          );
          final retained = await database
              .select(database.downloadJobs)
              .getSingle();
          expect(retained.payload, payload);
        } finally {
          await database.close();
        }
      },
    );

    test('mismatched row identity and invalid stored preferences fail safely', () async {
      final database = AppDatabase(NativeDatabase.memory());
      final store = DriftDownloadStore(database);
      try {
        await store.saveJob('alice', _job('one'));
        await database.customStatement(
          "UPDATE download_jobs SET job_id = 'different'",
        );
        await expectLater(
          store.readJobs('alice'),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
        await database.customStatement(
          "INSERT INTO download_preferences VALUES ('alice', 1, 8, 'original')",
        );
        await expectLater(
          store.readPreferences('alice'),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
      } finally {
        await database.close();
      }
    });
  });
}

Matcher _failure(DownloadFailureKind kind) =>
    isA<DownloadFailure>().having((failure) => failure.kind, 'kind', kind);

Map<String, dynamic> _jobJson() =>
    jsonDecode(DownloadCodec().encode(_job('one'))) as Map<String, dynamic>;

DownloadJob _job(
  String id, {
  String scope = 'alice',
  int offset = 0,
  DownloadPageStatus status = DownloadPageStatus.queued,
  String? path,
}) => DownloadJob(
  id: id,
  artworkId: 'synthetic-123',
  title: '合成作品',
  artistName: '合成作者',
  quality: DownloadQuality.original,
  format: DownloadFormat.original,
  createdAt: _time,
  updatedAt: _time.add(Duration(seconds: offset)),
  pages: [
    DownloadPage(
      index: 0,
      source: Uri.parse('asset:///assets/demo/night.webp'),
      status: status,
      relativePath:
          path ??
          (status == DownloadPageStatus.completed
              ? 'pixivo_downloads/$scope/$id/0.jpg'
              : null),
      byteCount: status == DownloadPageStatus.completed ? 42 : 0,
    ),
  ],
);

class _LegacyV2Database extends GeneratedDatabase {
  _LegacyV2Database(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE local_preferences (account_scope TEXT NOT NULL PRIMARY KEY, browsing_enabled INTEGER NOT NULL DEFAULT 1, search_enabled INTEGER NOT NULL DEFAULT 1)',
      );
      await customStatement(
        'CREATE TABLE browsing_visits (account_scope TEXT NOT NULL, artwork_id TEXT NOT NULL, payload TEXT NOT NULL, visited_at INTEGER NOT NULL, PRIMARY KEY(account_scope, artwork_id))',
      );
      await customStatement(
        'CREATE TABLE search_entries (account_scope TEXT NOT NULL, word TEXT NOT NULL, kind TEXT NOT NULL, searched_at INTEGER NOT NULL, PRIMARY KEY(account_scope, word, kind))',
      );
      await customStatement(
        'CREATE TABLE metadata_snapshots (account_scope TEXT NOT NULL, snapshot_key TEXT NOT NULL, kind TEXT NOT NULL, payload TEXT NOT NULL, saved_at INTEGER NOT NULL, PRIMARY KEY(account_scope, snapshot_key))',
      );
    },
  );
}

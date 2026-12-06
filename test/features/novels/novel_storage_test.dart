import 'dart:io';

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
import 'package:pixivo/features/novels/data/stored_novel_reading_repository.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';

NovelProgress progress(int offset, {String id = '810001'}) => NovelProgress(
  novel: Novel(id: id, title: '合成小说', seriesId: '810200'),
  offset: offset,
  fingerprint: NovelTextParser().parse(id, '合成正文').fingerprint,
  updatedAt: DateTime.utc(2026, 12, 4, 0, 0, offset),
);
void main() {
  for (final sqlite in [false, true]) {
    test(
      'reading namespaces keep old manga progress and preferences sqlite=$sqlite',
      () async {
        final store = sqlite
            ? DriftLocalDataStore(AppDatabase(NativeDatabase.memory()))
            : MemoryLocalDataStore();
        final service = LocalStorageService(store);
        addTearDown(service.close);
        final session = service.openSession('synthetic-A');
        final manga = StoredMangaReadingRepository(session);
        final novel = StoredNovelReadingRepository(session);
        await manga.saveProgress(
          MangaReadingProgress(
            artwork: demoMangaDetails.first.artwork,
            pageIndex: 2,
            pageCount: 4,
            updatedAt: DateTime.utc(2026),
          ),
        );
        await manga.savePreferences(
          const MangaReadingPreferences(
            mode: MangaReadingMode.continuous,
            doublePage: true,
          ),
        );
        await novel.savePreferences(
          const NovelReadingPreferences(fontSize: 24, theme: NovelTheme.night),
        );
        for (var i = 0; i < 205; i++) {
          await novel.saveProgress(progress(i, id: '${810000 + i}'));
        }
        final read = await novel.read();
        expect(read.entries, hasLength(200));
        expect(read.preferences.fontSize, 24);
        expect(read.preferences.theme, NovelTheme.night);
        expect((await manga.read()).entries.single.pageIndex, 2);
        expect(
          (await manga.read()).preferences.mode,
          MangaReadingMode.continuous,
        );
        expect((await session.readReadingStates()).length, 203);
        await novel.removeProgress('810204');
        expect((await manga.read()).entries, hasLength(1));
        expect(
          (await StoredNovelReadingRepository(
            service.openSession('synthetic-B'),
          ).read()).entries,
          isEmpty,
        );
      },
    );
  }
  test('same numeric ID cannot overwrite manga entry and stale timestamp stays old', () async {
    final store = MemoryLocalDataStore();
    final service = LocalStorageService(store);
    addTearDown(service.close);
    final session = service.openSession('synthetic');
    final repo = StoredNovelReadingRepository(session);
    await repo.saveProgress(progress(30));
    await repo.saveProgress(progress(10));
    expect((await repo.read()).entries.single.offset, 30);
    await session.writeReadingState(
      StoredReadingState(
        key: 'artwork:810001',
        payload: 'synthetic unrelated',
        updatedAt: DateTime.utc(2026),
      ),
    );
    expect((await repo.read()).entries.single.offset, 30);
    await repo.removeProgress('810001');
    expect((await session.readReadingStates()).single.key, 'artwork:810001');
  });
  for (final payload in [
    'broken',
    '{"version":2}',
    '{"version":1,"fontSize":999,"theme":"night"}',
  ]) {
    test('invalid or unknown version retains record $payload', () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final session = service.openSession('synthetic');
      await session.writeReadingState(
        StoredReadingState(
          key: 'novel-preferences',
          payload: payload,
          updatedAt: DateTime.utc(2026),
        ),
      );
      await expectLater(
        StoredNovelReadingRepository(session).read(),
        throwsA(isA<AppFailure>()),
      );
      expect((await session.readReadingStates()).single.payload, payload);
    });
  }
  test(
    'temporary SQLite reopens source anchors without changing schema 5',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'pixivo-s18-synthetic-',
      );
      final file = File('${dir.path}/novel.sqlite');
      try {
        var service = LocalStorageService(
          DriftLocalDataStore(AppDatabase(NativeDatabase(file))),
        );
        await StoredNovelReadingRepository(service.openSession('synthetic'))
            .saveProgress(progress(37));
        await service.close();
        final db = AppDatabase(NativeDatabase(file));
        expect(db.schemaVersion, 5);
        service = LocalStorageService(DriftLocalDataStore(db));
        try {
          expect(
            (await StoredNovelReadingRepository(
              service.openSession('synthetic'),
            ).read()).entries.single.offset,
            37,
          );
        } finally {
          await service.close();
        }
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
}

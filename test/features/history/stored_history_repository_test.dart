import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/artworks/data/artwork_snapshot_codec.dart';
import 'package:pixivo/features/history/data/stored_history_repository.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';

import '../../support/artwork_scenarios.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4);
  final artwork = artworkScenarios().first.artwork;
  late LocalStorageService service;
  late LocalStorageSession session;
  late StoredHistoryRepository repository;

  setUp(() {
    service = LocalStorageService(MemoryLocalDataStore());
    session = service.openSession('synthetic-history');
    repository = StoredHistoryRepository(storage: session);
  });

  tearDown(() => service.close());

  test(
    'all four search resources round trip independently for the same word',
    () async {
      for (final kind in SearchHistoryKind.values) {
        await repository.recordSearch(
          SearchHistoryEntry(word: '同一个合成词', kind: kind, searchedAt: now),
        );
      }
      final reopened = StoredHistoryRepository(storage: session);
      expect(
        (await reopened.readSearchHistory()).map((e) => e.kind).toSet(),
        SearchHistoryKind.values.toSet(),
      );
      final manga = (await reopened.readSearchHistory()).singleWhere(
        (e) => e.kind == SearchHistoryKind.manga,
      );
      await reopened.removeSearch(manga);
      expect((await reopened.readSearchHistory()).map((e) => e.kind).toSet(), {
        SearchHistoryKind.artworks,
        SearchHistoryKind.artists,
        SearchHistoryKind.novels,
      });
      expect((await session.readSearchHistory()).map((e) => e.kind).toSet(), {
        'artworks',
        'artists',
        'novels',
      });
    },
  );

  test('history round trip preserves summary and UTC while clearing relationship flags', () async {
    await repository.recordArtwork(
      HistoryEntry(artwork: artwork.withBookmark(true), visitedAt: now),
    );
    final restored = (await repository.readBrowsingHistory()).single;
    expect(restored.artwork.id, artwork.id);
    expect(restored.artwork.title, artwork.title);
    expect(restored.artwork.images.large, artwork.images.large);
    expect(restored.artwork.isBookmarked, isNull);
    expect(restored.artwork.artist.isFollowed, isNull);
    expect(restored.visitedAt, now);
    expect(restored.visitedAt.isUtc, isTrue);
  });

  test(
    'damaged summaries and mismatched identities do not hide valid entries',
    () async {
      await repository.recordArtwork(
        HistoryEntry(artwork: artwork, visitedAt: now),
      );
      await session.recordArtwork(
        StoredArtworkVisit(
          artworkId: 'synthetic-corrupt',
          payload: '{broken',
          visitedAt: now.add(const Duration(seconds: 1)),
        ),
      );
      await session.recordArtwork(
        StoredArtworkVisit(
          artworkId: 'synthetic-mismatch',
          payload: ArtworkSnapshotCodec().encodeArtwork(artwork),
          visitedAt: now.add(const Duration(seconds: 2)),
        ),
      );
      expect(
        (await repository.readBrowsingHistory()).single.artwork.id,
        artwork.id,
      );
      expect(await session.readBrowsingHistory(), hasLength(3));
    },
  );

  test('unknown search kind is skipped and normal kind restores', () async {
    await session.recordSearch(
      StoredSearchEntry(
        word: '旧版本未知类型',
        kind: 'future-content',
        searchedAt: now,
      ),
    );
    await repository.recordSearch(
      SearchHistoryEntry(
        word: '  合成   作者  ',
        kind: SearchHistoryKind.artists,
        searchedAt: now.add(const Duration(seconds: 1)),
      ),
    );
    final entry = (await repository.readSearchHistory()).single;
    expect(entry.word, '合成 作者');
    expect(entry.kind, SearchHistoryKind.artists);
    await repository.removeSearch(entry);
    expect(await repository.readSearchHistory(), isEmpty);
  });

  test('disabled recording restores after repository reconstruction', () async {
    await repository.writePreferences(
      const HistoryPreferences(browsingEnabled: false, searchEnabled: false),
    );
    final reopened = StoredHistoryRepository(storage: session);
    await reopened.recordArtwork(
      HistoryEntry(artwork: artwork, visitedAt: now),
    );
    await reopened.recordSearch(
      SearchHistoryEntry(
        word: '忽略',
        kind: SearchHistoryKind.artworks,
        searchedAt: now,
      ),
    );
    expect((await reopened.readPreferences()).browsingEnabled, isFalse);
    expect((await reopened.readPreferences()).searchEnabled, isFalse);
    expect(await reopened.readBrowsingHistory(), isEmpty);
    expect(await reopened.readSearchHistory(), isEmpty);
  });

  test(
    'scope switch hides prior history and returning restores only that account',
    () async {
      await repository.recordArtwork(
        HistoryEntry(artwork: artwork, visitedAt: now),
      );
      final another = StoredHistoryRepository(
        storage: service.openSession('synthetic-other'),
      );
      expect(await another.readBrowsingHistory(), isEmpty);
      await expectLater(
        repository.readBrowsingHistory(),
        throwsA(isA<RequestCancelled>()),
      );
      final returned = StoredHistoryRepository(
        storage: service.openSession('synthetic-history'),
      );
      expect(
        (await returned.readBrowsingHistory()).single.artwork.id,
        artwork.id,
      );
    },
  );

  test('clear operations preserve preferences and unrelated records', () async {
    await repository.recordArtwork(
      HistoryEntry(artwork: artwork, visitedAt: now),
    );
    await repository.recordSearch(
      SearchHistoryEntry(
        word: '保留',
        kind: SearchHistoryKind.artworks,
        searchedAt: now,
      ),
    );
    await repository.writePreferences(
      const HistoryPreferences(browsingEnabled: false),
    );
    await session.writeSnapshot(
      StoredSnapshot(
        key: 'synthetic-snapshot',
        kind: 'detail',
        payload: '{}',
        savedAt: now,
      ),
      expectedRevision: session.snapshotRevision,
    );
    await repository.clearSnapshots();
    expect(await session.readSnapshot('synthetic-snapshot'), isNull);
    expect(await repository.readBrowsingHistory(), hasLength(1));
    await repository.clearBrowsing();
    expect(await repository.readBrowsingHistory(), isEmpty);
    expect(await repository.readSearchHistory(), hasLength(1));
    await repository.clearSearches();
    expect(await repository.readSearchHistory(), isEmpty);
    expect((await repository.readPreferences()).browsingEnabled, isFalse);
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/snapshot_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  const query = FeedQuery.recommended();
  final savedAt = DateTime.utc(2026, 12, 4);
  late DateTime now;
  late _Store store;
  late LocalStorageService service;
  late LocalStorageSession session;
  late _Source source;
  late SnapshotArtworkRepository repository;

  setUp(() {
    now = savedAt;
    store = _Store();
    service = LocalStorageService(store);
    session = service.openSession('synthetic-account-a');
    source = _Source();
    repository = SnapshotArtworkRepository(
      source: source,
      storage: session,
      clock: () => now,
    );
    addTearDown(service.close);
  });

  Future<void> saveFeed() async {
    source.feed = (_, _) async => PageResult(
      items: [_artwork('synthetic-first')],
      nextCursor: const _Cursor(),
    );
    await repository.fetchFeed(query);
    await session.readSnapshot('synthetic-test-barrier');
  }

  Future<void> saveDetail() async {
    source.detail = (_) async =>
        ArtworkDetail(artwork: _artwork('synthetic-first'), caption: '合成说明');
    await repository.getDetail('synthetic-first');
    await session.readSnapshot('synthetic-test-barrier');
  }

  test(
    'stores a successful first page and restores without a cursor',
    () async {
      await saveFeed();
      final stored = store.snapshots.values.single;
      expect(stored.kind, 'feed');
      expect(stored.savedAt, savedAt);
      expect(stored.key, matches(RegExp(r'^feed:[a-f0-9]{64}$')));
      expect(stored.payload, isNot(contains('cursor')));
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      final offline = await repository.fetchFeed(query);
      expect(offline.items.single.id, 'synthetic-first');
      expect(offline.items.single.isBookmarked, isNull);
      expect(offline.items.single.artist.isFollowed, isNull);
      expect(offline.nextCursor, isNull);
      expect(offline.snapshotSavedAt, savedAt);
    },
  );

  test('restores detail metadata with its original save time', () async {
    await saveDetail();
    now = savedAt.add(const Duration(days: 1));
    source.detail = (_) async => throw const AppFailure(AppFailureKind.timeout);
    final detail = await repository.getDetail('synthetic-first');
    expect(detail.caption, '合成说明');
    expect(detail.snapshotSavedAt, savedAt);
    expect(detail.artwork.isBookmarked, isNull);
    expect(store.snapshots.values.single.savedAt, savedAt);
  });

  test('empty successful pages replace the previous snapshot', () async {
    await saveFeed();
    source.feed = (_, _) async => PageResult(items: []);
    await repository.fetchFeed(query);
    source.feed = (_, _) async =>
        throw const AppFailure(AppFailureKind.network);
    expect((await repository.fetchFeed(query)).items, isEmpty);
  });

  test('only supported connectivity failures may restore a snapshot', () async {
    for (final kind in AppFailureKind.values) {
      await saveFeed();
      source.feed = (_, _) async => throw AppFailure(kind);
      if ({
        AppFailureKind.network,
        AppFailureKind.timeout,
        AppFailureKind.serviceUnavailable,
      }.contains(kind)) {
        expect((await repository.fetchFeed(query)).snapshotSavedAt, savedAt);
      } else {
        await expectLater(
          repository.fetchFeed(query),
          throwsA(
            isA<AppFailure>().having((error) => error.kind, 'kind', kind),
          ),
        );
      }
    }
  });

  test(
    'additional pages never read or overwrite the first-page snapshot',
    () async {
      await saveFeed();
      source.feed = (_, cursor) async {
        expect(cursor, isA<_Cursor>());
        return PageResult(items: [_artwork('synthetic-next')]);
      };
      await repository.fetchFeed(query, cursor: const _Cursor());
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      await expectLater(
        repository.fetchFeed(query, cursor: const _Cursor()),
        throwsA(isA<AppFailure>()),
      );
      expect(
        (await repository.fetchFeed(query)).items.single.id,
        'synthetic-first',
      );
    },
  );

  test(
    'queries include all filters and hide their text in storage keys',
    () async {
      final queries = <FeedQuery>[
        FeedQuery.search(word: '合成关键词'),
        FeedQuery.search(word: '合成关键词', showAi: false),
        FeedQuery.search(word: '合成关键词', target: SearchTarget.exactMatchForTags),
        FeedQuery.search(word: '合成关键词', sort: SearchSort.dateAscending),
        FeedQuery.search(word: '合成关键词', startDate: '2026-12-01'),
        FeedQuery.bookmarks(userId: 'synthetic-user', tag: '合成标签'),
        FeedQuery.bookmarks(
          userId: 'synthetic-user',
          visibility: BookmarkVisibility.private,
        ),
        FeedQuery.ranking(mode: RankingMode.week),
        FeedQuery.ranking(mode: RankingMode.week, date: '2026-12-01'),
      ];
      for (final query in queries) {
        await repository.fetchFeed(query);
      }
      await session.readSnapshot('synthetic-test-barrier');
      expect(store.snapshots.length, queries.length);
      expect(store.snapshots.keys.join(), isNot(contains('合成')));
      expect(store.snapshots.keys.join(), isNot(contains('synthetic-user')));
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      await expectLater(
        repository.fetchFeed(FeedQuery.search(word: '其他查询')),
        throwsA(isA<AppFailure>()),
      );
    },
  );

  test('expired and future-dated records are discarded', () async {
    await saveFeed();
    now = savedAt.add(SnapshotArtworkRepository.snapshotLifetime);
    source.feed = (_, _) async =>
        throw const AppFailure(AppFailureKind.network);
    await expectLater(repository.fetchFeed(query), throwsA(isA<AppFailure>()));
    expect(store.snapshots, isEmpty);
    now = savedAt;
    await saveFeed();
    now = savedAt.subtract(const Duration(minutes: 1));
    source.feed = (_, _) async =>
        throw const AppFailure(AppFailureKind.network);
    await expectLater(repository.fetchFeed(query), throwsA(isA<AppFailure>()));
    expect(store.snapshots, isEmpty);
  });

  test(
    'corrupted or wrong-kind snapshots preserve the network failure',
    () async {
      for (final malformed in ['broken', '{"version":100}']) {
        await saveFeed();
        final original = store.snapshots.values.single;
        store.snapshots[original.key] = StoredSnapshot(
          key: original.key,
          kind: original.kind,
          payload: malformed,
          savedAt: savedAt,
        );
        source.feed = (_, _) async =>
            throw const AppFailure(AppFailureKind.timeout);
        await expectLater(
          repository.fetchFeed(query),
          throwsA(
            isA<AppFailure>().having(
              (error) => error.kind,
              'kind',
              AppFailureKind.timeout,
            ),
          ),
        );
        expect(store.snapshots, isEmpty);
      }
      await saveFeed();
      final original = store.snapshots.values.single;
      store.snapshots[original.key] = StoredSnapshot(
        key: original.key,
        kind: 'detail',
        payload: original.payload,
        savedAt: savedAt,
      );
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      await expectLater(
        repository.fetchFeed(query),
        throwsA(isA<AppFailure>()),
      );
      expect(store.snapshots, isEmpty);
    },
  );

  test(
    'OAuth rejection neither exposes nor deletes artwork snapshots',
    () async {
      await saveFeed();
      await saveDetail();
      for (final failure in const [
        AppFailure(
          AppFailureKind.permissionDenied,
          authReason: AuthFailureReason.client,
        ),
        AppFailure(
          AppFailureKind.permissionDenied,
          authReason: AuthFailureReason.http,
          httpStatus: 403,
        ),
        AppFailure(
          AppFailureKind.notFound,
          authReason: AuthFailureReason.http,
          httpStatus: 404,
        ),
      ]) {
        source.feed = (_, _) async => throw failure;
        source.detail = (_) async => throw failure;
        await expectLater(repository.fetchFeed(query), throwsA(same(failure)));
        await expectLater(
          repository.getDetail('synthetic-first'),
          throwsA(same(failure)),
        );
        expect(store.snapshots, hasLength(2));
      }
    },
  );

  test('unavailable detail invalidates its stored record', () async {
    for (final kind in [
      AppFailureKind.notFound,
      AppFailureKind.permissionDenied,
    ]) {
      await saveDetail();
      source.detail = (_) async => throw AppFailure(kind);
      await expectLater(
        repository.getDetail('synthetic-first'),
        throwsA(isA<AppFailure>()),
      );
      expect(store.snapshots, isEmpty);
      source.detail = (_) async =>
          throw const AppFailure(AppFailureKind.network);
      await expectLater(
        repository.getDetail('synthetic-first'),
        throwsA(isA<AppFailure>()),
      );
    }
  });

  test(
    'storage failures preserve successful online content and original errors',
    () async {
      store.failWrites = true;
      final live = await repository.fetchFeed(query);
      await session.readSnapshot('synthetic-test-barrier');
      expect(live.items.single.id, 'synthetic-first');
      expect(live.snapshotSavedAt, isNull);
      expect(service.issue?.kind, LocalStorageIssueKind.operation);
      expect(service.issue?.failure.kind, AppFailureKind.storage);
      store.failReads = true;
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      await expectLater(
        repository.fetchFeed(query),
        throwsA(
          isA<AppFailure>().having(
            (error) => error.kind,
            'kind',
            AppFailureKind.network,
          ),
        ),
      );
    },
  );

  test(
    'cancelled and inactive requests cannot persist a late result',
    () async {
      final delayed = Completer<PageResult<Artwork>>();
      source.feed = (_, _) => delayed.future;
      final cancellation = CancellationSignal();
      final pending = repository.fetchFeed(query, cancellation: cancellation);
      cancellation.cancel();
      delayed.complete(PageResult(items: [_artwork('late')]));
      await expectLater(pending, throwsA(isA<RequestCancelled>()));
      expect(store.snapshots, isEmpty);
      final afterLogout = Completer<ArtworkDetail>();
      source.detail = (_) => afterLogout.future;
      final detail = repository.getDetail('late');
      service.openSession('synthetic-account-b');
      afterLogout.complete(ArtworkDetail(artwork: _artwork('late')));
      await expectLater(detail, throwsA(isA<RequestCancelled>()));
      expect(store.snapshots, isEmpty);
    },
  );

  test(
    'successful network content returns before a slow snapshot write',
    () async {
      store.writeGate = Completer<void>();
      final live = await repository
          .fetchFeed(query)
          .timeout(const Duration(seconds: 1));
      await store.writeStarted.future;
      expect(live.items.single.id, 'synthetic-first');
      expect(store.snapshots, isEmpty);
      store.writeGate!.complete();
      await session.readSnapshot('synthetic-test-barrier');
      expect(store.snapshots, hasLength(1));
    },
  );

  test(
    'a cancelled request cannot write while waiting in the storage queue',
    () async {
      store.readGate = Completer<void>();
      final blocked = session.readSnapshot('synthetic-block');
      await store.readStarted.future;
      final cancellation = CancellationSignal();
      await repository
          .fetchFeed(query, cancellation: cancellation)
          .timeout(const Duration(seconds: 1));
      cancellation.cancel();
      store.readGate!.complete();
      await blocked;
      await session.readSnapshot('synthetic-test-barrier');
      expect(store.snapshots, isEmpty);
    },
  );

  test(
    'queued persistence rejects an older generation before it writes',
    () async {
      store.readGate = Completer<void>();
      final blocked = session.readSnapshot('synthetic-block');
      await store.readStarted.future;
      source.feed = (_, _) async => PageResult(items: [_artwork('older')]);
      await repository.fetchFeed(query);
      source.feed = (_, _) async => PageResult(items: [_artwork('newer')]);
      await repository.fetchFeed(query);
      store.readGate!.complete();
      await blocked;
      await session.readSnapshot('synthetic-test-barrier');
      expect(store.writeCalls, 1);
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      expect((await repository.fetchFeed(query)).items.single.id, 'newer');
    },
  );

  test(
    'clearing snapshots rejects a write that started before clear',
    () async {
      final delayed = Completer<PageResult<Artwork>>();
      source.feed = (_, _) => delayed.future;
      final pending = repository.fetchFeed(query);
      await session.clearSnapshots();
      delayed.complete(PageResult(items: [_artwork('late')]));
      expect((await pending).items.single.id, 'late');
      expect(store.snapshots, isEmpty);
    },
  );

  test(
    'out-of-order requests retain the most recently requested first page',
    () async {
      final first = Completer<PageResult<Artwork>>();
      final second = Completer<PageResult<Artwork>>();
      var calls = 0;
      source.feed = (_, _) => ++calls == 1 ? first.future : second.future;
      final older = repository.fetchFeed(query);
      final newer = repository.fetchFeed(query);
      second.complete(PageResult(items: [_artwork('newer')]));
      await newer;
      first.complete(PageResult(items: [_artwork('older')]));
      await older;
      source.feed = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      expect((await repository.fetchFeed(query)).items.single.id, 'newer');
    },
  );

  test('a stale denial cannot remove the newer successful snapshot', () async {
    final first = Completer<PageResult<Artwork>>();
    source.feed = (_, _) => first.future;
    final older = repository.fetchFeed(query);
    source.feed = (_, _) async => PageResult(items: [_artwork('newer')]);
    await repository.fetchFeed(query);
    first.completeError(const AppFailure(AppFailureKind.permissionDenied));
    await expectLater(older, throwsA(isA<AppFailure>()));
    source.feed = (_, _) async =>
        throw const AppFailure(AppFailureKind.network);
    expect((await repository.fetchFeed(query)).items.single.id, 'newer');
  });

  test(
    'bookmark mutations discard snapshots from before and during the write',
    () async {
      await saveFeed();
      final write = Completer<void>();
      source.bookmark = () => write.future;
      final pending = repository.addBookmark(
        'synthetic-first',
        visibility: BookmarkVisibility.private,
      );
      await Future<void>.delayed(Duration.zero);
      expect(store.snapshots, isEmpty);
      await saveFeed();
      expect(store.snapshots, isNotEmpty);
      write.completeError(const AppFailure(AppFailureKind.timeout));
      await expectLater(pending, throwsA(isA<AppFailure>()));
      expect(store.snapshots, isEmpty);
      expect(source.bookmarkWrites, 1);
    },
  );

  test('failed cleanup cannot expose stale snapshots after a write', () async {
    await saveFeed();
    store.failClears = true;
    await repository.removeBookmark('synthetic-first');
    expect(source.bookmarkWrites, 1);
    expect(store.snapshots, isNotEmpty);
    source.feed = (_, _) async =>
        throw const AppFailure(AppFailureKind.network);
    await expectLater(repository.fetchFeed(query), throwsA(isA<AppFailure>()));
  });
}

Artwork _artwork(String id) => Artwork(
  id: id,
  title: '合成作品',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者', isFollowed: true),
  images: const ImageVariants(),
  isBookmarked: true,
);

final class _Cursor implements PageCursor {
  const _Cursor();
}

final class _Source extends DemoArtworkRepository {
  Future<PageResult<Artwork>> Function(FeedQuery, PageCursor?) feed = (
    _,
    _,
  ) async => PageResult(items: [_artwork('synthetic-first')]);
  Future<ArtworkDetail> Function(String) detail = (id) async =>
      ArtworkDetail(artwork: _artwork(id));
  Future<void> Function() bookmark = () async {};
  int bookmarkWrites = 0;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) => feed(query, cursor);

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) => detail(id);

  @override
  Future<void> addBookmark(
    String id, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) {
    bookmarkWrites++;
    return bookmark();
  }

  @override
  Future<void> removeBookmark(String id, {CancellationSignal? cancellation}) {
    bookmarkWrites++;
    return bookmark();
  }
}

final class _Store implements LocalDataStore {
  final snapshots = <String, StoredSnapshot>{};
  bool failReads = false;
  bool failWrites = false;
  bool failClears = false;
  Completer<void>? writeGate;
  final writeStarted = Completer<void>();
  Completer<void>? readGate;
  final readStarted = Completer<void>();
  int writeCalls = 0;

  @override
  Future<StoredSnapshot?> readSnapshot(String scope, String key) async {
    if (key == 'synthetic-block') {
      if (!readStarted.isCompleted) readStarted.complete();
      await readGate?.future;
    }
    if (failReads) throw StateError('Synthetic read failure');
    return snapshots[key];
  }

  @override
  Future<void> writeSnapshot(String scope, StoredSnapshot snapshot) async {
    writeCalls++;
    if (!writeStarted.isCompleted) writeStarted.complete();
    await writeGate?.future;
    if (failWrites) throw StateError('Synthetic disk failure');
    snapshots[snapshot.key] = snapshot;
  }

  @override
  Future<void> deleteSnapshot(String scope, String key) async {
    snapshots.remove(key);
  }

  @override
  Future<void> clearSnapshots(String scope) async {
    if (failClears) throw StateError('Synthetic cleanup failure');
    snapshots.clear();
  }

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

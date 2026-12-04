import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

import '../../../support/artwork_scenarios.dart';

void main() {
  test('default local feed keeps all six existing design samples', () async {
    final repository = DemoArtworkRepository();
    final page = await repository.fetchFeed(const FeedQuery.recommended());
    expect(page.items.map((item) => item.id), [
      'night',
      'lace',
      'pumpkin',
      'silver',
      'window',
      'twins',
    ]);
    expect(page.nextCursor, isNull);
    expect(page.items.first.images.large!.scheme, 'asset');
  });

  test(
    'paging returns each sample once and finishes with a null cursor',
    () async {
      final repository = DemoArtworkRepository(pageSize: 2);
      const query = FeedQuery.recommended();
      final first = await repository.fetchFeed(query);
      final second = await repository.fetchFeed(
        query,
        cursor: first.nextCursor,
      );
      final third = await repository.fetchFeed(
        query,
        cursor: second.nextCursor,
      );
      expect(first.nextCursor, isNotNull);
      expect(second.nextCursor, isNotNull);
      expect(third.nextCursor, isNull);
      final ids = [
        ...first.items,
        ...second.items,
        ...third.items,
      ].map((item) => item.id).toList();
      expect(ids.length, 6);
      expect(ids.toSet().length, 6);
      expect(() => first.items.clear(), throwsUnsupportedError);
      final repeatedFirst = await repository.fetchFeed(query);
      expect(repeatedFirst.nextCursor, first.nextCursor);
      expect(repeatedFirst.nextCursor.hashCode, first.nextCursor.hashCode);
    },
  );

  test('cursor is restricted to its original repository and query', () async {
    final repository = DemoArtworkRepository(pageSize: 1);
    final page = await repository.fetchFeed(const FeedQuery.recommended());
    await expectLater(
      repository.fetchFeed(FeedQuery.related('night'), cursor: page.nextCursor),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    await expectLater(
      DemoArtworkRepository(pageSize: 1)
          .fetchFeed(const FeedQuery.recommended(), cursor: page.nextCursor),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
  });

  test(
    'related and artist queries select the requested local subset',
    () async {
      final repository = DemoArtworkRepository();
      final related = await repository.fetchFeed(FeedQuery.related('night'));
      expect(related.items.map((item) => item.id), isNot(contains('night')));
      final artist = await repository.fetchFeed(
        FeedQuery.artistWorks(artistId: 'demo-artist-ann'),
      );
      expect(artist.items.map((item) => item.id), ['lace', 'twins']);
    },
  );

  test(
    'multi-page and unavailable-resource details retain missing metadata',
    () async {
      final repository = DemoArtworkRepository(details: artworkScenarios());
      final detail = await repository.getDetail('synthetic-multi');
      expect(detail.artwork.pageCount, 3);
      expect(detail.pages.map((page) => page.index), [0, 2]);
      expect(detail.pages.last.size, isNull);
      final missing = await repository.getDetail('synthetic-missing');
      expect(missing.artwork.size, isNull);
      expect(missing.artwork.images.large, isNull);
      expect(missing.pages, isEmpty);
      await expectLater(
        repository.getDetail('absent'),
        throwsA(_failure(AppFailureKind.notFound)),
      );
    },
  );

  test('content and search queries keep their distinct parameters', () async {
    final repository = DemoArtworkRepository(details: artworkScenarios());
    final manga = await repository.fetchFeed(
      const FeedQuery.recommended(contentType: ArtworkContentType.manga),
    );
    expect(manga.items.single.id, 'synthetic-multi');
    final partial = await repository.fetchFeed(FeedQuery.search(word: '风景'));
    expect(partial.items.map((item) => item.id), [
      'synthetic-multi',
      'synthetic-single',
    ]);
    final exact = await repository.fetchFeed(
      FeedQuery.search(word: '风景', target: SearchTarget.exactMatchForTags),
    );
    expect(exact.items.single.id, 'synthetic-single');
    final caption = await repository.fetchFeed(
      FeedQuery.search(
        word: '第二页',
        target: SearchTarget.titleAndCaption,
        startDate: '2026-12-02',
        endDate: '2026-12-02',
      ),
    );
    expect(caption.items.single.id, 'synthetic-multi');
  });

  test(
    'new works use chronological paging and distinct content types',
    () async {
      final repository = DemoArtworkRepository(
        pageSize: 1,
        details: [
          _dated('old', DateTime.utc(2026, 11, 1)),
          _dated('unknown', null),
          _dated('new', DateTime.utc(2026, 12, 1)),
          ...artworkScenarios(),
        ],
      );
      const query = FeedQuery.latest();
      final first = await repository.fetchFeed(query);
      final second = await repository.fetchFeed(
        query,
        cursor: first.nextCursor,
      );
      expect(first.items.single.id, 'new');
      expect(second.items.single.id, 'synthetic-single');
      final manga = await repository.fetchFeed(
        const FeedQuery.latest(contentType: ArtworkContentType.manga),
      );
      expect(manga.items.single.id, 'synthetic-multi');
      expect(manga.nextCursor, isNull);
    },
  );

  test(
    'bookmark writes update fresh detail and filtered bookmark reads',
    () async {
      final repository = DemoArtworkRepository();
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.private,
        tags: ['测试收藏'],
      );
      expect(
        (await repository.getDetail('night')).artwork.isBookmarked,
        isTrue,
      );
      final saved = await repository.fetchFeed(
        FeedQuery.bookmarks(
          userId: 'demo',
          visibility: BookmarkVisibility.private,
          tag: '测试收藏',
        ),
      );
      expect(saved.items.single.id, 'night');
      final public = await repository.fetchFeed(
        FeedQuery.bookmarks(userId: 'demo'),
      );
      expect(public.items, isEmpty);
      await repository.removeBookmark('night');
      expect(
        (await repository.getDetail('night')).artwork.isBookmarked,
        isFalse,
      );
      expect(
        (await repository.fetchFeed(
          FeedQuery.bookmarks(
            userId: 'demo',
            visibility: BookmarkVisibility.private,
          ),
        )).items,
        isEmpty,
      );
    },
  );

  test('cancelled operations do not read or mutate bookmark state', () async {
    final repository = DemoArtworkRepository();
    final cancellation = CancellationSignal()..cancel();
    await expectLater(
      repository.fetchFeed(
        const FeedQuery.recommended(),
        cancellation: cancellation,
      ),
      throwsA(isA<RequestCancelled>()),
    );
    await expectLater(
      repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.public,
        cancellation: cancellation,
      ),
      throwsA(isA<RequestCancelled>()),
    );
    expect((await repository.getDetail('night')).artwork.isBookmarked, isFalse);
  });

  test('synthetic failure can recover at the repository boundary', () async {
    final repository = FailingArtworkRepository();
    await expectLater(
      repository.fetchFeed(const FeedQuery.recommended()),
      throwsA(_failure(AppFailureKind.network)),
    );
    repository.failFeed = false;
    expect(
      (await repository.fetchFeed(const FeedQuery.recommended())).items,
      hasLength(6),
    );
  });

  test(
    'bookmark changes invalidate cursors before pagination can skip an item',
    () async {
      final repository = DemoArtworkRepository(pageSize: 1);
      for (final id in ['night', 'lace', 'silver']) {
        await repository.addBookmark(id, visibility: BookmarkVisibility.public);
      }
      final query = FeedQuery.bookmarks(userId: 'demo');
      final first = await repository.fetchFeed(query);
      expect(first.items.single.id, 'silver');
      await repository.removeBookmark('silver');
      await expectLater(
        repository.fetchFeed(query, cursor: first.nextCursor),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      final refreshed = await repository.fetchFeed(query);
      expect(refreshed.items.single.id, 'lace');
      final last = await repository.fetchFeed(
        query,
        cursor: refreshed.nextCursor,
      );
      expect(last.items.single.id, 'night');
    },
  );

  test(
    'date sorting keeps unknown dates last and equal dates stable',
    () async {
      final repository = DemoArtworkRepository(
        details: [
          _dated('old', DateTime.utc(2026, 11, 1)),
          _dated('unknown', null),
          _dated('new-first', DateTime.utc(2026, 12, 1)),
          _dated('new-second', DateTime.utc(2026, 12, 1)),
        ],
      );
      final descending = await repository.fetchFeed(
        FeedQuery.search(word: 'sample', target: SearchTarget.titleAndCaption),
      );
      expect(descending.items.map((item) => item.id), [
        'new-first',
        'new-second',
        'old',
        'unknown',
      ]);
      final ascending = await repository.fetchFeed(
        FeedQuery.search(
          word: 'sample',
          target: SearchTarget.titleAndCaption,
          sort: SearchSort.dateAscending,
        ),
      );
      expect(ascending.items.map((item) => item.id), [
        'old',
        'new-first',
        'new-second',
        'unknown',
      ]);
    },
  );
}

ArtworkDetail _dated(String id, DateTime? createdAt) => ArtworkDetail(
  artwork: Artwork(
    id: id,
    title: 'sample',
    artist: const Artist(),
    images: const ImageVariants(),
    createdAt: createdAt,
  ),
);

Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

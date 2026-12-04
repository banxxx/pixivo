import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

Artwork sampleArtwork({List<ArtworkTag> tags = const []}) => Artwork(
  id: 'synthetic-work',
  title: '合成作品',
  artist: const Artist(id: 'synthetic-artist', name: '示例作者'),
  images: const ImageVariants(),
  tags: tags,
);

void main() {
  group('domain invariants', () {
    test('image dimensions reject invalid values at runtime', () {
      expect(() => ImageSize(width: 0, height: 100), throwsArgumentError);
      expect(() => ImageSize(width: 100, height: -1), throwsArgumentError);
      expect(
        ImageSize(width: 600, height: 900).aspectRatio,
        closeTo(2 / 3, 0.001),
      );
    });

    test('artwork takes a read-only snapshot and preserves unknown values', () {
      final tags = [ArtworkTag(name: '风景')];
      final artwork = sampleArtwork(tags: tags);
      tags.clear();

      expect(artwork.tags.single.name, '风景');
      expect(() => artwork.tags.clear(), throwsUnsupportedError);
      expect(artwork.pageCount, isNull);
      expect(artwork.size, isNull);
      expect(artwork.isBookmarked, isNull);
      expect(artwork.bookmarkCount, isNull);
      expect(artwork.kind, ArtworkKind.unknown);
    });

    test('required identity and page indices have runtime validation', () {
      expect(
        () => Artwork(
          id: ' ',
          title: '',
          artist: const Artist(),
          images: const ImageVariants(),
        ),
        throwsArgumentError,
      );
      expect(() => ArtworkTag(name: ' '), throwsArgumentError);
      expect(
        () => ArtworkPage(index: -1, images: const ImageVariants()),
        throwsArgumentError,
      );
    });

    test('zero statistics remain known and timestamps normalize to UTC', () {
      final artwork = Artwork(
        id: 'synthetic-work',
        title: '',
        artist: const Artist(),
        images: const ImageVariants(),
        bookmarkCount: 0,
        viewCount: 0,
        commentCount: 0,
        isBookmarked: false,
        createdAt: DateTime.parse('2026-12-04T08:30:00+08:00'),
      );

      expect(artwork.bookmarkCount, 0);
      expect(artwork.viewCount, 0);
      expect(artwork.commentCount, 0);
      expect(artwork.isBookmarked, isFalse);
      expect(artwork.createdAt, DateTime.utc(2026, 12, 4, 0, 30));
      expect(artwork.createdAt!.isUtc, isTrue);
    });

    test('bookmark copies preserve metadata without guessing counts', () {
      final original = sampleArtwork(tags: [ArtworkTag(name: '风景')]);
      final bookmarked = original.withBookmark(true);
      final unknown = bookmarked.withBookmark(null);

      expect(original.isBookmarked, isNull);
      expect(bookmarked.isBookmarked, isTrue);
      expect(unknown.isBookmarked, isNull);
      expect(bookmarked.id, original.id);
      expect(bookmarked.artist, same(original.artist));
      expect(bookmarked.images, same(original.images));
      expect(bookmarked.tags.single, same(original.tags.single));
      expect(bookmarked.bookmarkCount, isNull);
    });

    test('detail snapshots preserve sparse source page indices', () {
      final pages = [
        ArtworkPage(index: 0, images: const ImageVariants()),
        ArtworkPage(index: 2, images: const ImageVariants()),
      ];
      final detail = ArtworkDetail(artwork: sampleArtwork(), pages: pages);
      pages.clear();

      expect(detail.pages.map((page) => page.index), [0, 2]);
      expect(() => detail.pages.clear(), throwsUnsupportedError);
      expect(detail.caption, '');
    });

    test('an empty result can still carry a next-page cursor', () {
      const cursor = TestCursor();
      final mutableItems = <Artwork>[];
      final page = PageResult(items: mutableItems, nextCursor: cursor);
      mutableItems.add(sampleArtwork());

      expect(page.items, isEmpty);
      expect(page.nextCursor, same(cursor));
      expect(() => page.items.add(sampleArtwork()), throwsUnsupportedError);
    });
  });

  group('query identity', () {
    test('equivalent queries have stable equality and hash codes', () {
      final pairs = <(FeedQuery, FeedQuery)>[
        (const FeedQuery.recommended(), const RecommendedFeedQuery()),
        (const FeedQuery.latest(), const LatestFeedQuery()),
        (
          FeedQuery.ranking(date: '2026-12-04'),
          RankingFeedQuery(date: '2026-12-04'),
        ),
        (FeedQuery.search(word: '風景'), SearchFeedQuery(word: '風景')),
        (const FeedQuery.following(), const FollowingFeedQuery()),
        (FeedQuery.bookmarks(userId: '1'), BookmarksFeedQuery(userId: '1')),
        (
          FeedQuery.artistWorks(artistId: '1'),
          ArtistWorksFeedQuery(artistId: '1'),
        ),
        (FeedQuery.related('1'), RelatedFeedQuery('1')),
      ];

      for (final (left, right) in pairs) {
        expect(left, right);
        expect(left.hashCode, right.hashCode);
        expect(<FeedQuery>{left, right}, hasLength(1));
      }
    });

    test('result-changing parameters produce different query identities', () {
      expect(const FeedQuery.latest(), isNot(const FeedQuery.recommended()));
      expect(
        const FeedQuery.latest(),
        isNot(const FeedQuery.latest(contentType: ArtworkContentType.manga)),
      );
      expect(
        const FeedQuery.recommended(),
        isNot(
          const FeedQuery.recommended(contentType: ArtworkContentType.manga),
        ),
      );
      expect(
        FeedQuery.search(word: 'Art', showAi: false),
        isNot(FeedQuery.search(word: 'Art')),
      );
      expect(
        FeedQuery.search(word: 'Art'),
        isNot(FeedQuery.search(word: 'art')),
      );
      expect(
        FeedQuery.bookmarks(userId: '1'),
        isNot(
          FeedQuery.bookmarks(
            userId: '1',
            visibility: BookmarkVisibility.private,
          ),
        ),
      );
      expect(FeedQuery.related('1'), isNot(FeedQuery.related('2')));
    });

    test('query values reject empty identifiers and impossible dates', () {
      expect(() => FeedQuery.related(' '), throwsArgumentError);
      expect(() => FeedQuery.search(word: ''), throwsArgumentError);
      expect(() => FeedQuery.ranking(date: '2026-02-30'), throwsArgumentError);
      expect(() => FeedQuery.ranking(date: '2026-2-01'), throwsArgumentError);
      expect(
        () => FeedQuery.search(
          word: '風景',
          startDate: '2026-12-04',
          endDate: '2026-12-03',
        ),
        throwsArgumentError,
      );
      expect(FeedQuery.ranking(date: '2024-02-29'), isA<RankingFeedQuery>());
    });
  });

  group('cancellation', () {
    test('detached callbacks stay detached and cancellation is idempotent', () {
      final signal = CancellationSignal();
      var calls = 0;
      final remove = signal.onCancel(() => calls++);
      remove();
      signal.onCancel(() => calls++);

      signal.cancel();
      signal.cancel();

      expect(calls, 1);
      expect(signal.isCancelled, isTrue);
      expect(signal.throwIfCancelled, throwsA(isA<RequestCancelled>()));
      signal.onCancel(() => calls++);
      expect(calls, 2);
    });

    test('each subscription has its own removal handle', () {
      final signal = CancellationSignal();
      var calls = 0;
      void callback() => calls++;
      final remove = signal.onCancel(callback);
      signal.onCancel(callback);
      remove();

      signal.cancel();
      expect(calls, 1);
    });

    test(
      'a failing callback does not prevent other requests from cancelling',
      () {
        final signal = CancellationSignal();
        final errors = <Object>[];
        var secondCancelled = false;
        signal.onCancel(() => throw StateError('synthetic callback failure'));
        signal.onCancel(() => secondCancelled = true);

        runZonedGuarded(signal.cancel, (error, stack) => errors.add(error));

        expect(signal.isCancelled, isTrue);
        expect(secondCancelled, isTrue);
        expect(errors.single, isA<StateError>());
      },
    );
  });
}

final class TestCursor implements PageCursor {
  const TestCursor();
}

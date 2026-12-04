import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/data/mappers/artwork_mapper.dart';
import 'package:pixivo/features/artworks/data/mappers/pixiv_page_cursor.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/artworks/$name.json').readAsStringSync())
        as Map<String, dynamic>;

Matcher failureOf(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

void main() {
  late ArtworkMapper mapper;
  const query = RecommendedFeedQuery();
  const nextUrl =
      'https://api.example.invalid/v1/illust/recommended'
      '?offset=2&viewed%5B%5D=100000003&seed=synthetic';

  setUp(() {
    mapper = ArtworkMapper(
      allowedImageHosts: {'images.example.invalid'},
      allowedApiHosts: {'api.example.invalid'},
    );
  });

  group('artwork and detail mapping', () {
    test(
      'maps a single image with original, UTC time and known zero values',
      () {
        final detail = mapper.mapDetailResponse(fixture('single_detail'));
        final artwork = detail.artwork;

        expect(artwork.id, '100000001');
        expect(artwork.kind, ArtworkKind.illustration);
        expect(artwork.artist.id, '200000001');
        expect(artwork.artist.isFollowed, isFalse);
        expect(artwork.isBookmarked, isFalse);
        expect(artwork.bookmarkCount, 0);
        expect(artwork.viewCount, 0);
        expect(artwork.commentCount, 0);
        expect(artwork.createdAt, DateTime.utc(2026, 1, 1, 18, 4, 5));
        expect(artwork.size?.aspectRatio, closeTo(2 / 3, 0.0001));
        expect(artwork.tags.map((tag) => tag.name), ['夜景', '空']);
        expect(artwork.tags.last.translatedName, '天空');
        expect(detail.pages.single.index, 0);
        expect(
          detail.pages.single.images.original,
          Uri.parse('https://images.example.invalid/night-original.png'),
        );
        expect(detail.caption, '第一段 & 星光\n第二行\n\n另一段 说明');
      },
    );

    test(
      'keeps declared count and actual indexes when a middle page is absent',
      () {
        final detail = mapper.mapDetailResponse(fixture('multi_detail'));

        expect(detail.artwork.kind, ArtworkKind.manga);
        expect(detail.artwork.pageCount, 3);
        expect(detail.pages.map((page) => page.index), [0, 2]);
        expect(detail.pages.first.size?.width, 1000);
        expect(detail.pages.last.size, isNull);
        expect(detail.pages.last.images.medium, isNull);
        expect(
          detail.pages.last.images.original,
          Uri.parse('https://images.example.invalid/comic-2.png'),
        );
        expect(detail.artwork.images.original, isNull);
      },
    );

    test('uses a page-specific size when it is explicitly provided', () {
      final response = fixture('multi_detail');
      final raw = response['illust'] as Map<String, dynamic>;
      final page = (raw['meta_pages'] as List).last as Map<String, dynamic>;
      page['width'] = 1600;
      page['height'] = 900;

      final detail = mapper.mapDetailResponse(response);

      expect(detail.pages.last.size?.aspectRatio, closeTo(16 / 9, 0.0001));
    });

    test(
      'preserves an unknown count and never synthesizes missing originals',
      () {
        final detail = mapper.mapDetailResponse({
          'illust': {
            'id': 'demo-unknown-count',
            'image_urls': {
              'medium': 'https://images.example.invalid/preview.webp',
            },
          },
        });

        expect(detail.artwork.pageCount, isNull);
        expect(detail.pages.single.images.original, isNull);
        expect(detail.pages.single.size, isNull);
        expect(detail.artwork.artist.id, isNull);
        expect(detail.artwork.artist.name, isEmpty);
        expect(detail.artwork.isBookmarked, isNull);
      },
    );

    test('normalizes invalid optional fields without losing the artwork', () {
      final response = fixture('feed_mixed');
      final json = (response['illusts'] as List).last as Map<String, dynamic>;

      final artwork = mapper.mapArtwork(json);

      expect(artwork.id, 'demo-missing-fields');
      expect(artwork.title, isEmpty);
      expect(artwork.kind, ArtworkKind.unknown);
      expect(artwork.size, isNull);
      expect(artwork.pageCount, isNull);
      expect(artwork.images.medium, isNull);
      expect(artwork.images.large, isNull);
      expect(artwork.artist.id, isNull);
      expect(artwork.artist.isFollowed, isNull);
      expect(artwork.tags.single.name, '有效标签');
      expect(artwork.tags.single.translatedName, isNull);
      expect(artwork.createdAt, isNull);
      expect(artwork.isBookmarked, isNull);
      expect(artwork.bookmarkCount, isNull);
      expect(artwork.viewCount, isNull);
      expect(artwork.commentCount, isNull);
    });

    test('rejects overflowing or timezone-ambiguous creation timestamps', () {
      for (final timestamp in [
        '2026-02-30T12:00:00+09:00',
        '2026-02-29T12:00:00Z',
        '2026-00-01T12:00:00Z',
        '2026-13-01T12:00:00Z',
        '2026-01-00T12:00:00Z',
        '2026-01-32T12:00:00Z',
        '2026-01-01T24:00:00Z',
        '2026-01-01T12:60:00Z',
        '2026-01-01T12:00:60Z',
        '2026-01-01T12:00:00+24:00',
        '2026-01-01T12:00:00-09:60',
        '2026-01-01T12:00:00',
        '2026-01-01',
      ]) {
        final artwork = mapper.mapArtwork({
          'id': 'demo-timestamp',
          'create_date': timestamp,
        });
        expect(artwork.createdAt, isNull, reason: timestamp);
      }
    });

    test('maps valid leap dates, fractions and timezone offsets to UTC', () {
      final cases = [
        ('2024-02-29T12:30:45Z', DateTime.utc(2024, 2, 29, 12, 30, 45)),
        ('2026-01-01T00:15:00+05:30', DateTime.utc(2025, 12, 31, 18, 45)),
        ('2026-01-01T23:45:00-03:30', DateTime.utc(2026, 1, 2, 3, 15)),
        (
          '2026-01-01T00:00:00.123456+00:00',
          DateTime.utc(2026, 1, 1, 0, 0, 0, 123, 456),
        ),
      ];
      for (final (timestamp, expected) in cases) {
        final artwork = mapper.mapArtwork({
          'id': 'demo-timestamp',
          'create_date': timestamp,
        });
        expect(artwork.createdAt, expected, reason: timestamp);
        expect(artwork.createdAt!.isUtc, isTrue);
      }
    });

    test('requires both dimensions to be valid before constructing a size', () {
      for (final height in [null, 0, -1, '900']) {
        final artwork = mapper.mapArtwork({
          'id': 'demo-size',
          'width': 1200,
          'height': height,
        });
        expect(artwork.size, isNull);
      }
    });

    test('rejects missing or wrongly typed required IDs', () {
      for (final id in [null, '', ' ', 0, -1, 1.5, true, <Object>[]]) {
        expect(
          () => mapper.mapArtwork({'id': id}),
          throwsA(failureOf(AppFailureKind.invalidData)),
        );
      }
    });

    test('maps explicitly invisible detail to a permission failure', () {
      expect(
        () => mapper.mapDetailResponse({
          'illust': {'id': 'hidden-example', 'visible': false},
        }),
        throwsA(failureOf(AppFailureKind.permissionDenied)),
      );
    });

    test('converts markup to text while excluding executable content', () {
      final detail = mapper.mapDetailResponse({
        'illust': {
          'id': 'demo-caption',
          'caption':
              '<div>A&nbsp;B</div><p>&lt;作品&gt;<br>C</p>'
              '<style>secret style</style><script>secret script</script>',
        },
      });

      expect(detail.caption, 'A B\n\n<作品>\nC');
    });

    test('retains usable metadata when optional image URLs are disallowed', () {
      for (final url in [
        'http://images.example.invalid/work.png',
        'https://images.example.invalid.evil.invalid/work.png',
        'https://synthetic@images.example.invalid/work.png',
        'https://images.example.invalid:8443/work.png',
        'https://images.example.invalid/work.png#fragment',
        'asset:///assets/demo/image.webp',
      ]) {
        final detail = mapper.mapDetailResponse({
          'illust': {
            'id': 'demo-url',
            'image_urls': {'medium': url},
          },
        });
        expect(detail.artwork.images.medium, isNull);
        expect(detail.pages, isEmpty);
      }
    });

    test('keeps explicit original-only pages', () {
      final detail = mapper.mapDetailResponse({
        'illust': {
          'id': 'demo-original',
          'meta_single_page': {
            'original_image_url': 'https://images.example.invalid/original.png',
          },
        },
      });
      expect(detail.pages.single.images.original, isNotNull);
      expect(detail.pages.single.images.medium, isNull);
    });
  });

  group('response and pagination mapping', () {
    test('skips individual invalid records and preserves valid item order', () {
      final page = mapper.mapFeedResponse(
        fixture('feed_mixed'),
        query: query,
        accountScope: 'synthetic-account',
        accountEpoch: 1,
      );

      expect(page.items.map((item) => item.id), [
        '100000003',
        'demo-missing-fields',
      ]);
      final cursor = page.nextCursor as PixivPageCursor;
      expect(cursor.uri.toString(), nextUrl);
    });

    test('keeps a cursor on an empty page', () {
      final page = mapper.mapFeedResponse(
        {'illusts': [], 'next_url': nextUrl},
        query: query,
        accountScope: 'synthetic-account',
        accountEpoch: 1,
      );

      expect(page.items, isEmpty);
      expect(page.nextCursor, isNotNull);
    });

    test('recognizes an explicitly exhausted empty feed', () {
      final page = mapper.mapFeedResponse(
        {'illusts': [], 'next_url': null},
        query: query,
        accountScope: 'synthetic-account',
        accountEpoch: 1,
      );
      expect(page.items, isEmpty);
      expect(page.nextCursor, isNull);
    });

    test('hidden valid records can produce an empty page with a cursor', () {
      final page = mapper.mapFeedResponse(
        {
          'illusts': [
            {'id': 'hidden-example', 'visible': false},
          ],
          'next_url': nextUrl,
        },
        query: query,
        accountScope: 'synthetic-account',
        accountEpoch: 1,
      );
      expect(page.items, isEmpty);
      expect(page.nextCursor, isNotNull);
    });

    test('reports a nonempty entirely malformed feed as invalid data', () {
      expect(
        () => mapper.mapFeedResponse(
          {
            'illusts': [
              null,
              'bad',
              {'title': 'missing-id'},
            ],
          },
          query: query,
          accountScope: 'synthetic-account',
          accountEpoch: 1,
        ),
        throwsA(failureOf(AppFailureKind.invalidData)),
      );
    });

    test(
      'does not turn invalid envelopes or business errors into empty feeds',
      () {
        for (final response in [
          null,
          [],
          {'illusts': {}},
          {'illusts': null},
        ]) {
          expect(
            () => mapper.mapFeedResponse(
              response,
              query: query,
              accountScope: 'synthetic-account',
              accountEpoch: 1,
            ),
            throwsA(failureOf(AppFailureKind.invalidData)),
          );
        }
        expect(
          () => mapper.mapFeedResponse(
            {
              'error': {'message': 'synthetic service failure'},
            },
            query: query,
            accountScope: 'synthetic-account',
            accountEpoch: 1,
          ),
          throwsA(failureOf(AppFailureKind.unknown)),
        );
        expect(
          () => mapper.mapDetailResponse({'illust': []}),
          throwsA(failureOf(AppFailureKind.invalidData)),
        );
      },
    );

    test(
      'rejects next URLs with an untrusted origin or unrelated endpoint',
      () {
        for (final url in [
          '',
          123,
          'http://api.example.invalid/v1/illust/recommended',
          'https://api.example.invalid.evil.invalid/v1/illust/recommended',
          'https://synthetic@api.example.invalid/v1/illust/recommended',
          'https://api.example.invalid:444/v1/illust/recommended',
          'https://api.example.invalid/v1/illust/recommended#fragment',
          'https://api.example.invalid/v1/user/profile/edit',
          'https://api.example.invalid/v1/illust/ranking',
        ]) {
          expect(
            () => mapper.mapFeedResponse(
              {'illusts': [], 'next_url': url},
              query: query,
              accountScope: 'synthetic-account',
              accountEpoch: 1,
            ),
            throwsA(failureOf(AppFailureKind.invalidData)),
          );
        }
      },
    );

    test('binds a cursor to its query, account scope and account epoch', () {
      final cursor =
          mapper
                  .mapFeedResponse(
                    {'illusts': [], 'next_url': nextUrl},
                    query: query,
                    accountScope: 'synthetic-account',
                    accountEpoch: 1,
                  )
                  .nextCursor!
              as PixivPageCursor;

      cursor.ensureMatches(
        query: const RecommendedFeedQuery(),
        accountScope: 'synthetic-account',
        accountEpoch: 1,
      );
      expect(
        () => cursor.ensureMatches(
          query: SearchFeedQuery(word: 'synthetic'),
          accountScope: 'synthetic-account',
          accountEpoch: 1,
        ),
        throwsA(failureOf(AppFailureKind.invalidData)),
      );
      expect(
        () => cursor.ensureMatches(
          query: query,
          accountScope: 'another-synthetic-account',
          accountEpoch: 1,
        ),
        throwsA(failureOf(AppFailureKind.invalidData)),
      );
      expect(
        () => cursor.ensureMatches(
          query: query,
          accountScope: 'synthetic-account',
          accountEpoch: 2,
        ),
        throwsA(failureOf(AppFailureKind.invalidData)),
      );
      expect(cursor.toString(), 'PixivPageCursor');
    });
  });
}

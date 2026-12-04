import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artists/data/artist_mapper.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/mappers/bookmark_mapper.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  final mapper = BookmarkMapper(allowedApiHosts: {'api.example.invalid'});
  final publicQuery = BookmarkTagsQuery(userId: '200000001');
  final privateQuery = BookmarkTagsQuery(
    userId: '200000001',
    visibility: BookmarkVisibility.private,
  );

  test(
    'bookmark models copy collections and tag queries use all conditions',
    () {
      final tags = ['合成标签'];
      final detail = BookmarkDetail(isBookmarked: true, tags: tags);
      tags.clear();
      expect(detail.tags, ['合成标签']);
      expect(() => detail.tags.add('new'), throwsUnsupportedError);
      expect(publicQuery, BookmarkTagsQuery(userId: '200000001'));
      expect(
        publicQuery.hashCode,
        BookmarkTagsQuery(userId: '200000001').hashCode,
      );
      expect(publicQuery, isNot(privateQuery));
      expect(publicQuery, isNot(BookmarkTagsQuery(userId: '200000002')));
      expect(() => BookmarkTagsQuery(userId: ' '), throwsArgumentError);
    },
  );

  test(
    'detail separates registered tags and suggestions without changing names',
    () {
      final detail = mapper.mapDetailResponse(
        _detail(
          tags: [
            {'name': '風景', 'is_registered': true},
            {'name': '雪 夜', 'is_registered': true},
            {'name': '候选', 'is_registered': false},
            {'name': '風景', 'is_registered': false},
            {'name': '風景', 'is_registered': true},
          ],
        ),
      );
      expect(detail.isBookmarked, isTrue);
      expect(detail.visibility, BookmarkVisibility.private);
      expect(detail.tags, ['風景', '雪 夜']);
      expect(detail.suggestedTags, ['候选']);
    },
  );

  test('unknown visibility remains unknown and an empty tag set is valid', () {
    final detail = mapper.mapDetailResponse(_detail(restrict: 'future'));
    expect(detail.visibility, isNull);
    expect(detail.tags, isEmpty);
    expect(detail.isBookmarked, isTrue);
    final absent = mapper.mapDetailResponse(_detail(bookmarked: false));
    expect(absent.isBookmarked, isFalse);
    expect(absent.visibility, isNull);
  });

  test('incomplete selection never becomes a destructive editing draft', () {
    final malformed = <Object?>[
      null,
      [],
      {'bookmark_detail': null},
      {
        'bookmark_detail': {'is_bookmarked': 'true', 'tags': []},
      },
      {
        'bookmark_detail': {'is_bookmarked': true},
      },
      _detail(
        tags: [
          {'name': 'missing flag'},
        ],
      ),
      _detail(
        tags: [
          {'name': 'unknown flag', 'is_registered': 1},
        ],
      ),
      _detail(
        tags: [
          {'name': '', 'is_registered': true},
        ],
      ),
      _detail(tags: [null]),
    ];
    for (final response in malformed) {
      expect(() => mapper.mapDetailResponse(response), throwsA(_invalidData));
    }
  });

  test(
    'tag list preserves zero and unknown counts and deduplicates by name',
    () {
      final page = mapper.mapTagsResponse(
        {
          'bookmark_tags': [
            {'name': '風景', 'count': 0},
            {'name': '風景', 'count': 4},
            {'name': '雪 夜', 'count': -1},
            {'name': '未计数'},
            {'name': ''},
            null,
          ],
        },
        query: publicQuery,
        accountScope: 'synthetic-account',
        accountEpoch: 0,
      );
      expect(page.items.map((tag) => tag.name), ['風景', '雪 夜', '未计数']);
      expect(page.items.map((tag) => tag.count), [0, null, null]);
      expect(page.nextCursor, isNull);
    },
  );

  test(
    'tag roots and entirely invalid nonempty lists fail, empty lists succeed',
    () {
      for (final response in <Object?>[
        null,
        [],
        {},
        {
          'bookmark_tags': [null],
        },
      ]) {
        expect(
          () => mapper.mapTagsResponse(
            response,
            query: publicQuery,
            accountScope: 'synthetic-account',
            accountEpoch: 0,
          ),
          throwsA(_invalidData),
        );
      }
      expect(
        mapper
            .mapTagsResponse(
              {'bookmark_tags': []},
              query: publicQuery,
              accountScope: 'synthetic-account',
              accountEpoch: 0,
            )
            .items,
        isEmpty,
      );
    },
  );

  group('remote bookmark reads', () {
    late _Sessions sessions;
    late _Adapter adapter;
    late PixivApiClient client;
    late RemoteArtworkRepository repository;

    setUp(() {
      sessions = _Sessions();
      adapter = _Adapter();
      client = PixivApiClient(
        sessions: sessions,
        adapter: adapter,
        baseUri: Uri.https('api.example.invalid'),
      );
      repository = RemoteArtworkRepository(client: client);
    });
    tearDown(() => client.close());

    test(
      'reads detail and scoped tags through registered GET endpoints',
      () async {
        adapter.respond = (request) => request.uri.path.endsWith('/detail')
            ? _detail()
            : {
                'bookmark_tags': [
                  {'name': '合成标签', 'count': 2},
                ],
              };
        final detail = await repository.getBookmarkDetail('100000001');
        final tags = await repository.fetchBookmarkTags(privateQuery);
        expect(detail.visibility, BookmarkVisibility.private);
        expect(tags.items.single.count, 2);
        expect(adapter.requests[0].uri.path, '/v2/illust/bookmark/detail');
        expect(adapter.requests[0].uri.queryParameters, {
          'illust_id': '100000001',
        });
        expect(adapter.requests[1].uri.path, '/v1/user/bookmark-tags/illust');
        expect(adapter.requests[1].uri.queryParameters, {
          'user_id': '200000001',
          'restrict': 'private',
        });
      },
    );

    test('retains complete tag pagination parameters', () async {
      const next =
          'https://api.example.invalid/v1/user/bookmark-tags/illust'
          '?user_id=200000001&restrict=private&offset=0&opaque=x%2By%26z';
      adapter.respond = (_) => {'bookmark_tags': [], 'next_url': next};
      final first = await repository.fetchBookmarkTags(privateQuery);
      await repository.fetchBookmarkTags(
        privateQuery,
        cursor: first.nextCursor,
      );
      expect(adapter.requests.last.uri.toString(), next);
    });

    test('tag cursors cannot cross queries, accounts or account epochs', () async {
      adapter.respond = (_) => {
        'bookmark_tags': [],
        'next_url':
            'https://api.example.invalid/v1/user/bookmark-tags/illust?offset=1',
      };
      final first = await repository.fetchBookmarkTags(privateQuery);
      for (final query in [publicQuery, BookmarkTagsQuery(userId: 'other')]) {
        await expectLater(
          repository.fetchBookmarkTags(query, cursor: first.nextCursor),
          throwsA(_invalidData),
        );
      }
      sessions.current = _session(epoch: 1);
      await expectLater(
        repository.fetchBookmarkTags(privateQuery, cursor: first.nextCursor),
        throwsA(_invalidData),
      );
      sessions.current = _session(scope: 'another');
      await expectLater(
        repository.fetchBookmarkTags(privateQuery, cursor: first.nextCursor),
        throwsA(_invalidData),
      );
      expect(adapter.requests, hasLength(1));
    });

    test(
      'tag cursors reject other paths, sources and unsafe URI components',
      () async {
        for (final next in [
          'http://api.example.invalid/v1/user/bookmark-tags/illust',
          'https://other.invalid/v1/user/bookmark-tags/illust',
          'https://api.example.invalid/v1/illust/recommended',
          'https://user@api.example.invalid/v1/user/bookmark-tags/illust',
          'https://api.example.invalid:444/v1/user/bookmark-tags/illust',
          'https://api.example.invalid/v1/user/bookmark-tags/illust#fragment',
        ]) {
          adapter.respond = (_) => {'bookmark_tags': [], 'next_url': next};
          await expectLater(
            repository.fetchBookmarkTags(publicQuery),
            throwsA(_invalidData),
          );
        }
      },
    );

    test(
      'cancellation prevents reads and invalid IDs fail before transport',
      () async {
        final cancellation = CancellationSignal()..cancel();
        await expectLater(
          repository.getBookmarkDetail(' '),
          throwsA(_invalidData),
        );
        await expectLater(
          repository.getBookmarkDetail('100000001', cancellation: cancellation),
          throwsA(isA<RequestCancelled>()),
        );
        await expectLater(
          repository.fetchBookmarkTags(publicQuery, cancellation: cancellation),
          throwsA(isA<RequestCancelled>()),
        );
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'late detail and tag reads cannot cross account replacement',
      () async {
        for (final read in [
          () async => repository.getBookmarkDetail('100000001'),
          () async => repository.fetchBookmarkTags(publicQuery),
        ]) {
          final expectedRequests = adapter.requests.length + 1;
          final completion = Completer<Object?>();
          adapter.respond = (_) => completion.future;
          final pending = read();
          final expectation = expectLater(
            pending,
            throwsA(isA<RequestCancelled>()),
          );
          await _waitFor(() => adapter.requests.length == expectedRequests);
          sessions.current = _session(epoch: sessions.current.accountEpoch + 1);
          completion.complete({'bookmark_tags': [], ..._detail()});
          await expectation;
        }
      },
    );

    test(
      'empty tags are explicit and tag limits fail before sending',
      () async {
        adapter.respond = (_) => <String, Object?>{};
        await repository.addBookmark(
          '100000001',
          visibility: BookmarkVisibility.public,
        );
        expect(Uri.splitQueryString(adapter.bodies.single), {
          'illust_id': '100000001',
          'restrict': 'public',
          'tags[]': '',
        });
        await expectLater(
          repository.addBookmark(
            '100000001',
            visibility: BookmarkVisibility.public,
            tags: List.generate(11, (index) => 'tag$index'),
          ),
          throwsA(_invalidData),
        );
        expect(adapter.requests, hasLength(1));
      },
    );
  });

  test(
    'demo scopes tag counts, details and explicit clearing to visibility',
    () async {
      final repository = DemoArtworkRepository();
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.public,
        tags: ['風景', '空'],
      );
      await repository.addBookmark(
        'lace',
        visibility: BookmarkVisibility.public,
        tags: ['空'],
      );
      await repository.addBookmark(
        'silver',
        visibility: BookmarkVisibility.private,
        tags: ['風景'],
      );
      final public = await repository.fetchBookmarkTags(
        BookmarkTagsQuery(userId: 'demo'),
      );
      final private = await repository.fetchBookmarkTags(
        BookmarkTagsQuery(
          userId: 'demo',
          visibility: BookmarkVisibility.private,
        ),
      );
      expect(public.items.map((item) => (item.name, item.count)), [
        ('風景', 1),
        ('空', 2),
      ]);
      expect(private.items.map((item) => (item.name, item.count)), [('風景', 1)]);
      expect(repository.publicBookmarkCount, 2);
      expect((await repository.getBookmarkDetail('silver')).tags, ['風景']);
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.private,
      );
      expect((await repository.getBookmarkDetail('night')).tags, isEmpty);
      expect(repository.publicBookmarkCount, 1);
      await repository.removeBookmark('night');
      expect(
        (await repository.getBookmarkDetail('night')).isBookmarked,
        isFalse,
      );
    },
  );

  test(
    'demo tags paginate and reject stale, foreign and mixed-range cursors',
    () async {
      final repository = DemoArtworkRepository(pageSize: 1);
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.public,
        tags: ['a', 'b'],
      );
      final query = BookmarkTagsQuery(userId: 'demo');
      final first = await repository.fetchBookmarkTags(query);
      final second = await repository.fetchBookmarkTags(
        query,
        cursor: first.nextCursor,
      );
      expect(first.items.single.name, 'a');
      expect(second.items.single.name, 'b');
      expect(second.nextCursor, isNull);
      await expectLater(
        DemoArtworkRepository().fetchBookmarkTags(
          query,
          cursor: first.nextCursor,
        ),
        throwsA(_invalidData),
      );
      await expectLater(
        repository.fetchBookmarkTags(
          BookmarkTagsQuery(
            userId: 'demo',
            visibility: BookmarkVisibility.private,
          ),
          cursor: first.nextCursor,
        ),
        throwsA(_invalidData),
      );
      await repository.removeBookmark('night');
      await expectLater(
        repository.fetchBookmarkTags(query, cursor: first.nextCursor),
        throwsA(_invalidData),
      );
    },
  );

  test('demo recommendation cursors survive bookmark edits', () async {
    final repository = DemoArtworkRepository(pageSize: 1);
    const query = FeedQuery.recommended();
    final first = await repository.fetchFeed(query);
    await repository.addBookmark('lace', visibility: BookmarkVisibility.public);
    final second = await repository.fetchFeed(query, cursor: first.nextCursor);
    expect(second.items.single.id, 'lace');
    expect(second.items.single.isBookmarked, isTrue);
    await repository.removeBookmark('lace');
    final third = await repository.fetchFeed(query, cursor: second.nextCursor);
    expect(third.items.single.id, 'pumpkin');
  });

  test(
    'demo bookmark counts change once and preserve unknown totals',
    () async {
      final repository = DemoArtworkRepository(
        details: [_artworkDetail('known', 4), _artworkDetail('unknown', null)],
      );
      for (final id in ['known', 'unknown']) {
        await repository.addBookmark(id, visibility: BookmarkVisibility.public);
        await repository.addBookmark(
          id,
          visibility: BookmarkVisibility.private,
        );
      }
      expect((await repository.getDetail('known')).artwork.bookmarkCount, 5);
      expect(
        (await repository.getDetail('unknown')).artwork.bookmarkCount,
        isNull,
      );
      await repository.removeBookmark('known');
      expect((await repository.getDetail('known')).artwork.bookmarkCount, 4);
    },
  );

  test(
    'demo bookmark list follows insertion time and edits retain order',
    () async {
      final repository = DemoArtworkRepository();
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.public,
      );
      await repository.addBookmark(
        'lace',
        visibility: BookmarkVisibility.public,
      );
      await repository.addBookmark(
        'night',
        visibility: BookmarkVisibility.public,
        tags: ['合成'],
      );
      final result = await repository.fetchFeed(
        FeedQuery.bookmarks(userId: 'demo'),
      );
      expect(result.items.map((item) => item.id), ['lace', 'night']);
    },
  );

  test(
    'demo private tag reads reject other users and pre-cancelled requests',
    () async {
      final repository = DemoArtworkRepository();
      await expectLater(
        repository.fetchBookmarkTags(
          BookmarkTagsQuery(
            userId: 'other',
            visibility: BookmarkVisibility.private,
          ),
        ),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.kind,
            'kind',
            AppFailureKind.permissionDenied,
          ),
        ),
      );
      final cancelled = CancellationSignal()..cancel();
      await expectLater(
        repository.getBookmarkDetail('night', cancellation: cancelled),
        throwsA(isA<RequestCancelled>()),
      );
      await expectLater(
        repository.fetchBookmarkTags(
          BookmarkTagsQuery(userId: 'demo'),
          cancellation: cancelled,
        ),
        throwsA(isA<RequestCancelled>()),
      );
    },
  );

  test('profile exposes only known public bookmark totals', () async {
    final artistMapper = ArtistMapper();
    expect(
      artistMapper.mapDetailResponse({
        'user': {'id': 200000001},
        'profile': {'total_illust_bookmarks_public': 0},
      }).publicBookmarkCount,
      0,
    );
    expect(
      artistMapper.mapDetailResponse({
        'user': {'id': 200000001},
        'profile': {},
      }).publicBookmarkCount,
      isNull,
    );
    final artworks = DemoArtworkRepository();
    final artists = DemoArtistRepository(
      publicBookmarkCount: () => artworks.publicBookmarkCount,
    );
    await artworks.addBookmark('night', visibility: BookmarkVisibility.public);
    await artworks.addBookmark('lace', visibility: BookmarkVisibility.private);
    expect((await artists.getDetail('demo')).publicBookmarkCount, 1);
  });
}

final _invalidData = isA<AppFailure>().having(
  (failure) => failure.kind,
  'kind',
  AppFailureKind.invalidData,
);

Map<String, Object?> _detail({
  bool bookmarked = true,
  Object? restrict = 'private',
  List<Object?> tags = const [],
}) => {
  'bookmark_detail': {
    'is_bookmarked': bookmarked,
    'restrict': restrict,
    'tags': tags,
  },
};

ArtworkDetail _artworkDetail(String id, int? count) => ArtworkDetail(
  artwork: Artwork(
    id: id,
    title: id,
    artist: const Artist(),
    images: const ImageVariants(),
    isBookmarked: false,
    bookmarkCount: count,
  ),
  pages: const [],
);

ApiSession _session({String scope = 'synthetic-account', int epoch = 0}) =>
    ApiSession(
      accountScope: scope,
      accountEpoch: epoch,
      accessToken: 'synthetic-access',
    );

final class _Sessions implements ApiSessionSource {
  @override
  ApiSession current = _session();
}

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final bodies = <String>[];
  FutureOr<Object?> Function(RequestOptions) respond = (_) => _detail();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = requestStream == null
        ? <int>[]
        : await requestStream.expand((bytes) => bytes).toList();
    bodies.add(utf8.decode(body));
    final response = await respond(options);
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _waitFor(bool Function() predicate) async {
  for (var attempt = 0; attempt < 20 && !predicate(); attempt++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(predicate(), isTrue);
}

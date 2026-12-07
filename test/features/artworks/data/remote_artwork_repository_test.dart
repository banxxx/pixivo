import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/features/artworks/data/mappers/artwork_mapper.dart';
import 'package:pixivo/features/artworks/data/mappers/pixiv_page_cursor.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';

void main() {
  late _SyntheticSessions sessions;
  late _SyntheticHttpAdapter adapter;
  late PixivApiClient client;
  late RemoteArtworkRepository repository;

  setUp(() {
    sessions = _SyntheticSessions(_session());
    adapter = _SyntheticHttpAdapter();
    client = PixivApiClient(
      sessions: sessions,
      adapter: adapter,
      baseUri: Uri.parse('https://api.example.invalid'),
    );
    repository = RemoteArtworkRepository(
      client: client,
      mapper: ArtworkMapper(
        allowedApiHosts: {'api.example.invalid'},
        allowedImageHosts: {'images.example.invalid'},
      ),
    );
  });

  tearDown(() => client.close());

  final feedCases = <(String, FeedQuery, String, Map<String, String>)>[
    for (final (mode, wire) in [
      (RankingMode.weekRookie, 'week_rookie'),
      (RankingMode.weekOriginal, 'week_original'),
      (RankingMode.dayMale, 'day_male'),
      (RankingMode.dayFemale, 'day_female'),
      (RankingMode.dayManga, 'day_manga'),
      (RankingMode.dayAi, 'day_ai'),
    ])
      (
        'extended ranking $wire',
        FeedQuery.ranking(mode: mode, date: '2024-02-29'),
        '/v1/illust/ranking',
        {'mode': wire, 'date': '2024-02-29'},
      ),
    (
      'illustration recommendation',
      const FeedQuery.recommended(),
      '/v1/illust/recommended',
      {'content_type': 'illust'},
    ),
    (
      'manga recommendation',
      const FeedQuery.recommended(contentType: ArtworkContentType.manga),
      '/v1/illust/recommended',
      {'content_type': 'manga'},
    ),
    (
      'latest illustrations',
      const FeedQuery.latest(),
      '/v1/illust/new',
      {'content_type': 'illust'},
    ),
    (
      'latest manga',
      const FeedQuery.latest(contentType: ArtworkContentType.manga),
      '/v1/illust/new',
      {'content_type': 'manga'},
    ),
    (
      'ranking with an explicit date',
      FeedQuery.ranking(mode: RankingMode.month, date: '2026-11-30'),
      '/v1/illust/ranking',
      {'mode': 'month', 'date': '2026-11-30'},
    ),
    (
      'search retaining AI exclusion and special characters',
      FeedQuery.search(
        word: '雪 夜 + &',
        target: SearchTarget.titleAndCaption,
        sort: SearchSort.dateAscending,
        startDate: '2026-11-01',
        endDate: '2026-11-30',
        showAi: false,
      ),
      '/v1/search/illust',
      {
        'word': '雪 夜 + &',
        'search_target': 'title_and_caption',
        'sort': 'date_asc',
        'start_date': '2026-11-01',
        'end_date': '2026-11-30',
        'search_ai_type': '0',
      },
    ),
    (
      'private following',
      const FeedQuery.following(visibility: BookmarkVisibility.private),
      '/v2/illust/follow',
      {'restrict': 'private'},
    ),
    (
      'private bookmarks with a tag',
      FeedQuery.bookmarks(
        userId: '200000001',
        visibility: BookmarkVisibility.private,
        tag: '雪 夜',
      ),
      '/v1/user/bookmarks/illust',
      {'user_id': '200000001', 'restrict': 'private', 'tag': '雪 夜'},
    ),
    (
      'artist manga works',
      FeedQuery.artistWorks(
        artistId: '200000001',
        contentType: ArtworkContentType.manga,
      ),
      '/v1/user/illusts',
      {'user_id': '200000001', 'type': 'manga'},
    ),
    (
      'related artworks',
      FeedQuery.related('100000001'),
      '/v2/illust/related',
      {'illust_id': '100000001'},
    ),
  ];

  for (final (label, query, path, expectedParameters) in feedCases) {
    test('fetches and maps $label', () async {
      final result = await repository.fetchFeed(query);

      final request = adapter.requests.single;
      expect(request.options.method, 'GET');
      expect(request.options.uri.path, path);
      expect(request.options.uri.queryParameters, expectedParameters);
      expect(result.items.single.id, '100000001');
      expect(result.items.single.artist.id, '200000001');
      expect(result.items.single.isBookmarked, isFalse);
      expect(result.nextCursor, isNull);
    });
  }

  test('omits absent filters and serializes explicit AI inclusion', () async {
    await repository.fetchFeed(FeedQuery.search(word: '合成'));
    expect(adapter.requests.last.options.uri.queryParameters, {
      'word': '合成',
      'search_target': 'partial_match_for_tags',
      'sort': 'date_desc',
    });
    await repository.fetchFeed(
      FeedQuery.search(
        word: '合成',
        target: SearchTarget.exactMatchForTags,
        showAi: true,
      ),
    );
    expect(
      adapter.requests.last.options.uri.queryParameters['search_ai_type'],
      '1',
    );
    expect(
      adapter.requests.last.options.uri.queryParameters['search_target'],
      'exact_match_for_tags',
    );
  });

  test(
    'applies configured compatibility filter only to supported feeds',
    () async {
      final filtered = RemoteArtworkRepository(
        client: client,
        filter: 'for_ios',
      );
      for (final (_, query, _, _) in feedCases) {
        await filtered.fetchFeed(query);
        expect(
          adapter.requests.last.options.uri.queryParameters['filter'],
          query is FollowingFeedQuery ? isNull : 'for_ios',
        );
      }
      adapter.respond = (_, _) => _jsonResponse({'illust': _artwork()});
      await filtered.getDetail('100000001');
      expect(adapter.requests.last.options.uri.queryParameters, {
        'illust_id': '100000001',
      });
    },
  );

  test(
    'passes the complete server cursor without rebuilding its query',
    () async {
      const nextUrl =
          'https://api.example.invalid/v1/search/illust?'
          'word=%E9%9B%AA%20%E5%A4%9C&cursor=a%2Bb%2F%3D&cursor=second'
          '&search_ai_type=0&unknown=false';
      adapter.respond = (_, _) => _jsonResponse({
        'illusts': [_artwork()],
        'next_url': adapter.requests.length == 1 ? nextUrl : null,
      });
      final query = FeedQuery.search(word: '雪 夜', showAi: false);
      final firstPage = await repository.fetchFeed(query);

      final secondPage = await repository.fetchFeed(
        query,
        cursor: firstPage.nextCursor,
      );

      expect(adapter.requests.last.options.uri.toString(), nextUrl);
      expect(secondPage.items.single.id, '100000001');
      expect(secondPage.nextCursor, isNull);
    },
  );

  test('rejects cursors from a different query, account, or epoch', () async {
    const query = FeedQuery.recommended();
    final invalidCursors = [
      PixivPageCursor.fromNextUrl(
        'https://api.example.invalid/v1/illust/recommended?offset=20',
        query: const FeedQuery.recommended(
          contentType: ArtworkContentType.manga,
        ),
        accountScope: 'synthetic-account',
        accountEpoch: 1,
        allowedApiHosts: {'api.example.invalid'},
      ),
      PixivPageCursor.fromNextUrl(
        'https://api.example.invalid/v1/illust/recommended?offset=20',
        query: query,
        accountScope: 'other-synthetic-account',
        accountEpoch: 1,
        allowedApiHosts: {'api.example.invalid'},
      ),
      PixivPageCursor.fromNextUrl(
        'https://api.example.invalid/v1/illust/recommended?offset=20',
        query: query,
        accountScope: 'synthetic-account',
        accountEpoch: 0,
        allowedApiHosts: {'api.example.invalid'},
      ),
      _ForeignCursor(),
    ];
    for (final cursor in invalidCursors) {
      await expectLater(
        repository.fetchFeed(query, cursor: cursor),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    }
    expect(adapter.requests, isEmpty);
  });

  test(
    'new works follow max_illust_id and keep content scopes separate',
    () async {
      const nextUrl =
          'https://api.example.invalid/v1/illust/new?'
          'content_type=manga&max_illust_id=100000001&filter=for_ios';
      adapter.respond = (_, _) => _jsonResponse({
        'illusts': [_artwork()],
        'next_url': adapter.requests.length == 1 ? nextUrl : null,
      });
      const query = FeedQuery.latest(contentType: ArtworkContentType.manga);
      final firstPage = await repository.fetchFeed(query);
      await expectLater(
        repository.fetchFeed(
          const FeedQuery.latest(),
          cursor: firstPage.nextCursor,
        ),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      final secondPage = await repository.fetchFeed(
        query,
        cursor: firstPage.nextCursor,
      );
      expect(adapter.requests.last.options.uri.toString(), nextUrl);
      expect(adapter.requests, hasLength(2));
      expect(secondPage.nextCursor, isNull);
    },
  );

  test('rejects a server cursor with an untrusted host', () async {
    adapter.respond = (_, _) => _jsonResponse({
      'illusts': [_artwork()],
      'next_url': 'https://other.invalid/v1/illust/recommended?offset=20',
    });
    await expectLater(
      repository.fetchFeed(const FeedQuery.recommended()),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'maps detail pages and plain-text captions through the existing mapper',
    () async {
      adapter.respond = (_, _) => _jsonResponse({
        'illust': {..._artwork(), 'caption': '<p>合成说明</p><p>第二段</p>'},
      });
      final detail = await repository.getDetail('100000001');

      expect(adapter.requests.single.options.uri.path, '/v1/illust/detail');
      expect(adapter.requests.single.options.uri.queryParameters, {
        'illust_id': '100000001',
      });
      expect(detail.artwork.id, '100000001');
      expect(detail.pages.single.index, 0);
      expect(detail.caption, '合成说明\n\n第二段');
    },
  );

  test('encodes bookmark visibility and tags as a form on the wire', () async {
    adapter.respond = (_, _) => ResponseBody.fromString('', 204);
    await repository.addBookmark(
      '100000001',
      visibility: BookmarkVisibility.private,
      tags: ['风景', 'blue+sky', 'a&b'],
    );

    final request = adapter.requests.single;
    expect(request.options.method, 'POST');
    expect(request.options.uri.path, '/v2/illust/bookmark/add');
    expect(request.options.uri.hasQuery, isFalse);
    expect(request.options.contentType, Headers.formUrlEncodedContentType);
    expect(Uri.splitQueryString(request.body), {
      'illust_id': '100000001',
      'restrict': 'private',
      'tags[]': '风景 blue+sky a&b',
    });
  });

  test('sends an empty tag set and uses a separate delete endpoint', () async {
    adapter.respond = (_, _) => _jsonResponse(<String, Object?>{});
    await repository.addBookmark(
      '100000001',
      visibility: BookmarkVisibility.public,
    );
    expect(Uri.splitQueryString(adapter.requests.last.body), {
      'illust_id': '100000001',
      'restrict': 'public',
      'tags[]': '',
    });

    await repository.removeBookmark('100000001');
    final removal = adapter.requests.last;
    expect(removal.options.method, 'POST');
    expect(removal.options.uri.path, '/v1/illust/bookmark/delete');
    expect(Uri.splitQueryString(removal.body), {'illust_id': '100000001'});
  });

  test('rejects unrepresentable bookmark tags before sending', () async {
    for (final tag in ['', 'two words', 'line\nbreak', 'tab\tvalue']) {
      await expectLater(
        repository.addBookmark(
          '100000001',
          visibility: BookmarkVisibility.public,
          tags: [tag],
        ),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    }
    expect(adapter.requests, isEmpty);
  });

  test('propagates business and authentication failures for writes', () async {
    adapter.respond = (_, _) => _jsonResponse({
      'error': {'message': 'synthetic service rejection'},
    });
    await expectLater(
      repository.addBookmark(
        '100000001',
        visibility: BookmarkVisibility.public,
      ),
      throwsA(_failure(AppFailureKind.unknown)),
    );
    adapter.respond = (_, _) => _jsonResponse({}, status: 401);
    await expectLater(
      repository.removeBookmark('100000001'),
      throwsA(_failure(AppFailureKind.authenticationRequired)),
    );
    expect(adapter.requests, hasLength(2));
  });

  test('requires an active synthetic session before requesting', () async {
    sessions.current = null;
    await expectLater(
      repository.fetchFeed(const FeedQuery.recommended()),
      throwsA(_failure(AppFailureKind.authenticationRequired)),
    );
    expect(adapter.requests, isEmpty);
  });

  test('propagates pre-cancellation before requesting', () async {
    final cancellation = CancellationSignal()..cancel();
    await expectLater(
      repository.fetchFeed(
        const FeedQuery.recommended(),
        cancellation: cancellation,
      ),
      throwsA(isA<RequestCancelled>()),
    );
    expect(adapter.requests, isEmpty);
  });

  test('discards a response after a session replacement', () async {
    final received = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (_, _) {
      received.complete();
      return response.future;
    };
    final request = repository.fetchFeed(const FeedQuery.recommended());
    final expectation = expectLater(request, throwsA(isA<RequestCancelled>()));
    await received.future;

    final oldSession = sessions.current!;
    sessions.current = _session(epoch: 2);
    oldSession.invalidate();
    response.complete(
      _jsonResponse({
        'illusts': [_artwork()],
      }),
    );

    await expectation;
  });

  test(
    'rejects blank detail and mutation identifiers before sending',
    () async {
      await expectLater(
        repository.getDetail('  '),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      await expectLater(
        repository.addBookmark('', visibility: BookmarkVisibility.public),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      await expectLater(
        repository.removeBookmark('\t'),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(adapter.requests, isEmpty);
    },
  );
}

Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

ApiSession _session({int epoch = 1}) => ApiSession(
  accountScope: 'synthetic-account',
  accountEpoch: epoch,
  accessToken: 'synthetic-access-token',
);

final class _SyntheticSessions implements ApiSessionSource {
  _SyntheticSessions(this.current);

  @override
  ApiSession? current;
}

final class _ForeignCursor implements PageCursor {}

Map<String, Object?> _artwork() => {
  'id': 100000001,
  'title': '合成作品',
  'type': 'illust',
  'width': 800,
  'height': 1200,
  'image_urls': {
    'large': 'https://images.example.invalid/100000001-large.webp',
  },
  'user': {'id': 200000001, 'name': '合成作者'},
  'is_bookmarked': false,
};

ResponseBody _jsonResponse(Object? value, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(value),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

final class _SyntheticRequest {
  const _SyntheticRequest(this.options, this.body);

  final RequestOptions options;
  final String body;
}

final class _SyntheticHttpAdapter implements HttpClientAdapter {
  final List<_SyntheticRequest> requests = [];
  FutureOr<ResponseBody> Function(RequestOptions, String) respond = (_, _) =>
      _jsonResponse({
        'illusts': [_artwork()],
        'next_url': null,
      });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    final body = utf8.decode(bytes);
    requests.add(_SyntheticRequest(options, body));
    return respond(options, body);
  }

  @override
  void close({bool force = false}) {}
}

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
import 'package:pixivo/features/artists/data/remote_artist_repository.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';

void main() {
  late _SyntheticSessions sessions;
  late _SyntheticAdapter adapter;
  late PixivApiClient client;
  late RemoteArtistRepository repository;

  setUp(() {
    sessions = _SyntheticSessions();
    adapter = _SyntheticAdapter();
    client = PixivApiClient(
      sessions: sessions,
      adapter: adapter,
      baseUri: Uri.https('api.example.invalid'),
    );
    repository = RemoteArtistRepository(
      client: client,
      mapper: ArtistMapper(
        allowedApiHosts: {'api.example.invalid'},
        allowedImageHosts: {'images.example.invalid'},
      ),
    );
  });

  tearDown(() => client.close());

  test(
    'recommended author handles are optional and mapped without extra requests',
    () async {
      adapter.respond = (_) => _response({
        'user_previews': [
          {
            'user': {
              'id': 200000101,
              'name': '合成作者',
              'account': ' synthetic_handle ',
            },
            'illusts': [],
          },
          {
            'user': {'id': 200000102, 'name': '无账号名'},
            'illusts': [],
          },
        ],
      });
      final page = await repository.fetchArtists(
        const ArtistQuery.recommended(),
      );
      expect(page.items[0].accountName, 'synthetic_handle');
      expect(page.items[1].accountName, isNull);
    },
  );

  test(
    'maps detail fields and retains unknown follow state and counts',
    () async {
      adapter.respond = (_) => _response({
        'user': {
          'id': 200000101,
          'name': '合成作者',
          'account': 'synthetic_artist',
          'comment': '图像与日常\n第二行',
          'profile_image_urls': {
            'medium': 'https://images.example.invalid/avatar.webp',
          },
        },
        'profile': {
          'total_illusts': 0,
          'total_manga': 4,
          'total_follower': 0,
          'total_follow_users': -1,
          'total_mypixiv_users': '8',
          'background_image_url': 'https://images.example.invalid/cover.webp',
        },
      });
      final detail = await repository.getDetail('200000101');
      expect(adapter.requests.single.uri.path, '/v1/user/detail');
      expect(adapter.requests.single.uri.queryParameters, {
        'user_id': '200000101',
      });
      expect(detail.artist.name, '合成作者');
      expect(detail.artist.isFollowed, isNull);
      expect(detail.artist.avatarUrl!.path, '/avatar.webp');
      expect(detail.description, '图像与日常\n第二行');
      expect(detail.accountName, 'synthetic_artist');
      expect(detail.followerCount, 0);
      expect(detail.backgroundImageUrl!.path, '/cover.webp');
      expect(detail.illustrationCount, 0);
      expect(detail.mangaCount, 4);
      expect(detail.followingCount, isNull);
      expect(detail.myPixivCount, isNull);
    },
  );

  test(
    'allows sparse detail and ignores invalid optional image locations',
    () async {
      adapter.respond = (_) => _response({
        'user': {
          'id': '200000101',
          'name': null,
          'is_followed': false,
          'profile_image_urls': {'medium': 'https://untrusted.invalid/avatar'},
        },
        'profile': {'background_image_url': 'http://images.example.invalid/bg'},
      });
      final detail = await repository.getDetail('200000101');
      expect(detail.artist.name, '');
      expect(detail.artist.isFollowed, isFalse);
      expect(detail.artist.avatarUrl, isNull);
      expect(detail.backgroundImageUrl, isNull);
      expect(detail.illustrationCount, isNull);
    },
  );

  test('rejects missing or mismatched detail identity', () async {
    for (final body in [
      <String, Object?>{},
      {'user': <String, Object?>{}},
      {
        'user': {'id': 200000102},
      },
    ]) {
      adapter.respond = (_) => _response(body);
      await expectLater(repository.getDetail('200000101'), _invalidData);
    }
  });

  test(
    'maps all artist query endpoints and their allowed parameters',
    () async {
      final cases = <(ArtistQuery, String, Map<String, String>)>[
        (
          const ArtistQuery.recommended(),
          '/v1/user/recommended',
          {'filter': 'for_ios'},
        ),
        (
          ArtistQuery.search('猫 日本語'),
          '/v1/search/user',
          {'word': '猫 日本語', 'sort': 'date_desc', 'filter': 'for_ios'},
        ),
        (
          ArtistQuery.following(userId: '200000100'),
          '/v1/user/following',
          {'user_id': '200000100', 'restrict': 'public'},
        ),
        (
          ArtistQuery.following(
            userId: '200000100',
            visibility: BookmarkVisibility.private,
          ),
          '/v1/user/following',
          {'user_id': '200000100', 'restrict': 'private'},
        ),
        (
          ArtistQuery.followers('200000100'),
          '/v1/user/follower',
          {'user_id': '200000100', 'filter': 'for_ios'},
        ),
        (
          ArtistQuery.myPixiv('200000100'),
          '/v1/user/mypixiv',
          {'user_id': '200000100'},
        ),
      ];
      final filtered = RemoteArtistRepository(
        client: client,
        filter: 'for_ios',
      );
      for (final (query, path, parameters) in cases) {
        await filtered.fetchArtists(query);
        expect(adapter.requests.last.uri.path, path);
        expect(adapter.requests.last.uri.queryParameters, parameters);
      }
    },
  );

  test(
    'keeps valid artists with invalid previews and stable duplicate IDs',
    () async {
      adapter.respond = (_) => _response({
        'user_previews': [
          null,
          {
            'user': {'id': null},
          },
          {
            'user': {'id': 200000101, 'name': '先出现', 'is_followed': true},
            'illusts': [
              {
                'id': 100000101,
                'title': '合成图',
                'image_urls': {
                  'large': 'https://images.example.invalid/a.webp',
                },
              },
              {'id': 100000102, 'visible': false},
              {'title': '缺 ID'},
            ],
          },
          {
            'user': {'id': 200000102, 'name': '无封面'},
            'illusts': 'wrong',
          },
          {
            'user': {'id': 200000101, 'name': '重复'},
          },
        ],
      });
      final result = await repository.fetchArtists(
        const ArtistQuery.recommended(),
      );
      expect(result.items.map((preview) => preview.artist.id), [
        '200000101',
        '200000102',
      ]);
      expect(result.items.first.artist.name, '先出现');
      expect(result.items.first.artist.isFollowed, isTrue);
      expect(result.items.first.artworks.single.id, '100000101');
      expect(result.items.last.artworks, isEmpty);
      expect(() => result.items.clear(), throwsUnsupportedError);
      expect(() => result.items.first.artworks.clear(), throwsUnsupportedError);
    },
  );

  test('accepts empty pages and rejects malformed nonempty lists', () async {
    expect(
      (await repository.fetchArtists(const ArtistQuery.recommended())).items,
      isEmpty,
    );
    for (final body in <Object?>[
      null,
      [],
      {},
      {'user_previews': null},
      {
        'user_previews': [
          null,
          {},
          {
            'user': {'id': 0},
          },
        ],
      },
    ]) {
      adapter.respond = (_) => _response(body);
      await expectLater(
        repository.fetchArtists(const ArtistQuery.recommended()),
        _invalidData,
      );
    }
  });

  test('preserves the complete returned pagination URI', () async {
    const next =
        'https://api.example.invalid/v1/search/user?word=%E7%8C%AB&offset=0&opaque=abc&seed%5B%5D=1&seed%5B%5D=2';
    adapter.respond = (_) => _response({'user_previews': [], 'next_url': next});
    final query = ArtistQuery.search('猫');
    final first = await repository.fetchArtists(query);
    await repository.fetchArtists(query, cursor: first.nextCursor);
    expect(adapter.requests.last.uri.toString(), next);
    expect(adapter.requests.last.uri.queryParametersAll['seed[]'], ['1', '2']);
  });

  test('binds pagination to exact query, account and account epoch', () async {
    adapter.respond = (_) => _response({
      'user_previews': [],
      'next_url': 'https://api.example.invalid/v1/user/following?user_id=200000100&offset=30',
    });
    final query = ArtistQuery.following(userId: '200000100');
    final first = await repository.fetchArtists(query);
    await expectLater(
      repository.fetchArtists(
        ArtistQuery.following(
          userId: '200000100',
          visibility: BookmarkVisibility.private,
        ),
        cursor: first.nextCursor,
      ),
      _invalidData,
    );
    await expectLater(
      repository.fetchArtists(
        ArtistQuery.following(userId: '200000102'),
        cursor: first.nextCursor,
      ),
      _invalidData,
    );
    sessions.current = _session('synthetic-artist', 2);
    await expectLater(
      repository.fetchArtists(query, cursor: first.nextCursor),
      _invalidData,
    );
    sessions.current = _session('synthetic-other', 1);
    await expectLater(
      repository.fetchArtists(query, cursor: first.nextCursor),
      _invalidData,
    );
    expect(adapter.requests, hasLength(1));
  });

  test('rejects invalid cursor sources and unrelated list paths', () async {
    for (final next in [
      'http://api.example.invalid/v1/user/recommended',
      'https://api.example.invalid.evil.invalid/v1/user/recommended',
      'https://api.example.invalid:444/v1/user/recommended',
      'https://user@api.example.invalid/v1/user/recommended',
      'https://api.example.invalid/v1/user/recommended#fragment',
      'https://api.example.invalid/v1/user/following',
    ]) {
      adapter.respond = (_) =>
          _response({'user_previews': [], 'next_url': next});
      await expectLater(
        repository.fetchArtists(const ArtistQuery.recommended()),
        _invalidData,
      );
    }
  });

  test('uses the configured API host in its default mapper', () async {
    adapter.respond = (_) => _response({
      'user_previews': [],
      'next_url': 'https://api.example.invalid/v1/user/recommended?offset=30',
    });
    final result = await RemoteArtistRepository(client: client)
        .fetchArtists(const ArtistQuery.recommended());
    expect(result.nextCursor, isNotNull);
  });

  test(
    'encodes follow visibility and sends delete with only user ID',
    () async {
      adapter.respond = (_) => _response({});
      await repository.addFollow(
        '200000101',
        visibility: BookmarkVisibility.private,
      );
      await repository.addFollow(
        '200000101',
        visibility: BookmarkVisibility.public,
      );
      await repository.removeFollow('200000101');
      expect(adapter.requests.map((request) => request.method), [
        'POST',
        'POST',
        'POST',
      ]);
      expect(adapter.requests.map((request) => request.uri.path), [
        '/v1/user/follow/add',
        '/v1/user/follow/add',
        '/v1/user/follow/delete',
      ]);
      expect(adapter.bodies.map(Uri.splitQueryString), [
        {'user_id': '200000101', 'restrict': 'private'},
        {'user_id': '200000101', 'restrict': 'public'},
        {'user_id': '200000101'},
      ]);
    },
  );

  test('does not retry a follow request after server failure', () async {
    adapter.respond = (_) => _response({}, status: 503);
    await expectLater(
      repository.addFollow('200000101', visibility: BookmarkVisibility.public),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.kind,
          'kind',
          AppFailureKind.serviceUnavailable,
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('rejects blank IDs before acquiring a session', () async {
    await expectLater(repository.getDetail(' '), _invalidData);
    await expectLater(
      repository.addFollow('', visibility: BookmarkVisibility.public),
      _invalidData,
    );
    await expectLater(repository.removeFollow('\n'), _invalidData);
    expect(adapter.requests, isEmpty);
  });

  test('requires authentication for reads and follow writes', () async {
    sessions.current = null;
    final requiresAuth = throwsA(
      isA<AppFailure>().having(
        (error) => error.kind,
        'kind',
        AppFailureKind.authenticationRequired,
      ),
    );
    await expectLater(
      repository.fetchArtists(const ArtistQuery.recommended()),
      requiresAuth,
    );
    await expectLater(
      repository.addFollow('200000101', visibility: BookmarkVisibility.public),
      requiresAuth,
    );
    expect(adapter.requests, isEmpty);
  });

  test(
    'cancels before sending and discards a response after account replacement',
    () async {
      await expectLater(
        repository.fetchArtists(
          const ArtistQuery.recommended(),
          cancellation: CancellationSignal()..cancel(),
        ),
        throwsA(isA<RequestCancelled>()),
      );
      expect(adapter.requests, isEmpty);
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      adapter.respond = (_) {
        started.complete();
        return response.future;
      };
      final pending = repository.fetchArtists(const ArtistQuery.recommended());
      final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
      await started.future;
      sessions.current = _session('synthetic-new', 2);
      response.complete(_response({'user_previews': []}));
      await assertion;
    },
  );

  test('detail cancellation discards a delayed response', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (_) {
      started.complete();
      return response.future;
    };
    final cancellation = CancellationSignal();
    final pending = repository.getDetail(
      '200000101',
      cancellation: cancellation,
    );
    final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await started.future;
    cancellation.cancel();
    response.complete(
      _response({
        'user': {'id': 200000101},
      }),
    );
    await assertion;
  });

  test('query identities include relation owner, kind and visibility', () {
    expect(ArtistQuery.search('猫'), ArtistQuery.search('猫'));
    expect(ArtistQuery.search('猫').hashCode, ArtistQuery.search('猫').hashCode);
    expect(
      ArtistQuery.following(userId: '1'),
      isNot(ArtistQuery.followers('1')),
    );
    expect(
      ArtistQuery.following(userId: '1'),
      isNot(ArtistQuery.following(userId: '2')),
    );
    expect(
      ArtistQuery.following(userId: '1'),
      isNot(
        ArtistQuery.following(
          userId: '1',
          visibility: BookmarkVisibility.private,
        ),
      ),
    );
    expect(ArtistQuery.myPixiv('1'), isNot(ArtistQuery.followers('1')));
    expect(() => ArtistQuery.search(' '), throwsArgumentError);
    expect(() => ArtistQuery.following(userId: ''), throwsArgumentError);
    expect(() => ArtistQuery.followers(' '), throwsArgumentError);
    expect(() => ArtistQuery.myPixiv(''), throwsArgumentError);
  });

  test('demo paginates unique artists and searches names', () async {
    final demo = DemoArtistRepository(pageSize: 2);
    final first = await demo.fetchArtists(const ArtistQuery.recommended());
    final second = await demo.fetchArtists(
      const ArtistQuery.recommended(),
      cursor: first.nextCursor,
    );
    expect(first.items, hasLength(2));
    expect(second.items, hasLength(2));
    expect(
      first.items
          .map((item) => item.artist.id)
          .toSet()
          .intersection(second.items.map((item) => item.artist.id).toSet()),
      isEmpty,
    );
    final search = await demo.fetchArtists(ArtistQuery.search('Ann'));
    expect(search.items.single.artist.name, 'Ann');
    expect(search.items.single.artworks, hasLength(2));
  });

  test('demo follow state and works share public and private scopes', () async {
    final artists = DemoArtistRepository(accountScope: 'demo-viewer');
    final artworks = DemoArtworkRepository(follows: artists.isFollowing);
    const artistId = 'demo-artist-ann';
    expect((await artists.getDetail(artistId)).artist.isFollowed, isFalse);
    await artists.addFollow(artistId, visibility: BookmarkVisibility.private);
    expect((await artists.getDetail(artistId)).artist.isFollowed, isTrue);
    expect(
      (await artworks.fetchFeed(const FeedQuery.following())).items,
      isEmpty,
    );
    expect(
      (await artworks.fetchFeed(
        const FeedQuery.following(visibility: BookmarkVisibility.private),
      )).items,
      hasLength(2),
    );
    expect(
      (await artists.fetchArtists(
        ArtistQuery.following(
          userId: 'demo-viewer',
          visibility: BookmarkVisibility.private,
        ),
      )).items.single.artist.id,
      artistId,
    );
    expect(
      (await artists.fetchArtists(ArtistQuery.followers(artistId))).items,
      isEmpty,
    );
    await artists.addFollow(artistId, visibility: BookmarkVisibility.public);
    expect(
      (await artworks.fetchFeed(const FeedQuery.following())).items,
      hasLength(2),
    );
    expect(
      (await artists.fetchArtists(ArtistQuery.followers(artistId)))
          .items
          .single
          .artist
          .id,
      'demo-viewer',
    );
    expect((await artists.getDetail('demo-viewer')).followingCount, 1);
    await artists.removeFollow(artistId);
    expect((await artists.getDetail(artistId)).artist.isFollowed, isFalse);
    expect(
      (await artworks.fetchFeed(const FeedQuery.following())).items,
      isEmpty,
    );
  });

  test(
    'demo rejects stale and foreign cursors after relationship writes',
    () async {
      final demo = DemoArtistRepository(pageSize: 1);
      final other = DemoArtistRepository(pageSize: 1);
      final first = await demo.fetchArtists(const ArtistQuery.recommended());
      await expectLater(
        other.fetchArtists(
          const ArtistQuery.recommended(),
          cursor: first.nextCursor,
        ),
        _invalidData,
      );
      await demo.addFollow(
        'demo-artist-ann',
        visibility: BookmarkVisibility.public,
      );
      await demo.addFollow(
        'demo-artist-rabbit',
        visibility: BookmarkVisibility.public,
      );
      final following = ArtistQuery.following(userId: 'demo');
      final followedPage = await demo.fetchArtists(following);
      expect(followedPage.nextCursor, isNotNull);
      await demo.removeFollow('demo-artist-rabbit');
      await expectLater(
        demo.fetchArtists(following, cursor: followedPage.nextCursor),
        _invalidData,
      );
    },
  );

  test(
    'demo retains recommendation and search cursors after following',
    () async {
      for (final query in [
        const ArtistQuery.recommended(),
        ArtistQuery.search('demo-artist-'),
      ]) {
        final demo = DemoArtistRepository(pageSize: 1);
        final first = await demo.fetchArtists(query);
        final firstId = first.items.single.artist.id!;
        expect(first.items.single.artist.isFollowed, isFalse);
        expect(first.nextCursor, isNotNull);
        await demo.addFollow(firstId, visibility: BookmarkVisibility.public);
        await demo.addFollow(
          'demo-artist-ann',
          visibility: BookmarkVisibility.private,
        );
        final second = await demo.fetchArtists(query, cursor: first.nextCursor);
        expect(second.items.single.artist.id, 'demo-artist-ann');
        expect(second.items.single.artist.isFollowed, isTrue);
        expect(second.nextCursor, isNotNull);
        final refreshed = await demo.fetchArtists(query);
        expect(refreshed.items.single.artist.id, firstId);
        expect(refreshed.items.single.artist.isFollowed, isTrue);
        await demo.removeFollow(firstId);
        final third = await demo.fetchArtists(query, cursor: second.nextCursor);
        expect(third.items.single.artist.id, 'demo-artist-suke');
        expect(third.items.single.artist.isFollowed, isFalse);
      }
    },
  );

  test('demo handles private relation permissions, missing artists and cancellation', () async {
    final demo = DemoArtistRepository();
    await expectLater(
      demo.fetchArtists(
        ArtistQuery.following(
          userId: 'someone-else',
          visibility: BookmarkVisibility.private,
        ),
      ),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.kind,
          'kind',
          AppFailureKind.permissionDenied,
        ),
      ),
    );
    await expectLater(
      demo.getDetail('missing'),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.kind,
          'kind',
          AppFailureKind.notFound,
        ),
      ),
    );
    await expectLater(
      demo.addFollow(
        'demo-artist-ann',
        visibility: BookmarkVisibility.public,
        cancellation: CancellationSignal()..cancel(),
      ),
      throwsA(isA<RequestCancelled>()),
    );
    expect(
      (await demo.getDetail('demo-artist-ann')).artist.isFollowed,
      isFalse,
    );
    expect(
      (await demo.fetchArtists(ArtistQuery.myPixiv('demo'))).items,
      isEmpty,
    );
  });
}

final _invalidData = throwsA(
  isA<AppFailure>().having(
    (error) => error.kind,
    'kind',
    AppFailureKind.invalidData,
  ),
);

ApiSession _session(String account, int epoch) => ApiSession(
  accountScope: account,
  accountEpoch: epoch,
  accessToken: 'synthetic-artist-token',
);

final class _SyntheticSessions implements ApiSessionSource {
  @override
  ApiSession? current = _session('synthetic-artist', 1);
}

final class _SyntheticAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<String> bodies = [];
  FutureOr<ResponseBody> Function(RequestOptions) respond = (_) =>
      _response({'user_previews': []});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final bytes = await requestStream?.fold<List<int>>(
      <int>[],
      (result, chunk) => result..addAll(chunk),
    );
    bodies.add(utf8.decode(bytes ?? const []));
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _response(Object? body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/application/artist_list_controller.dart';
import 'package:pixivo/features/artists/application/artist_list_state.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';

void main() {
  test(
    'online bookmark controller writes through the remote composition',
    () async {
      final adapter = _BookmarkAdapter();
      final client = PixivApiClient(
        sessions: _SyntheticSessions(),
        adapter: adapter,
        baseUri: Uri.https('api.example.invalid'),
      );
      final container = ProviderContainer(
        overrides: [
          appDataModeProvider.overrideWithValue(AppDataMode.online),
          authStateProvider.overrideWith(_SignedInAccount.new),
          pixivApiClientProvider.overrideWithValue(client),
          remoteArtworkRepositoryOverride,
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      final detailSubscription = container.listen(
        artworkProvider('100000001'),
        (_, _) {},
      );
      addTearDown(detailSubscription.close);
      await container.read(artworkProvider('100000001').future);
      final controller = container.read(bookmarkControllerProvider.notifier);
      await controller.setBookmarked(
        '100000001',
        true,
        visibility: BookmarkVisibility.private,
        tags: ['合成标签'],
      );
      var state = container.read(bookmarkProvider('100000001'));
      expect(state.confirmedBookmarked, isTrue);
      expect(state.visibility, BookmarkVisibility.private);
      expect(state.tags, ['合成标签']);
      expect(state.bookmarkCount, 7);
      await controller.setBookmarked(
        '100000001',
        true,
        visibility: BookmarkVisibility.public,
        tags: const [],
      );
      state = container.read(bookmarkProvider('100000001'));
      expect(state.visibility, BookmarkVisibility.public);
      expect(state.tags, isEmpty);
      expect(state.bookmarkCount, 7);
      await controller.setBookmarked('100000001', false);
      state = container.read(bookmarkProvider('100000001'));
      expect(state.confirmedBookmarked, isFalse);
      expect(state.bookmarkCount, 6);
      expect(adapter.forms, [
        {'illust_id': '100000001', 'restrict': 'private', 'tags[]': '合成标签'},
        {'illust_id': '100000001', 'restrict': 'public', 'tags[]': ''},
        {'illust_id': '100000001'},
      ]);
      expect(adapter.paths, [
        '/v1/illust/detail',
        '/v2/illust/bookmark/add',
        '/v2/illust/bookmark/add',
        '/v1/illust/bookmark/delete',
      ]);
    },
  );

  test(
    'application providers consume the remote repository override',
    () async {
      final adapter = _SyntheticAdapter();
      final client = PixivApiClient(
        sessions: _SyntheticSessions(),
        adapter: adapter,
        baseUri: Uri.https('api.example.invalid'),
      );
      final container = ProviderContainer(
        overrides: [
          pixivApiClientProvider.overrideWithValue(client),
          remoteArtworkRepositoryOverride,
          remoteDiscoveryRepositoryOverride,
          remoteArtistRepositoryOverride,
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });

      Future<ArtworkFeedState> readFeed(FeedQuery query) {
        final loaded = Completer<ArtworkFeedState>();
        final subscription = container.listen(artworkFeedProvider(query), (
          _,
          state,
        ) {
          if (!loaded.isCompleted && state.hasLoaded) loaded.complete(state);
          if (!loaded.isCompleted && state.initialError != null) {
            loaded.completeError(state.initialError!);
          }
        }, fireImmediately: true);
        addTearDown(subscription.close);
        return loaded.future;
      }

      final works = await readFeed(const FeedQuery.recommended());
      final detailSubscription = container.listen(
        artworkProvider('100000001'),
        (_, _) {},
      );
      addTearDown(detailSubscription.close);
      final detail = await container.read(artworkProvider('100000001').future);
      final related = await readFeed(FeedQuery.related('100000001'));
      final latest = await readFeed(const FeedQuery.latest());
      final topicsSubscription = container.listen(
        trendingTagsProvider,
        (_, _) {},
      );
      addTearDown(topicsSubscription.close);
      final topics = await container.read(trendingTagsProvider.future);
      final artistSubscription = container.listen(
        artistDetailProvider('200000001'),
        (_, _) {},
      );
      addTearDown(artistSubscription.close);
      final artist = await container.read(
        artistDetailProvider('200000001').future,
      );
      final artistsLoaded = Completer<ArtistListState>();
      final authorsSubscription = container.listen(
        artistListProvider(const ArtistQuery.recommended()),
        (_, state) {
          if (!artistsLoaded.isCompleted && state.hasLoaded) {
            artistsLoaded.complete(state);
          }
          if (!artistsLoaded.isCompleted && state.initialError != null) {
            artistsLoaded.completeError(state.initialError!);
          }
        },
        fireImmediately: true,
      );
      addTearDown(authorsSubscription.close);
      final authors = await artistsLoaded.future;
      final repository = container.read(artworkRepositoryProvider);
      final bookmark = await repository.getBookmarkDetail('100000001');
      final tags = await repository.fetchBookmarkTags(
        BookmarkTagsQuery(
          userId: '200000001',
          visibility: BookmarkVisibility.private,
        ),
      );

      expect(works.items.single.id, '100000001');
      expect(detail.artwork.id, works.items.single.id);
      expect(related.items, isEmpty);
      expect(latest.items.single.id, works.items.single.id);
      expect(topics.single.name, '合成主题');
      expect(artist.artist.id, '200000001');
      expect(artist.artist.name, '合成作者');
      expect(artist.description, '合成作者简介');
      expect(artist.illustrationCount, 1);
      expect(artist.mangaCount, 0);
      expect(authors.items.single.artist.id, artist.artist.id);
      expect(authors.items.single.artworks.single.id, works.items.single.id);
      expect(authors.nextCursor, isNull);
      expect(bookmark.isBookmarked, isTrue);
      expect(bookmark.visibility, BookmarkVisibility.private);
      expect(bookmark.tags, ['合成收藏']);
      expect(bookmark.suggestedTags, contains('合成候选'));
      expect(tags.items.single.name, '合成收藏');
      expect(tags.items.single.count, 1);
      expect(tags.nextCursor, isNull);
      expect(
        container.read(artistFollowProvider('200000001')).isFollowed,
        isFalse,
      );
      expect(adapter.parameters['/v1/user/detail'], {'user_id': '200000001'});
      expect(adapter.parameters['/v1/user/recommended'], isEmpty);
      expect(adapter.paths, [
        '/v1/illust/recommended',
        '/v1/illust/detail',
        '/v2/illust/related',
        '/v1/illust/new',
        '/v1/trending-tags/illust',
        '/v1/user/detail',
        '/v1/user/recommended',
        '/v2/illust/bookmark/detail',
        '/v1/user/bookmark-tags/illust',
      ]);
    },
  );
}

final class _SignedInAccount extends AuthController {
  @override
  AuthState build() => const AuthState(
    phase: AuthPhase.signedIn,
    accountScope: 'synthetic-account',
    accountEpoch: 1,
    userId: '200000001',
  );
}

final class _BookmarkAdapter implements HttpClientAdapter {
  final paths = <String>[];
  final forms = <Map<String, String>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    if (options.method == 'POST') {
      final bytes = <int>[];
      await for (final chunk in requestStream!) {
        bytes.addAll(chunk);
      }
      forms.add(Uri.splitQueryString(utf8.decode(bytes)));
      return ResponseBody.fromString('{}', 200);
    }
    expect(options.uri.path, '/v1/illust/detail');
    return ResponseBody.fromString(
      jsonEncode({
        'illust': {
          'id': 100000001,
          'title': '合成收藏',
          'is_bookmarked': false,
          'total_bookmarks': 6,
        },
      }),
      200,
    );
  }

  @override
  void close({bool force = false}) {}
}

final class _SyntheticSessions implements ApiSessionSource {
  @override
  final current = ApiSession(
    accountScope: 'synthetic-account',
    accountEpoch: 1,
    accessToken: 'synthetic-access-token',
  );
}

final class _SyntheticAdapter implements HttpClientAdapter {
  final paths = <String>[];
  final parameters = <String, Map<String, String>>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    parameters[options.uri.path] = options.uri.queryParameters;
    const artwork = {'id': 100000001, 'title': '合成作品'};
    const artist = {
      'id': 200000001,
      'name': '合成作者',
      'comment': '合成作者简介',
      'is_followed': false,
    };
    final data = switch (options.uri.path) {
      '/v1/illust/recommended' => {
        'illusts': [artwork],
      },
      '/v1/illust/detail' => {'illust': artwork},
      '/v2/illust/related' => {'illusts': []},
      '/v1/illust/new' => {
        'illusts': [artwork],
      },
      '/v1/trending-tags/illust' => {
        'trend_tags': [
          {'tag': '合成主题', 'illust': artwork},
        ],
      },
      '/v1/user/detail' => {
        'user': artist,
        'profile': {'total_illusts': 1, 'total_manga': 0},
      },
      '/v1/user/recommended' => {
        'user_previews': [
          {
            'user': artist,
            'illusts': [artwork],
          },
        ],
        'next_url': null,
      },
      '/v2/illust/bookmark/detail' => {
        'bookmark_detail': {
          'is_bookmarked': true,
          'restrict': 'private',
          'tags': [
            {'name': '合成收藏', 'is_registered': true},
            {'name': '合成候选', 'is_registered': false},
          ],
        },
      },
      '/v1/user/bookmark-tags/illust' => {
        'bookmark_tags': [
          {'name': '合成收藏', 'count': 1},
        ],
        'next_url': null,
      },
      _ => throw StateError('Unexpected synthetic endpoint.'),
    };
    return ResponseBody.fromString(jsonEncode(data), 200);
  }

  @override
  void close({bool force = false}) {}
}

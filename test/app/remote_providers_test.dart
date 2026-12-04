import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';

void main() {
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

      expect(works.items.single.id, '100000001');
      expect(detail.artwork.id, works.items.single.id);
      expect(related.items, isEmpty);
      expect(latest.items.single.id, works.items.single.id);
      expect(topics.single.name, '合成主题');
      expect(adapter.paths, [
        '/v1/illust/recommended',
        '/v1/illust/detail',
        '/v2/illust/related',
        '/v1/illust/new',
        '/v1/trending-tags/illust',
      ]);
    },
  );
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

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    const artwork = {'id': 100000001, 'title': '合成作品'};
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
      _ => throw StateError('Unexpected synthetic endpoint.'),
    };
    return ResponseBody.fromString(jsonEncode(data), 200);
  }

  @override
  void close({bool force = false}) {}
}

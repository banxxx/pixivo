import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/core/network/api_retry_policy.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';

import '../support/auth_fakes.dart';
import '../support/memory_image_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemorySessionStore store;
  late SyntheticAuthRepository authRepository;
  late _Adapter adapter;
  late ProviderContainer container;
  late List<Future<void>> cacheClosures;
  const query = FeedQuery.recommended();

  setUp(() {
    store = MemorySessionStore(value: _record());
    authRepository = SyntheticAuthRepository(
      authorizationResult: _record(accountId: 'synthetic-second-account'),
      onRefresh: (record, _) async => _record(
        accountId: record.accountId,
        accessToken: 'synthetic-rotated',
        refreshToken: 'synthetic-refresh-rotated',
      ),
    );
    adapter = _Adapter();
    cacheClosures = [];
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        sessionStoreProvider.overrideWithValue(store),
        authSessionManagerOverride,
        authenticatedApiSessionOverride,
        authenticatedArtworkScopeOverride,
        remoteArtworkRepositoryOverride,
        pixivApiClientProvider.overrideWith((ref) {
          final client = PixivApiClient(
            sessions: ref.watch(apiSessionSourceProvider),
            adapter: adapter,
            baseUri: Uri.https('api.example.invalid'),
            retryPolicy: ApiRetryPolicy(maxRetries: 0),
          );
          ref.onDispose(client.close);
          return client;
        }),
        imageCacheServiceProvider.overrideWith((ref) {
          final scope = ref.watch(artworkAccountScopeProvider);
          final service = ImageCacheService(
            accountScope: scope.accountScope,
            accountEpoch: scope.accountEpoch,
            repository: MemoryImageCacheRepository(),
            fileSystem: MemoryImageFileSystem(),
            fileService: PixivImageFileService(adapter: _Adapter()),
          );
          ref.onDispose(() => cacheClosures.add(service.dispose()));
          return service;
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await Future.wait(cacheClosures);
    });
  });

  test(
    'the authenticated composition waits for restoration before loading',
    () async {
      final reading = Completer<void>();
      final restored = Completer<SessionRecord?>();
      store.onRead = () {
        reading.complete();
        return restored.future;
      };
      final loaded = _awaitFeed(container, query, (state) => state.hasLoaded);
      await reading.future;
      expect(container.read(authStateProvider).phase, AuthPhase.initializing);
      expect(adapter.requests, isEmpty);
      restored.complete(_record());

      final first = await loaded;
      final manager = container.read(authSessionManagerProvider)!;
      expect(first.items.single.id, '100000001');
      expect(container.read(authStateProvider).phase, AuthPhase.signedIn);
      expect(container.read(apiSessionSourceProvider), same(manager));
      expect(store.readCount, 1);
      expect(adapter.requests, hasLength(1));
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer synthetic-access',
      );
    },
  );

  test(
    'refresh preserves the feed, bookmark state, scope and image cache',
    () async {
      final feed = container.listen(artworkFeedProvider(query), (_, _) {});
      addTearDown(feed.close);
      final first = await _awaitFeed(
        container,
        query,
        (state) => state.hasLoaded,
      );
      final manager = container.read(authSessionManagerProvider)!;
      final scope = container.read(artworkAccountScopeProvider);
      final imageCache = container.listen(imageCacheServiceProvider, (_, _) {});
      addTearDown(imageCache.close);
      final cache = container.read(imageCacheServiceProvider)!;
      final cursor = first.nextCursor;
      final session = manager.current!;
      final bookmarks = container.read(bookmarkControllerProvider.notifier);
      bookmarks.acceptSnapshot(
        first.items.single.withBookmark(true),
        requestRevision: bookmarks.snapshotRevision,
      );
      final refreshing = Completer<void>();
      final rotated = Completer<SessionRecord>();
      authRepository.onRefresh = (record, _) {
        refreshing.complete();
        return rotated.future;
      };

      final rotation = manager.refresh(session, rejectedRevision: 0);
      await refreshing.future;
      await container.pump();
      expect(container.read(authStateProvider).phase, AuthPhase.refreshing);
      expect(container.read(artworkAccountScopeProvider), same(scope));
      expect(container.read(imageCacheServiceProvider), same(cache));
      expect(
        container.read(artworkFeedProvider(query)).nextCursor,
        same(cursor),
      );
      expect(
        container.read(bookmarkProvider('100000001')).isBookmarked,
        isTrue,
      );
      expect(adapter.requests, hasLength(1));

      rotated.complete(_record(accessToken: 'synthetic-rotated'));
      await rotation;
      await container.pump();
      expect(container.read(authStateProvider).phase, AuthPhase.signedIn);
      expect(container.read(artworkAccountScopeProvider), same(scope));
      expect(container.read(imageCacheServiceProvider), same(cache));
      expect(cache.isClosed, isFalse);
      expect(manager.current, same(session));
      expect(
        container.read(bookmarkProvider('100000001')).isBookmarked,
        isTrue,
      );
      expect(adapter.requests, hasLength(1));

      await container.read(artworkFeedProvider(query).notifier).loadMore();
      final appended = container.read(artworkFeedProvider(query));
      expect(appended.items.map((artwork) => artwork.id), [
        '100000001',
        '100000002',
      ]);
      expect(appended.nextCursor, isNull);
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.uri.queryParameters, {'offset': '4'});
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer synthetic-rotated',
      );
    },
  );

  test('concurrent API rejections rotate one durable session without clearing the feed', () async {
    final visibleItems = <List<String>>[];
    var trackItems = false;
    final feed = container.listen(artworkFeedProvider(query), (_, state) {
      if (trackItems) {
        visibleItems.add(state.items.map((artwork) => artwork.id).toList());
      }
    });
    addTearDown(feed.close);
    await _awaitFeed(container, query, (state) => state.hasLoaded);
    final manager = container.read(authSessionManagerProvider)!;
    final session = manager.current!;
    final scope = container.read(artworkAccountScopeProvider);
    final oldRequestsStarted = Completer<void>();
    final refreshStarted = Completer<void>();
    final refreshed = Completer<SessionRecord>();
    var rejectedRequests = 0;
    trackItems = true;
    adapter.respond = (request) async {
      if (request.headers['Authorization'] == 'Bearer synthetic-access') {
        rejectedRequests++;
        if (rejectedRequests == 2) oldRequestsStarted.complete();
        await oldRequestsStarted.future;
        return ResponseBody.fromString('{}', 401);
      }
      return _response(
        request.uri.path == '/v1/illust/detail'
            ? {'illust': _artwork('100000001', title: '续期后的详情')}
            : {
                'illusts': [_artwork('100000002')],
                'next_url': null,
              },
      );
    };
    authRepository.onRefresh = (_, _) {
      refreshStarted.complete();
      return refreshed.future;
    };

    final append = container
        .read(artworkFeedProvider(query).notifier)
        .loadMore();
    final detailSubscription = container.listen(
      artworkProvider('100000001'),
      (_, _) {},
    );
    addTearDown(detailSubscription.close);
    final detail = container.read(artworkProvider('100000001').future);
    await oldRequestsStarted.future;
    await refreshStarted.future;
    await container.pump();
    expect(authRepository.refreshCount, 1);
    expect(container.read(authStateProvider).phase, AuthPhase.refreshing);
    expect(container.read(artworkAccountScopeProvider), same(scope));
    expect(
      container.read(artworkFeedProvider(query)).items.single.id,
      '100000001',
    );
    expect(store.writes, isEmpty);

    final rotated = _record(
      accessToken: 'synthetic-rotated',
      refreshToken: 'synthetic-refresh-rotated',
    );
    refreshed.complete(rotated);
    await append;
    expect((await detail).artwork.title, '续期后的详情');
    await container.pump();
    expect(authRepository.refreshCount, 1);
    expect(store.writes.single, same(rotated));
    expect(store.value, same(rotated));
    expect(store.value!.accessToken, 'synthetic-rotated');
    expect(store.value!.refreshToken, 'synthetic-refresh-rotated');
    expect(store.value!.expiresAt, DateTime.utc(2030));
    expect(manager.current, same(session));
    expect(session.credentialRevision, 1);
    expect(container.read(artworkAccountScopeProvider), same(scope));
    expect(container.read(authStateProvider).phase, AuthPhase.signedIn);
    expect(
      container
          .read(artworkFeedProvider(query))
          .items
          .map((artwork) => artwork.id),
      ['100000001', '100000002'],
    );
    expect(visibleItems, isNotEmpty);
    expect(visibleItems.every((items) => items.contains('100000001')), isTrue);
    expect(adapter.requests, hasLength(5));
    expect(
      adapter.requests.where(
        (request) =>
            request.headers['Authorization'] == 'Bearer synthetic-rotated',
      ),
      hasLength(2),
    );
  });

  test(
    'logout and a new login discard old details, pages and cache scope',
    () async {
      final feed = container.listen(artworkFeedProvider(query), (_, _) {});
      addTearDown(feed.close);
      final initial = await _awaitFeed(
        container,
        query,
        (state) => state.hasLoaded,
      );
      final oldCursor = initial.nextCursor;
      final manager = container.read(authSessionManagerProvider)!;
      final oldSession = manager.current!;
      final oldScope = container.read(artworkAccountScopeProvider);
      final imageCache = container.listen(imageCacheServiceProvider, (_, _) {});
      addTearDown(imageCache.close);
      final oldCache = container.read(imageCacheServiceProvider)!;
      final bookmarks = container.read(bookmarkControllerProvider.notifier);
      bookmarks.acceptSnapshot(
        initial.items.single.withBookmark(true),
        requestRevision: bookmarks.snapshotRevision,
      );

      final appendStarted = Completer<void>();
      final detailStarted = Completer<void>();
      final lateAppend = Completer<ResponseBody>();
      final lateDetail = Completer<ResponseBody>();
      adapter.respond = (request) {
        final old =
            request.headers['Authorization'] == 'Bearer synthetic-access';
        if (old && request.uri.queryParameters['offset'] == '4') {
          appendStarted.complete();
          return lateAppend.future;
        }
        if (old && request.uri.path == '/v1/illust/detail') {
          detailStarted.complete();
          return lateDetail.future;
        }
        return _response(
          request.uri.path == '/v1/illust/detail'
              ? {'illust': _artwork('100000001', title: '新账号详情')}
              : {
                  'illusts': [_artwork('200000001')],
                  'next_url': null,
                },
        );
      };
      final pendingAppend = container
          .read(artworkFeedProvider(query).notifier)
          .loadMore();
      final detail = container.listen(artworkProvider('100000001'), (_, _) {});
      addTearDown(detail.close);
      await Future.wait([appendStarted.future, detailStarted.future]);

      await container.read(authStateProvider.notifier).signOut();
      await pendingAppend;
      await container.pump();
      final loggedOutScope = container.read(artworkAccountScopeProvider);
      expect(manager.current, isNull);
      expect(oldSession.cancellation.isCancelled, isTrue);
      expect(loggedOutScope, isNot(oldScope));
      expect(
        container.read(bookmarkProvider('100000001')).isBookmarked,
        isNull,
      );
      expect(container.read(artworkFeedProvider(query)).items, isEmpty);
      expect(oldCache.isClosed, isTrue);
      expect(container.read(imageCacheServiceProvider), isNot(same(oldCache)));

      authRepository.authorizationResult = _record(
        accountId: 'synthetic-second-account',
        accessToken: 'synthetic-second-access',
      );
      await container.read(authStateProvider.notifier).signIn();
      final newFeed = await _awaitFeed(
        container,
        query,
        (state) => state.hasLoaded,
      );
      final newDetail = await container.read(
        artworkProvider('100000001').future,
      );
      final newScope = container.read(artworkAccountScopeProvider);
      expect(newScope.accountEpoch, greaterThan(oldScope.accountEpoch));
      expect(newScope.accountScope, isNot(oldScope.accountScope));
      expect(newFeed.items.single.id, '200000001');
      expect(newDetail.artwork.title, '新账号详情');
      expect(
        container.read(bookmarkProvider('100000001')).isBookmarked,
        isNull,
      );

      lateAppend.complete(
        _response({
          'illusts': [_artwork('100000099')],
          'next_url': null,
        }),
      );
      lateDetail.complete(
        _response({'illust': _artwork('100000001', title: '旧账号迟到详情')}),
      );
      await container.pump();
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(artworkFeedProvider(query)).items.single.id,
        '200000001',
      );
      expect(
        container.read(artworkProvider('100000001')).requireValue.artwork.title,
        '新账号详情',
      );
      await expectLater(
        container
            .read(artworkRepositoryProvider)
            .fetchFeed(query, cursor: oldCursor),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.kind,
            'kind',
            AppFailureKind.invalidData,
          ),
        ),
      );
    },
  );

  test('switching stored accounts cancels old API reads and resets bookmark and image state', () async {
    store.accounts = store.accounts.put(
      StoredAccount(
        id: 'synthetic-B',
        session: _record(
          accountId: 'synthetic-B',
          accessToken: 'synthetic-B-access',
        ),
      ),
    );
    final feed = container.listen(artworkFeedProvider(query), (_, _) {});
    addTearDown(feed.close);
    final initial = await _awaitFeed(
      container,
      query,
      (state) => state.hasLoaded,
    );
    final manager = container.read(authSessionManagerProvider)!;
    final oldSession = manager.current!;
    final cacheListener = container.listen(
      imageCacheServiceProvider,
      (_, _) {},
    );
    addTearDown(cacheListener.close);
    final oldCache = container.read(imageCacheServiceProvider)!;
    final controller = container.read(bookmarkControllerProvider.notifier);
    controller.acceptSnapshot(
      initial.items.single.withBookmark(true),
      requestRevision: controller.snapshotRevision,
    );
    final started = Completer<void>();
    final late = Completer<ResponseBody>();
    adapter.respond = (request) {
      if (request.headers['Authorization'] == 'Bearer synthetic-access') {
        started.complete();
        return late.future;
      }
      return _response({
        'illusts': [_artwork('200000001')],
        'next_url': null,
      });
    };
    final pending = container
        .read(artworkFeedProvider(query).notifier)
        .loadMore();
    await started.future;
    await manager.switchAccount('synthetic-B');
    final second = await _awaitFeed(
      container,
      query,
      (state) => state.hasLoaded,
    );
    await pending;
    expect(oldSession.cancellation.isCancelled, isTrue);
    expect(second.items.single.id, '200000001');
    expect(oldCache.isClosed, isTrue);
    expect(container.read(bookmarkProvider('100000001')).isBookmarked, isNull);
    late.complete(
      _response({
        'illusts': [_artwork('100000099')],
        'next_url': null,
      }),
    );
    await container.pump();
    expect(
      container.read(artworkFeedProvider(query)).items.single.id,
      '200000001',
    );
    expect(store.accounts.account('synthetic-account')!.session, isNotNull);
    await expectLater(
      container
          .read(artworkRepositoryProvider)
          .fetchFeed(query, cursor: initial.nextCursor),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          AppFailureKind.invalidData,
        ),
      ),
    );
  });
}

SessionRecord _record({
  String accountId = 'synthetic-account',
  String accessToken = 'synthetic-access',
  String refreshToken = 'synthetic-refresh',
}) => syntheticSessionRecord(
  accountId: accountId,
  accessToken: accessToken,
  refreshToken: refreshToken,
  expiresAt: DateTime.utc(2030),
);

Future<ArtworkFeedState> _awaitFeed(
  ProviderContainer container,
  FeedQuery query,
  bool Function(ArtworkFeedState) ready,
) async {
  final completed = Completer<ArtworkFeedState>();
  final subscription = container.listen(artworkFeedProvider(query), (_, state) {
    if (!completed.isCompleted && ready(state)) completed.complete(state);
    if (!completed.isCompleted && state.initialError != null) {
      completed.completeError(state.initialError!);
    }
  }, fireImmediately: true);
  try {
    return await completed.future.timeout(const Duration(seconds: 5));
  } finally {
    subscription.close();
  }
}

Map<String, Object?> _artwork(String id, {String title = '合成作品'}) => {
  'id': id,
  'title': title,
};

ResponseBody _response(Map<String, Object?> data) => ResponseBody.fromString(
  jsonEncode(data),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions)? respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final handler = respond;
    if (handler != null) return handler(options);
    final append = options.uri.queryParameters['offset'] == '4';
    return _response({
      'illusts': [_artwork(append ? '100000002' : '100000001')],
      'next_url': append
          ? null
          : 'https://api.example.invalid/v1/illust/recommended?offset=4',
    });
  }

  @override
  void close({bool force = false}) {}
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  const query = FeedQuery.recommended();
  const firstCursor = _Cursor('first');
  const secondCursor = _Cursor('second');
  late _ControlledRepository repository;
  late ProviderContainer container;
  late ProviderSubscription<ArtworkFeedState> subscription;

  setUp(() {
    repository = _ControlledRepository();
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
      ],
    );
    subscription = container.listen(artworkFeedProvider(query), (_, _) {});
    addTearDown(container.dispose);
  });

  ArtworkFeedState state() => container.read(artworkFeedProvider(query));
  ArtworkFeedController controller() =>
      container.read(artworkFeedProvider(query).notifier);

  Future<void> completeFirst({
    List<Artwork>? items,
    PageCursor? cursor = firstCursor,
  }) async {
    await _settle(container);
    repository.requests.last.succeed(items ?? [_artwork('a')], cursor: cursor);
    await _settle(container);
  }

  test(
    'deduplicates the initial page while preserving first snapshots and order',
    () async {
      expect(state().isInitialLoading, isTrue);
      expect(state().hasLoaded, isFalse);
      final first = _artwork('a', title: 'first');
      await completeFirst(
        items: [
          first,
          _artwork('b'),
          _artwork('a', title: 'later duplicate'),
        ],
      );

      expect(_ids(state()), ['a', 'b']);
      expect(state().items.first, same(first));
      expect(state().hasLoaded, isTrue);
      expect(state().isInitialLoading, isFalse);
      expect(state().canAutoLoadMore, isTrue);
      expect(() => state().items.add(_artwork('c')), throwsUnsupportedError);
      expect(repository.requests.single.cursor, isNull);
    },
  );

  test(
    'appends new IDs in server order without replacing existing snapshots',
    () async {
      final initial = _artwork('a', title: 'initial');
      await completeFirst(items: [initial, _artwork('b')]);
      final pending = controller().loadMore();
      expect(state().isLoadingMore, isTrue);
      expect(_ids(state()), ['a', 'b']);
      repository.requests.last.succeed([
        _artwork('b', title: 'duplicate'),
        _artwork('c'),
        _artwork('a', title: 'duplicate'),
        _artwork('d'),
        _artwork('c', title: 'duplicate'),
      ]);
      await pending;

      expect(_ids(state()), ['a', 'b', 'c', 'd']);
      expect(state().items.first, same(initial));
      expect(state().nextCursor, isNull);
      expect(state().canLoadMore, isFalse);
      await controller().loadMore();
      expect(repository.requests, hasLength(2));
    },
  );

  test('offline first page carries its time and waits for a fresh pagination cursor', () async {
    final savedAt = DateTime.utc(2026, 12, 4);
    await _settle(container);
    repository.requests.single.succeed([
      _artwork('offline').withBookmark(true),
    ], snapshotSavedAt: savedAt);
    await _settle(container);
    expect(_ids(state()), ['offline']);
    expect(state().snapshotSavedAt, savedAt);
    expect(state().canLoadMore, isFalse);
    expect(container.read(bookmarkProvider('offline')).hasSnapshot, isFalse);
    final refresh = controller().refresh();
    expect(state().snapshotSavedAt, savedAt);
    repository.requests.last.succeed([_artwork('online')], cursor: firstCursor);
    await refresh;
    expect(_ids(state()), ['online']);
    expect(state().snapshotSavedAt, isNull);
    expect(state().canLoadMore, isTrue);
  });

  test(
    'offline refresh retains all existing pages and suspends appending',
    () async {
      await completeFirst(items: [_artwork('first')]);
      final append = controller().loadMore();
      repository.requests.last.succeed([
        _artwork('second'),
      ], cursor: secondCursor);
      await append;
      final savedAt = DateTime.utc(2026, 12, 4);
      final refresh = controller().refresh();
      repository.requests.last.succeed([
        _artwork('first'),
      ], snapshotSavedAt: savedAt);
      await refresh;
      expect(_ids(state()), ['first', 'second']);
      expect(state().snapshotSavedAt, savedAt);
      expect(state().nextCursor, isNull);
      expect(state().canLoadMore, isFalse);
      final failed = controller().refresh();
      repository.requests.last.fail(const AppFailure(AppFailureKind.network));
      await failed;
      expect(state().snapshotSavedAt, savedAt);
      expect(_ids(state()), ['first', 'second']);
    },
  );

  test('coalesces repeated load-more triggers into one request', () async {
    await completeFirst();
    final first = controller().loadMore(automatic: true);
    final second = controller().loadMore(automatic: true);
    final third = controller().loadMore();
    expect(repository.requests, hasLength(2));
    expect(second, same(first));
    expect(third, same(first));
    repository.requests.last.succeed([_artwork('b')]);
    await Future.wait([first, second, third]);
    expect(_ids(state()), ['a', 'b']);
    expect(state().isLoadingMore, isFalse);
  });

  test('does not append while the initial page is pending', () async {
    await _settle(container);
    final pending = controller().loadMore();
    expect(repository.requests, hasLength(1));
    repository.requests.single.succeed([_artwork('a')]);
    await pending;
    expect(_ids(state()), ['a']);
  });

  test(
    'classifies initial errors and explicitly retries the first page',
    () async {
      await _settle(container);
      repository.requests.single.fail(const AppFailure(AppFailureKind.network));
      await _settle(container);
      expect(state().initialError?.kind, AppFailureKind.network);
      expect(state().refreshError, isNull);
      expect(state().hasLoaded, isFalse);
      expect(state().isInitialLoading, isFalse);

      final pending = controller().refresh();
      expect(state().initialError, isNull);
      expect(state().isInitialLoading, isTrue);
      repository.requests.last.succeed([_artwork('recovered')]);
      await pending;
      expect(_ids(state()), ['recovered']);
      expect(state().hasLoaded, isTrue);
    },
  );

  test('an empty successful feed remains loaded when refresh fails', () async {
    await completeFirst(items: [], cursor: null);
    expect(state().hasLoaded, isTrue);
    final pending = controller().refresh();
    expect(state().isRefreshing, isTrue);
    expect(state().isInitialLoading, isFalse);
    repository.requests.last.fail(const AppFailure(AppFailureKind.timeout));
    await pending;

    expect(state().hasLoaded, isTrue);
    expect(state().items, isEmpty);
    expect(state().initialError, isNull);
    expect(state().refreshError?.kind, AppFailureKind.timeout);
    expect(state().isRefreshing, isFalse);
  });

  test(
    'refresh keeps previous content while pending and atomically replaces it',
    () async {
      await completeFirst(items: [_artwork('a'), _artwork('b')]);
      final pending = controller().refresh();
      expect(_ids(state()), ['a', 'b']);
      expect(state().nextCursor, firstCursor);
      expect(state().isRefreshing, isTrue);
      expect(state().canLoadMore, isFalse);
      expect(repository.requests.last.cursor, isNull);
      repository.requests.last.succeed([
        _artwork('fresh'),
      ], cursor: secondCursor);
      await pending;

      expect(_ids(state()), ['fresh']);
      expect(state().nextCursor, secondCursor);
      expect(state().isRefreshing, isFalse);
      expect(state().refreshError, isNull);
    },
  );

  test(
    'refresh failure retains prior content and cursor for recovery',
    () async {
      await completeFirst();
      final pending = controller().refresh();
      repository.requests.last.fail(
        const AppFailure(AppFailureKind.serviceUnavailable),
      );
      await pending;

      expect(_ids(state()), ['a']);
      expect(state().nextCursor, firstCursor);
      expect(state().refreshError?.kind, AppFailureKind.serviceUnavailable);
      expect(state().canAutoLoadMore, isFalse);
      final retry = controller().refresh();
      repository.requests.last.succeed([_artwork('fresh')]);
      await retry;
      expect(state().refreshError, isNull);
      expect(_ids(state()), ['fresh']);
    },
  );

  test(
    'append failure retains its cursor and retries only on explicit action',
    () async {
      await completeFirst();
      final pending = controller().loadMore();
      repository.requests.last.fail(const AppFailure(AppFailureKind.network));
      await pending;
      expect(_ids(state()), ['a']);
      expect(state().nextCursor, firstCursor);
      expect(state().loadMoreError?.kind, AppFailureKind.network);
      expect(state().initialError, isNull);
      expect(state().canAutoLoadMore, isFalse);

      await controller().loadMore(automatic: true);
      expect(repository.requests, hasLength(2));
      final retry = controller().loadMore();
      expect(repository.requests.last.cursor, firstCursor);
      repository.requests.last.succeed([_artwork('b')], cursor: secondCursor);
      await retry;
      expect(_ids(state()), ['a', 'b']);
      expect(state().loadMoreError, isNull);
      expect(state().canAutoLoadMore, isTrue);
    },
  );

  for (final staleFailure in [false, true]) {
    test(
      'refresh rejects stale append ${staleFailure ? 'failure' : 'success'} and cleanup',
      () async {
        await completeFirst();
        final append = controller().loadMore();
        final oldRequest = repository.requests.last;
        final refresh = controller().refresh();
        final refreshRequest = repository.requests.last;
        expect(oldRequest.cancellation.isCancelled, isTrue);
        await append;
        if (staleFailure) {
          oldRequest.fail(const AppFailure(AppFailureKind.network));
        } else {
          oldRequest.succeed([_artwork('stale')], cursor: secondCursor);
        }
        await _settle(container);

        expect(_ids(state()), ['a']);
        expect(state().isRefreshing, isTrue);
        expect(state().isLoadingMore, isFalse);
        expect(state().loadMoreError, isNull);
        expect(state().refreshError, isNull);
        expect(refreshRequest.cancellation.isCancelled, isFalse);
        refreshRequest.succeed([_artwork('fresh')], cursor: secondCursor);
        await refresh;
        expect(_ids(state()), ['fresh']);
        expect(state().nextCursor, secondCursor);
      },
    );
  }

  test(
    'newer initial refresh wins even when the old initial result arrives last',
    () async {
      await _settle(container);
      final oldRequest = repository.requests.single;
      final refresh = controller().refresh();
      repository.requests.last.succeed([_artwork('new')]);
      await refresh;
      oldRequest.succeed([_artwork('old')], cursor: firstCursor);
      await _settle(container);

      expect(oldRequest.cancellation.isCancelled, isTrue);
      expect(_ids(state()), ['new']);
      expect(state().nextCursor, isNull);
      expect(state().isInitialLoading, isFalse);
    },
  );

  test('cancellation restores idle state without showing a failure', () async {
    await completeFirst();
    final pending = controller().loadMore();
    repository.requests.last.fail(const RequestCancelled());
    await pending;
    expect(_ids(state()), ['a']);
    expect(state().nextCursor, firstCursor);
    expect(state().isLoadingMore, isFalse);
    expect(state().loadMoreError, isNull);
    expect(state().refreshError, isNull);
  });

  test(
    'empty initial page with a cursor requires manual continuation',
    () async {
      await completeFirst(items: []);
      expect(state().hasLoaded, isTrue);
      expect(state().requiresManualLoad, isTrue);
      expect(state().canLoadMore, isTrue);
      await controller().loadMore(automatic: true);
      expect(repository.requests, hasLength(1));

      final pending = controller().loadMore();
      repository.requests.last.succeed([_artwork('found')]);
      await pending;
      expect(_ids(state()), ['found']);
      expect(state().requiresManualLoad, isFalse);
    },
  );

  for (final emptyPage in [true, false]) {
    test(
      '${emptyPage ? 'empty' : 'duplicate-only'} appended page pauses automatic paging',
      () async {
        await completeFirst();
        final pending = controller().loadMore(automatic: true);
        repository.requests.last.succeed(
          emptyPage ? [] : [_artwork('a', title: 'duplicate')],
          cursor: secondCursor,
        );
        await pending;
        expect(_ids(state()), ['a']);
        expect(state().nextCursor, secondCursor);
        expect(state().requiresManualLoad, isTrue);
        expect(state().canAutoLoadMore, isFalse);
        await controller().loadMore(automatic: true);
        expect(repository.requests, hasLength(2));

        final manual = controller().loadMore();
        expect(repository.requests.last.cursor, secondCursor);
        repository.requests.last.succeed([
          _artwork('b'),
        ], cursor: const _Cursor('third'));
        await manual;
        expect(_ids(state()), ['a', 'b']);
        expect(state().requiresManualLoad, isFalse);
        expect(state().canAutoLoadMore, isTrue);
      },
    );
  }

  test(
    'related pages exclude the current work before testing visible progress',
    () async {
      final relatedQuery = FeedQuery.related('current');
      final relatedProvider = artworkFeedProvider(relatedQuery);
      final relatedSubscription = container.listen(relatedProvider, (_, _) {});
      addTearDown(relatedSubscription.close);
      await _settle(container);
      final relatedRequest = repository.requests.singleWhere(
        (request) => request.query == relatedQuery,
      );
      relatedRequest.succeed([_artwork('current')], cursor: firstCursor);
      await _settle(container);
      final relatedState = container.read(relatedProvider);
      expect(relatedState.items, isEmpty);
      expect(relatedState.requiresManualLoad, isTrue);
      expect(relatedState.canAutoLoadMore, isFalse);
      await container.read(relatedProvider.notifier).loadMore(automatic: true);
      expect(
        repository.requests.where((request) => request.query == relatedQuery),
        hasLength(1),
      );
    },
  );

  test(
    'a repeated cursor stops paging and refresh recovers from the first page',
    () async {
      await completeFirst();
      final pending = controller().loadMore();
      repository.requests.last.succeed([
        _artwork('b'),
      ], cursor: const _Cursor('first'));
      await pending;
      expect(_ids(state()), ['a', 'b']);
      expect(state().cursorLoopDetected, isTrue);
      expect(state().loadMoreError?.kind, AppFailureKind.invalidData);
      expect(state().canLoadMore, isFalse);
      await controller().loadMore();
      expect(repository.requests, hasLength(2));

      final refresh = controller().refresh();
      repository.requests.last.succeed([
        _artwork('fresh'),
      ], cursor: firstCursor);
      await refresh;
      expect(state().cursorLoopDetected, isFalse);
      expect(state().loadMoreError, isNull);
      expect(state().canAutoLoadMore, isTrue);
    },
  );

  test('detects cursor cycles spanning multiple successful pages', () async {
    await completeFirst();
    final firstAppend = controller().loadMore();
    repository.requests.last.succeed([_artwork('b')], cursor: secondCursor);
    await firstAppend;
    final secondAppend = controller().loadMore();
    repository.requests.last.succeed([
      _artwork('c'),
    ], cursor: const _Cursor('first'));
    await secondAppend;
    expect(_ids(state()), ['a', 'b', 'c']);
    expect(state().cursorLoopDetected, isTrue);
    await controller().loadMore(automatic: true);
    expect(repository.requests, hasLength(3));
  });

  test('equivalent queries share one controller and keep distinct queries independent', () async {
    final firstQuery = FeedQuery.search(word: '合成 A');
    final equalQuery = FeedQuery.search(word: '合成 A');
    final differentQuery = FeedQuery.search(word: '合成 B');
    final firstSubscription = container.listen(
      artworkFeedProvider(firstQuery),
      (_, _) {},
    );
    final equalSubscription = container.listen(
      artworkFeedProvider(equalQuery),
      (_, _) {},
    );
    final otherSubscription = container.listen(
      artworkFeedProvider(differentQuery),
      (_, _) {},
    );
    addTearDown(firstSubscription.close);
    addTearDown(equalSubscription.close);
    addTearDown(otherSubscription.close);
    await _settle(container);

    expect(
      container.read(artworkFeedProvider(firstQuery).notifier),
      same(container.read(artworkFeedProvider(equalQuery).notifier)),
    );
    expect(
      repository.requests.where((request) => request.query == firstQuery),
      hasLength(1),
    );
    repository.requests
        .singleWhere((request) => request.query == differentQuery)
        .succeed([_artwork('b')]);
    repository.requests
        .singleWhere((request) => request.query == firstQuery)
        .succeed([_artwork('a')]);
    await _settle(container);
    expect(_ids(container.read(artworkFeedProvider(firstQuery))), ['a']);
    expect(_ids(container.read(artworkFeedProvider(differentQuery))), ['b']);
  });

  test('switching a search subscription cancels the old query and ignores its late result', () async {
    final queryA = FeedQuery.search(word: '合成 A');
    final queryB = FeedQuery.search(word: '合成 B');
    final firstSubscription = container.listen(
      artworkFeedProvider(queryA),
      (_, _) {},
    );
    await _settle(container);
    final requestA = repository.requests.singleWhere(
      (request) => request.query == queryA,
    );
    firstSubscription.close();
    final secondSubscription = container.listen(
      artworkFeedProvider(queryB),
      (_, _) {},
    );
    addTearDown(secondSubscription.close);
    await _settle(container);
    expect(requestA.cancellation.isCancelled, isTrue);
    final requestB = repository.requests.singleWhere(
      (request) => request.query == queryB,
    );
    requestB.succeed([_artwork('b')]);
    await _settle(container);
    requestA.succeed([_artwork('a')]);
    await _settle(container);
    expect(_ids(container.read(artworkFeedProvider(queryB))), ['b']);
  });

  test('account generation changes clear previous content and reject old completion', () async {
    await completeFirst();
    final append = controller().loadMore();
    final oldRequest = repository.requests.last;
    container.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repository),
      artworkAccountScopeProvider.overrideWithValue(_scope(2)),
    ]);
    await _settle(container);
    await append;
    expect(oldRequest.cancellation.isCancelled, isTrue);
    expect(state().items, isEmpty);
    expect(state().isInitialLoading, isTrue);
    final newRequest = repository.requests.last;
    expect(newRequest.cursor, isNull);
    oldRequest.fail(const AppFailure(AppFailureKind.network));
    await _settle(container);
    expect(state().isInitialLoading, isTrue);
    expect(state().initialError, isNull);
    newRequest.succeed([_artwork('new-account')]);
    await _settle(container);
    expect(_ids(state()), ['new-account']);
  });

  test(
    'replacing the repository resets the feed and blocks old results',
    () async {
      await _settle(container);
      final oldRequest = repository.requests.single;
      final replacement = _ControlledRepository();
      container.updateOverrides([
        artworkRepositoryProvider.overrideWithValue(replacement),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
      ]);
      await _settle(container);
      expect(oldRequest.cancellation.isCancelled, isTrue);
      expect(replacement.requests, hasLength(1));
      oldRequest.succeed([_artwork('old')]);
      await _settle(container);
      expect(state().items, isEmpty);
      expect(state().isInitialLoading, isTrue);
      replacement.requests.single.succeed([_artwork('new')]);
      await _settle(container);
      expect(_ids(state()), ['new']);
    },
  );

  test('releasing the last subscription cancels its active request', () async {
    await _settle(container);
    final request = repository.requests.single;
    subscription.close();
    await _settle(container);
    expect(request.cancellation.isCancelled, isTrue);
    request.succeed([_artwork('late')]);
    await _settle(container);
    expect(repository.requests, hasLength(1));
  });

  test('disposing one subscriber keeps a shared request for the remaining subscriber', () async {
    final secondSubscription = container.listen(
      artworkFeedProvider(query),
      (_, _) {},
    );
    addTearDown(secondSubscription.close);
    await _settle(container);
    final request = repository.requests.single;
    subscription.close();
    await _settle(container);
    expect(request.cancellation.isCancelled, isFalse);
    request.succeed([_artwork('shared')]);
    await _settle(container);
    expect(_ids(state()), ['shared']);
  });
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

List<String> _ids(ArtworkFeedState state) =>
    state.items.map((item) => item.id).toList();

ArtworkAccountScope _scope(int epoch) =>
    ArtworkAccountScope(accountScope: 'synthetic-account', accountEpoch: epoch);

Artwork _artwork(String id, {String? title}) => Artwork(
  id: id,
  title: title ?? '合成 $id',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
);

final class _Cursor implements PageCursor {
  const _Cursor(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is _Cursor && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A fake that deliberately permits late completions after cancellation.
final class _ControlledRepository extends DemoArtworkRepository {
  _ControlledRepository() : super(details: []);

  final requests = <_Request>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    final request = _Request(query, cursor, cancellation!);
    requests.add(request);
    return request.completion.future;
  }
}

final class _Request {
  _Request(this.query, this.cursor, this.cancellation);

  final FeedQuery query;
  final PageCursor? cursor;
  final CancellationSignal cancellation;
  final completion = Completer<PageResult<Artwork>>();

  void succeed(
    List<Artwork> items, {
    PageCursor? cursor,
    DateTime? snapshotSavedAt,
  }) => completion.complete(
    PageResult(
      items: items,
      nextCursor: cursor,
      snapshotSavedAt: snapshotSavedAt,
    ),
  );

  void fail(Object error) => completion.completeError(error);
}

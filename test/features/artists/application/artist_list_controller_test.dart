import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/application/artist_list_controller.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';

void main() {
  const query = ArtistQuery.recommended();
  const first = _Cursor('first');
  late _Repository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _Repository();
    container = ProviderContainer(
      overrides: [
        artistRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
        currentUserIdProvider.overrideWithValue('viewer'),
      ],
    );
    addTearDown(container.dispose);
  });

  void listen([ArtistQuery value = query]) {
    final subscription = container.listen(artistListProvider(value), (_, _) {});
    addTearDown(subscription.close);
  }

  test('lists deduplicate author IDs and seed shared follow state', () async {
    listen();
    await _settle(container);
    repository.pages.single.succeed([
      _artist('a', followed: true),
      _artist('b', followed: false),
      _artist('a', followed: true),
    ], first);
    await _settle(container);
    final state = container.read(artistListProvider(query));
    expect(state.items.map((item) => item.artist.id), ['a', 'b']);
    expect(container.read(artistFollowProvider('a')).isFollowed, isTrue);
    expect(container.read(artistFollowProvider('b')).isFollowed, isFalse);
    expect(state.canAutoLoadMore, isTrue);
  });

  test(
    'append failure retries same cursor and detects consumed cursor loops',
    () async {
      listen();
      await _settle(container);
      repository.pages.single.succeed([_artist('a')], first);
      await _settle(container);
      final controller = container.read(artistListProvider(query).notifier);
      final failed = controller.loadMore();
      repository.pages.last.fail(AppFailureKind.network);
      await failed;
      expect(container.read(artistListProvider(query)).items, hasLength(1));
      final retry = controller.loadMore();
      expect(repository.pages.last.cursor, first);
      repository.pages.last.succeed([_artist('b')], first);
      await retry;
      final state = container.read(artistListProvider(query));
      expect(state.items, hasLength(2));
      expect(state.cursorLoopDetected, isTrue);
      expect(state.canLoadMore, isFalse);
    },
  );

  test('refresh failure retains list and next cursor', () async {
    listen();
    await _settle(container);
    repository.pages.single.succeed([_artist('a')], first);
    await _settle(container);
    final pending = container
        .read(artistListProvider(query).notifier)
        .refresh();
    expect(container.read(artistListProvider(query)).isRefreshing, isTrue);
    repository.pages.last.fail(AppFailureKind.timeout);
    await pending;
    final state = container.read(artistListProvider(query));
    expect(state.items.single.artist.id, 'a');
    expect(state.nextCursor, first);
    expect(state.refreshError?.kind, AppFailureKind.timeout);
  });

  test(
    'empty next page pauses automatic loading until explicit request',
    () async {
      listen();
      await _settle(container);
      repository.pages.single.succeed([], first);
      await _settle(container);
      final state = container.read(artistListProvider(query));
      expect(state.requiresManualLoad, isTrue);
      final controller = container.read(artistListProvider(query).notifier);
      await controller.loadMore(automatic: true);
      expect(repository.pages, hasLength(1));
      final pending = controller.loadMore();
      repository.pages.last.succeed([_artist('a')]);
      await pending;
      expect(container.read(artistListProvider(query)).items, hasLength(1));
    },
  );

  test(
    'account changes cancel old list and prevent follow snapshot leakage',
    () async {
      listen();
      await _settle(container);
      final old = repository.pages.single;
      container.updateOverrides([
        artistRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(2)),
        currentUserIdProvider.overrideWithValue('viewer'),
      ]);
      await _settle(container);
      expect(old.cancellation?.isCancelled, isTrue);
      old.succeed([_artist('old', followed: true)]);
      await _settle(container);
      expect(container.read(artistListProvider(query)).items, isEmpty);
      expect(container.read(artistFollowProvider('old')).hasSnapshot, isFalse);
      repository.pages.last.succeed([_artist('new', followed: false)]);
      await _settle(container);
      expect(
        container.read(artistListProvider(query)).items.single.artist.id,
        'new',
      );
    },
  );

  test('private following requires the current user identity', () async {
    final deniedQuery = ArtistQuery.following(
      userId: 'other',
      visibility: BookmarkVisibility.private,
    );
    listen(deniedQuery);
    await _settle(container);
    expect(repository.pages, isEmpty);
    expect(
      container.read(artistListProvider(deniedQuery)).initialError?.kind,
      AppFailureKind.permissionDenied,
    );
    final ownQuery = ArtistQuery.following(
      userId: 'viewer',
      visibility: BookmarkVisibility.private,
    );
    listen(ownQuery);
    await _settle(container);
    expect(repository.pages, hasLength(1));
    repository.pages.single.succeed([]);
    await _settle(container);
    expect(container.read(artistListProvider(ownQuery)).hasLoaded, isTrue);
  });

  test(
    'follow updates relationship lists while retaining recommended results',
    () async {
      final following = ArtistQuery.following(userId: 'viewer');
      listen();
      listen(following);
      await _settle(container);
      expect(repository.pages, hasLength(2));
      repository.pages.first.succeed([_artist('a')], first);
      repository.pages.last.succeed([]);
      await _settle(container);
      final recommendedState = container.read(artistListProvider(query));
      await container
          .read(artistFollowControllerProvider.notifier)
          .setFollowed('a', true);
      await _settle(container);
      expect(repository.pages, hasLength(3));
      expect(container.read(artistListProvider(query)), same(recommendedState));
      expect(container.read(artistFollowProvider('a')).isFollowed, isTrue);
      repository.pages.last.succeed([_artist('a', followed: true)]);
      await _settle(container);
      expect(
        container.read(artistListProvider(following)).items.single.artist.id,
        'a',
      );
    },
  );

  test('detail merges relationship and cancels a disposed request', () async {
    final firstSubscription = container.listen(
      artistDetailProvider('a'),
      (_, _) {},
    );
    await _settle(container);
    repository.details.single.succeed(true);
    await _settle(container);
    expect(container.read(artistFollowProvider('a')).isFollowed, isTrue);
    firstSubscription.close();
    final secondSubscription = container.listen(
      artistDetailProvider('b'),
      (_, _) {},
    );
    await _settle(container);
    final request = repository.details.last;
    secondSubscription.close();
    await _settle(container);
    expect(request.cancellation?.isCancelled, isTrue);
    request.succeed(true);
    await _settle(container);
    expect(container.read(artistFollowProvider('b')).hasSnapshot, isFalse);
  });

  test(
    'stale detail cannot replace a completed relationship mutation',
    () async {
      final subscription = container.listen(
        artistDetailProvider('a'),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await _settle(container);
      final old = repository.details.single;
      await container
          .read(artistFollowControllerProvider.notifier)
          .setFollowed('a', true);
      old.succeed(false);
      await _settle(container);
      expect(container.read(artistFollowProvider('a')).isFollowed, isTrue);
    },
  );
}

ArtistPreview _artist(String id, {bool? followed}) => ArtistPreview(
  artist: Artist(id: id, name: '合成作者', isFollowed: followed),
);

ArtworkAccountScope _scope(int epoch) =>
    ArtworkAccountScope(accountScope: 'synthetic-viewer', accountEpoch: epoch);

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

final class _Cursor implements PageCursor {
  const _Cursor(this.value);
  final String value;
  @override
  bool operator ==(Object other) => other is _Cursor && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class _Repository implements ArtistRepository {
  final pages = <_Page>[];
  final details = <_Detail>[];

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    final page = _Page(cursor, cancellation);
    pages.add(page);
    return page.completion.future;
  }

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) {
    final detail = _Detail(artistId, cancellation);
    details.add(detail);
    return detail.completion.future;
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async {}

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {}
}

final class _Page {
  _Page(this.cursor, this.cancellation);
  final PageCursor? cursor;
  final CancellationSignal? cancellation;
  final completion = Completer<PageResult<ArtistPreview>>();
  void succeed(List<ArtistPreview> items, [PageCursor? next]) =>
      completion.complete(PageResult(items: items, nextCursor: next));
  void fail(AppFailureKind kind) => completion.completeError(AppFailure(kind));
}

final class _Detail {
  _Detail(this.id, this.cancellation);
  final String id;
  final CancellationSignal? cancellation;
  final completion = Completer<ArtistDetail>();
  void succeed(bool? followed) => completion.complete(
    ArtistDetail(
      artist: Artist(id: id, isFollowed: followed),
    ),
  );
}

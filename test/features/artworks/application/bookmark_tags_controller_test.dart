import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_tags_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';

void main() {
  final query = BookmarkTagsQuery(userId: 'synthetic-viewer');
  late _Repository repository;
  late ProviderContainer container;
  setUp(() {
    repository = _Repository();
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        currentUserIdProvider.overrideWithValue('synthetic-viewer'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-viewer',
            accountEpoch: 1,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  test('tag pages deduplicate and preserve cursor on append failure', () async {
    final subscription = container.listen(
      bookmarkTagsProvider(query),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await _settle(container);
    const cursor = _Cursor(1);
    repository.requests.single.complete([
      BookmarkTag(name: '猫', count: 3),
    ], cursor);
    await _settle(container);
    final controller = container.read(bookmarkTagsProvider(query).notifier);
    final pending = controller.loadMore();
    repository.requests.last.result.completeError(
      const AppFailure(AppFailureKind.network),
    );
    await pending;
    expect(container.read(bookmarkTagsProvider(query)).items.single.name, '猫');
    expect(container.read(bookmarkTagsProvider(query)).nextCursor, cursor);
    final retry = controller.loadMore();
    repository.requests.last.complete([
      BookmarkTag(name: '猫'),
      BookmarkTag(name: '星空', count: 1),
    ]);
    await retry;
    expect(
      container.read(bookmarkTagsProvider(query)).items.map((tag) => tag.name),
      ['猫', '星空'],
    );
  });

  test('tag refresh failure retains loaded content', () async {
    final subscription = container.listen(
      bookmarkTagsProvider(query),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await _settle(container);
    repository.requests.single.complete([BookmarkTag(name: '猫')]);
    await _settle(container);
    final refresh = container
        .read(bookmarkTagsProvider(query).notifier)
        .refresh();
    repository.requests.last.result.completeError(
      const AppFailure(AppFailureKind.network),
    );
    await refresh;
    expect(container.read(bookmarkTagsProvider(query)).items.single.name, '猫');
    expect(container.read(bookmarkTagsProvider(query)).refreshError, isNotNull);
  });

  test('private tag queries for another user never reach repository', () async {
    final other = BookmarkTagsQuery(
      userId: 'other',
      visibility: BookmarkVisibility.private,
    );
    final subscription = container.listen(
      bookmarkTagsProvider(other),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await _settle(container);
    expect(repository.requests, isEmpty);
    expect(
      container.read(bookmarkTagsProvider(other)).initialError?.kind,
      AppFailureKind.permissionDenied,
    );
  });

  test(
    'private artwork bookmark queries for another user are rejected',
    () async {
      final other = FeedQuery.bookmarks(
        userId: 'other',
        visibility: BookmarkVisibility.private,
      );
      final subscription = container.listen(
        artworkFeedProvider(other),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await _settle(container);
      expect(
        container.read(artworkFeedProvider(other)).initialError?.kind,
        AppFailureKind.permissionDenied,
      );
    },
  );

  test(
    'collection changes refresh tags but preserve the provider controller',
    () async {
      final subscription = container.listen(
        bookmarkTagsProvider(query),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await _settle(container);
      repository.requests.single.complete([BookmarkTag(name: '猫')]);
      await _settle(container);
      final controller = container.read(bookmarkTagsProvider(query).notifier);
      container.read(bookmarkCollectionsRevisionProvider.notifier).changed();
      await _settle(container);
      expect(
        identical(
          container.read(bookmarkTagsProvider(query).notifier),
          controller,
        ),
        isTrue,
      );
      expect(
        container.read(bookmarkTagsProvider(query)).items.single.name,
        '猫',
      );
      expect(container.read(bookmarkTagsProvider(query)).isRefreshing, isTrue);
      repository.requests.last.complete([BookmarkTag(name: '星空')]);
      await _settle(container);
      expect(
        container.read(bookmarkTagsProvider(query)).items.single.name,
        '星空',
      );
    },
  );

  test('releasing tag list cancels the request', () async {
    final subscription = container.listen(
      bookmarkTagsProvider(query),
      (_, _) {},
    );
    await _settle(container);
    final request = repository.requests.single;
    subscription.close();
    await _settle(container);
    expect(request.cancellation?.isCancelled, isTrue);
    request.complete([]);
    await _settle(container);
  });
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

final class _Repository extends DemoArtworkRepository {
  final requests = <_Request>[];
  @override
  Future<PageResult<BookmarkTag>> fetchBookmarkTags(
    BookmarkTagsQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    final request = _Request(cancellation);
    requests.add(request);
    return request.result.future;
  }
}

final class _Request {
  _Request(this.cancellation);
  final CancellationSignal? cancellation;
  final result = Completer<PageResult<BookmarkTag>>();
  void complete(List<BookmarkTag> tags, [PageCursor? cursor]) =>
      result.complete(PageResult(items: tags, nextCursor: cursor));
}

final class _Cursor implements PageCursor {
  const _Cursor(this.page);
  final int page;
}

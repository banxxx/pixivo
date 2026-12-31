import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';

import 'support/image_loading.dart';

const _recommended = FeedQuery.recommended();
const _homeKey = PageStorageKey('home-scroll-recommended');

void main() {
  testWidgets(
    'scroll append failure preserves works and retries the same page',
    (tester) async {
      final initial = [
        _work('first', '首屏作品'),
        _work('second', '第二件作品'),
        _work('third', '第三件作品'),
        _work('fourth', '第四件作品'),
      ];
      final added = _work('added', '追加作品');
      final repository = _SyntheticRepository([...initial, added]);
      var appendAttempts = 0;
      repository.respond = (call) {
        if (call.cursor == null) {
          return PageResult(items: initial, nextCursor: const _Cursor(1));
        }
        appendAttempts++;
        if (appendAttempts == 1) {
          throw const AppFailure(AppFailureKind.network);
        }
        return PageResult(items: [initial.last, added]);
      };
      final container = await _mount(tester, repository);

      await tester.drag(find.byKey(_homeKey), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(appendAttempts, 1);
      expect(find.text('更多作品加载失败'), findsOneWidget);
      expect(
        container
            .read(artworkFeedProvider(_recommended))
            .items
            .map((item) => item.id),
        ['first', 'second', 'third', 'fourth'],
      );

      await tester.ensureVisible(find.text('重试加载更多'));
      await tester.tap(find.text('重试加载更多'));
      await tester.pumpAndSettle();
      expect(appendAttempts, 2);
      expect(repository.calls[1].cursor, repository.calls[2].cursor);
      expect(
        container
            .read(artworkFeedProvider(_recommended))
            .items
            .map((item) => item.id),
        ['first', 'second', 'third', 'fourth', 'added'],
      );
      expect(find.text('更多作品加载失败'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pull refresh keeps works during loading and after a failure', (
    tester,
  ) async {
    final original = _work('original', '原有作品');
    final replacement = _work('replacement', '刷新后的作品');
    final refresh = Completer<PageResult<Artwork>>();
    final repository = _SyntheticRepository([original, replacement]);
    repository.respond = (_) => switch (repository.calls.length) {
      1 => PageResult(items: [original]),
      2 => refresh.future,
      _ => PageResult(items: [replacement]),
    };
    final container = await _mount(tester, repository);

    await tester.drag(find.byKey(_homeKey), const Offset(0, 400));
    // Start the indicator's snap ticker before advancing its elapsed time.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.calls, hasLength(2));
    expect(
      container.read(artworkFeedProvider(_recommended)).isRefreshing,
      isTrue,
    );
    expect(find.text('原有作品'), findsOneWidget);

    refresh.completeError(const AppFailure(AppFailureKind.timeout));
    await tester.pumpAndSettle();
    expect(find.text('刷新失败，已保留当前作品'), findsOneWidget);
    expect(find.text('原有作品'), findsOneWidget);
    await tester.tap(find.text('重试刷新'));
    await tester.pumpAndSettle();
    expect(find.text('刷新后的作品'), findsOneWidget);
    expect(find.text('原有作品'), findsNothing);
    expect(find.text('刷新失败，已保留当前作品'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search debounce and closing search discard its late response', (
    tester,
  ) async {
    final original = _work('original', '推荐作品示例');
    final late = _work('late', '迟到的搜索结果');
    final delayed = Completer<PageResult<Artwork>>();
    final repository = _SyntheticRepository([original, late]);
    repository.respond = (call) => call.query is SearchFeedQuery
        ? delayed.future
        : PageResult(items: [original]);
    await _mount(tester, repository);

    await tester.tap(find.byTooltip('搜索作品'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '初始词');
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      repository.calls.where((call) => call.query is SearchFeedQuery),
      isEmpty,
    );
    await tester.enterText(find.byType(TextField), '最后输入');
    await tester.pump(const Duration(milliseconds: 299));
    expect(
      repository.calls.where((call) => call.query is SearchFeedQuery),
      isEmpty,
    );
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    final searchCall = repository.calls.singleWhere(
      (call) => call.query is SearchFeedQuery,
    );
    expect((searchCall.query as SearchFeedQuery).word, '最后输入');

    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(searchCall.cancellation!.isCancelled, isTrue);
    delayed.complete(PageResult(items: [late]));
    await tester.pumpAndSettle();
    expect(find.text('推荐作品示例'), findsOneWidget);
    expect(find.text('迟到的搜索结果'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('discover tag selection uses its own repository query', (
    tester,
  ) async {
    final original = _work('original', '推荐示例', tag: '合成主题');
    final tagged = _work('tagged', '主题检索结果', tag: '合成主题');
    final repository = _SyntheticRepository([original, tagged]);
    repository.respond = (call) => PageResult(
      items: call.query is SearchFeedQuery ? [tagged] : [original],
    );
    final container = await _mount(tester, repository);

    await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
    await settleImageWidgets(tester);
    await tester.tap(
      find.byKey(const ValueKey('discover-entry-/trending-tags')),
    );
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('trending-tag-合成主题')));
    await settleImageWidgets(tester);

    final query = FeedQuery.search(
      word: '合成主题',
      target: SearchTarget.exactMatchForTags,
    );
    expect(repository.calls.where((call) => call.query == query), hasLength(1));
    expect(
      repository.calls.where((call) => call.query == _recommended),
      hasLength(1),
    );
    expect(
      container.read(artworkFeedProvider(query)).items.single.id,
      'tagged',
    );
    expect(
      container.read(artworkFeedProvider(_recommended)).items.single.id,
      'original',
    );
    expect(find.text('主题检索结果'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('related append errors keep the detail and can recover locally', (
    tester,
  ) async {
    final original = _work('original', '详情主作品');
    final related = _work('related', '相关作品一');
    final added = _work('added', '相关作品二');
    final repository = _SyntheticRepository([original, related, added]);
    var appendAttempts = 0;
    repository.respond = (call) {
      if (call.query is! RelatedFeedQuery) return PageResult(items: [original]);
      if (call.cursor == null) {
        return PageResult(items: [related], nextCursor: const _Cursor(1));
      }
      appendAttempts++;
      if (appendAttempts == 1) throw const AppFailure(AppFailureKind.network);
      return PageResult(items: [added]);
    };
    final container = await _mount(tester, repository);
    container.read(appRouterProvider).push('/artworks/original');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('重试加载更多'),
      250,
      scrollable: _scrollable('artwork-original'),
      maxScrolls: 8,
    );
    await tester.pumpAndSettle();
    expect(repository.detailIds, ['original']);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(find.text('作品加载失败'), findsNothing);
    await tester.tap(find.text('重试加载更多'));
    await tester.pumpAndSettle();
    expect(repository.detailIds, ['original']);
    expect(appendAttempts, 2);
    expect(
      container
          .read(artworkFeedProvider(FeedQuery.related('original')))
          .items
          .map((item) => item.id),
      ['related', 'added'],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a saved search result appears in bookmarks outside loaded recommendation',
    (tester) async {
      final original = _work('original', '推荐首屏作品');
      final searched = _work('search-only', '搜索独有作品');
      final repository = _SyntheticRepository([original, searched]);
      repository.respond = (call) => PageResult(
        items: call.query is SearchFeedQuery ? [searched] : [original],
      );
      final container = await _mount(tester, repository);
      await tester.tap(find.byTooltip('搜索作品'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '搜索独有');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('收藏 搜索独有作品'));
      await tester.pumpAndSettle();
      expect(
        container.read(bookmarkProvider('search-only')).isBookmarked,
        isTrue,
      );
      expect(
        (await repository.getBookmarkDetail('search-only')).visibility,
        BookmarkVisibility.public,
      );
      expect(find.byKey(const ValueKey('bookmark-save')), findsNothing);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的收藏'));
      await tester.pumpAndSettle();

      expect(find.text('搜索独有作品'), findsOneWidget);
      expect(find.text('推荐首屏作品'), findsNothing);
      expect(
        container.read(artworkFeedProvider(_recommended)).items.single.id,
        'original',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'empty pages require explicit continuation and never chain on scroll',
    (tester) async {
      final eventual = _work('eventual', '后续作品');
      final repository = _SyntheticRepository([eventual]);
      repository.respond = (call) => switch (call.cursor) {
        null => PageResult(items: [], nextCursor: const _Cursor(1)),
        _Cursor(value: 1) => PageResult(
          items: [],
          nextCursor: const _Cursor(2),
        ),
        _ => PageResult(items: [eventual]),
      };
      await _mount(tester, repository);
      expect(find.text('继续加载'), findsOneWidget);
      await tester.drag(find.byKey(_homeKey), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(1));

      await tester.ensureVisible(find.text('继续加载'));
      await tester.tap(find.text('继续加载'));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(2));
      await tester.drag(find.byKey(_homeKey), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(2));

      await tester.ensureVisible(find.text('继续加载'));
      await tester.tap(find.text('继续加载'));
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(3));
      expect(find.text('后续作品'), findsOneWidget);
      expect(find.text('继续加载'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _SyntheticRepository repository,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(repository),
      artistRepositoryProvider.overrideWithValue(DemoArtistRepository()),
      currentUserIdProvider.overrideWithValue('demo'),
      discoveryRepositoryProvider.overrideWithValue(
        const _SyntheticDiscoveryRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

final class _SyntheticDiscoveryRepository implements DiscoveryRepository {
  const _SyntheticDiscoveryRepository();

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return [TrendingTag(name: '合成主题')];
  }
}

Finder _scrollable(String key) => find
    .descendant(
      of: find.byKey(PageStorageKey(key)),
      matching: find.byType(Scrollable),
    )
    .first;

Artwork _work(String id, String title, {String? tag}) => Artwork(
  id: id,
  title: title,
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
  isBookmarked: false,
  kind: ArtworkKind.illustration,
  size: ImageSize(width: 800, height: 600),
  tags: [if (tag != null) ArtworkTag(name: tag)],
);

final class _Cursor implements PageCursor {
  const _Cursor(this.value);

  final int value;

  @override
  bool operator ==(Object other) => other is _Cursor && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class _FeedCall {
  const _FeedCall(this.query, this.cursor, this.cancellation);

  final FeedQuery query;
  final PageCursor? cursor;
  final CancellationSignal? cancellation;
}

final class _SyntheticRepository extends DemoArtworkRepository {
  _SyntheticRepository(List<Artwork> works)
    : super(
        details: works.map((work) => ArtworkDetail(artwork: work)).toList(),
      );

  final calls = <_FeedCall>[];
  final detailIds = <String>[];
  late FutureOr<PageResult<Artwork>> Function(_FeedCall) respond;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final call = _FeedCall(query, cursor, cancellation);
    calls.add(call);
    if (query is BookmarksFeedQuery) {
      return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
    }
    return respond(call);
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailIds.add(artworkId);
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

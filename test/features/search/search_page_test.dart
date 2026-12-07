import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/search/presentation/search_page.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';

void main() {
  const inputKey = ValueKey('search-input');

  testWidgets('empty and whitespace searches do not request a feed', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(tester, repository);
    expect(repository.calls, isEmpty);
    expect(find.text('暂无最近搜索'), findsOneWidget);
    await tester.enterText(find.byKey(inputKey), '   ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);
  });

  testWidgets('an initial tag starts an exact search with its original name', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(
      tester,
      repository,
      page: const SearchPage(
        initialWord: '  星空  ',
        initialTarget: SearchTarget.exactMatchForTags,
      ),
    );
    expect(repository.calls.single.query.word, '星空');
    expect(
      repository.calls.single.query.target,
      SearchTarget.exactMatchForTags,
    );
    expect(find.text('没有找到相关作品'), findsOneWidget);
  });

  testWidgets('typing is debounced and submit commits immediately', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(tester, repository);
    await tester.enterText(find.byKey(inputKey), '夜');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byKey(inputKey), '夜空');
    await tester.pump(const Duration(milliseconds: 299));
    expect(repository.calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(repository.calls.single.query.word, '夜空');

    await tester.enterText(find.byKey(inputKey), '海辺');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repository.calls.map((call) => call.query.word), ['夜空', '海辺']);
  });

  testWidgets('IME composition waits until the Japanese word is committed', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(tester, repository);
    await tester.showKeyboard(find.byKey(inputKey));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '風景',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(repository.calls, isEmpty);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '風景',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await tester.pump(const Duration(milliseconds: 299));
    expect(repository.calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(repository.calls.single.query.word, '風景');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '風景',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(repository.calls, hasLength(1));
  });

  testWidgets('clearing a pending search cancels it and ignores late data', (
    tester,
  ) async {
    final response = Completer<PageResult<Artwork>>();
    final repository = _SearchRepository()..respond = (_) => response.future;
    await _mount(tester, repository);
    await tester.enterText(find.byKey(inputKey), '迟到');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(repository.calls, hasLength(1));
    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    expect(repository.calls.single.cancellation!.isCancelled, isTrue);
    response.complete(PageResult(items: [_artwork('old', '旧搜索作品')]));
    await tester.pumpAndSettle();
    expect(find.text('旧搜索作品'), findsNothing);
    expect(find.text('暂无最近搜索'), findsOneWidget);
  });

  testWidgets('changing a search keeps the latest response', (tester) async {
    final old = Completer<PageResult<Artwork>>();
    final repository = _SearchRepository()
      ..respond = (call) => call.query.word == '旧词'
          ? old.future
          : PageResult(items: [_artwork('new', '新的检索结果')]);
    await _mount(tester, repository, page: const SearchPage(initialWord: '旧词'));
    await tester.enterText(find.byKey(inputKey), '新词');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(repository.calls.first.cancellation!.isCancelled, isTrue);
    old.complete(PageResult(items: [_artwork('old', '迟到的旧结果')]));
    await tester.pumpAndSettle();
    expect(find.text('新的检索结果'), findsOneWidget);
    expect(find.text('迟到的旧结果'), findsNothing);
  });

  testWidgets('filter changes take effect only after applying the sheet', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(tester, repository, page: const SearchPage(initialWord: '花'));
    await tester.tap(find.byTooltip('筛选搜索'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        const ValueKey('search-filter-target-SearchTarget.titleAndCaption'),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey('search-filter-sort-SearchSort.dateAscending')),
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(repository.calls, hasLength(1));
    expect(
      repository.calls.single.query.target,
      SearchTarget.partialMatchForTags,
    );

    await tester.tap(find.byTooltip('筛选搜索'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        const ValueKey('search-filter-target-SearchTarget.titleAndCaption'),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey('search-filter-sort-SearchSort.dateAscending')),
    );
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(repository.calls, hasLength(2));
    expect(repository.calls.last.query.target, SearchTarget.titleAndCaption);
    expect(repository.calls.last.query.sort, SearchSort.dateAscending);
    expect(find.text('筛选 2'), findsOneWidget);
  });

  testWidgets('date filtering rejects invalid and reversed calendar dates', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(tester, repository, page: const SearchPage(initialWord: '花'));
    await tester.tap(find.byTooltip('筛选搜索'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('search-filter-period-SearchPeriod.custom')),
    );
    await tester.pumpAndSettle();
    final start = find.byKey(const ValueKey('search-start-date'));
    final end = find.byKey(const ValueKey('search-end-date'));
    await tester.enterText(start, '2026-02-29');
    await tester.ensureVisible(find.text('应用筛选'));
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(find.text('请输入有效的 YYYY-MM-DD 日期'), findsOneWidget);
    expect(repository.calls, hasLength(1));
    await tester.enterText(start, '2026-03-01');
    await tester.enterText(end, '2026-02-28');
    await tester.ensureVisible(find.text('应用筛选'));
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(find.text('结束日期应晚于或等于开始日期'), findsOneWidget);
    expect(repository.calls, hasLength(1));
    await tester.enterText(start, '2026-02-28');
    await tester.enterText(end, '2026-03-01');
    await tester.ensureVisible(find.text('应用筛选'));
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(repository.calls.last.query.startDate, '2026-02-28');
    expect(repository.calls.last.query.endDate, '2026-03-01');
    await tester.tap(find.byTooltip('筛选搜索'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('search-filter-period-SearchPeriod.all')),
    );
    await tester.ensureVisible(find.text('应用筛选'));
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(repository.calls.last.query.startDate, isNull);
    expect(repository.calls.last.query.endDate, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow screens keep the filter controls scrollable', (
    tester,
  ) async {
    final repository = _SearchRepository();
    await _mount(
      tester,
      repository,
      page: const SearchPage(initialWord: '花'),
      size: const Size(320, 640),
      textScale: 1.6,
    );
    await tester.tap(find.byTooltip('筛选搜索'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('应用筛选'));
    await tester.tap(find.text('应用筛选'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(
  WidgetTester tester,
  _SearchRepository repository, {
  SearchPage page = const SearchPage(),
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(repository),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(artworks: []),
      ),
      trendingTagsProvider.overrideWith((ref) async => []),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  // Delayed synthetic feeds intentionally retain their loading indicator.
  await tester.pump(const Duration(milliseconds: 50));
}

Artwork _artwork(String id, String title) => Artwork(
  id: id,
  title: title,
  artist: const Artist(id: 'search-author', name: '合成作者'),
  images: const ImageVariants(),
);

class _SearchCall {
  const _SearchCall(this.query, this.cancellation);

  final SearchFeedQuery query;
  final CancellationSignal? cancellation;
}

class _SearchRepository extends DemoArtworkRepository {
  final calls = <_SearchCall>[];
  FutureOr<PageResult<Artwork>> Function(_SearchCall)? respond;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    if (query is! SearchFeedQuery) return PageResult(items: []);
    final call = _SearchCall(query, cancellation);
    calls.add(call);
    return respond?.call(call) ?? PageResult(items: []);
  }
}

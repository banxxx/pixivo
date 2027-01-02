import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_page.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';

Future<ProviderContainer> mountNovelApp(
  WidgetTester tester, {
  FakeNovelRepository? remote,
  FakeNovelReadingRepository? local,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
      novelRepositoryProvider.overrideWithValue(
        remote ?? FakeNovelRepository(),
      ),
      novelReadingRepositoryProvider.overrideWithValue(
        local ?? FakeNovelReadingRepository(),
      ),
      currentUserIdProvider.overrideWithValue('demo-viewer'),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'synthetic-A', accountEpoch: 1),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  return container;
}

void registerNovelFlowTests() {
  testWidgets(
    'browse search ranking detail reader and local shelf form a flow',
    (tester) async {
      final local = FakeNovelReadingRepository();
      final c = await mountNovelApp(tester, local: local);
      final router = c.read(appRouterProvider);
      router.push('/novels');
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('nd-card-810001')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nd-rankings')));
      await settleImageWidgets(tester);
      expect(find.text('日榜'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nr-back')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('novel-search')));
      await settleImageWidgets(tester);
      await tester.enterText(find.byKey(const ValueKey('search-input')), '车站');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settleImageWidgets(tester);
      expect(
        find.byKey(const ValueKey('search-novel-row-810002')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('search-novel-row-810001')),
        findsNothing,
      );
      await tester.tap(find.text('雨停后的车站'));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('novel-read')));
      await settleImageWidgets(tester);
      await tester.tap(find.byTooltip('下一阅读段'));
      await settleImageWidgets(tester);
      final offset = local.library.entries.single.offset;
      expect(offset, greaterThan(0));
      router.pop();
      await settleImageWidgets(tester);
      router.push('/reading?type=novel');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('novel-continue-810002')));
      await settleImageWidgets(tester);
      expect(local.library.entries.single.offset, offset);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('directory font and theme changes preserve source anchor', (
    tester,
  ) async {
    final local = FakeNovelReadingRepository();
    final c = await mountNovelApp(tester, local: local);
    c.read(appRouterProvider).push('/novels/810001/read');
    await settleImageWidgets(tester);
    await tester.tap(find.byTooltip('小说目录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('途中').last);
    await settleImageWidgets(tester);
    final offset = local.library.entries.single.offset;
    expect(offset, greaterThan(0));
    await tester.tap(find.byTooltip('阅读设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('更多字号'));
    await tester.pumpAndSettle();
    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('novel-font-size')),
    );
    slider.onChanged!(26);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('reader-theme-night')));
    await tester.tap(find.byKey(const ValueKey('reader-sheet-close')));
    await settleImageWidgets(tester);
    expect(local.library.preferences.fontSize, 26);
    expect(local.library.preferences.theme, NovelTheme.night);
    expect(local.library.entries.single.offset, offset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'private bookmark tags filter correctly and batch cancel reports partial failure',
    (tester) async {
      final repo = FakeNovelRepository();
      final c = await mountNovelApp(tester, remote: repo);
      final router = c.read(appRouterProvider);
      router.push('/novels/810001');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('novel-top-bookmark')));
      await settleImageWidgets(tester);
      await tester.tap(find.text('私密'));
      await tester.enterText(find.byType(TextField), '合成 旅途');
      await tester.tap(find.byKey(const ValueKey('novel-bookmark-save')));
      await settleImageWidgets(tester);
      expect(
        (await repo.bookmarkDetail('810001')).visibility,
        BookmarkVisibility.private,
      );
      await repo.bookmark(
        '810002',
        true,
        visibility: BookmarkVisibility.private,
        tags: ['合成'],
      );
      repo.failedIds.add('810002');
      router.push('/novels/bookmarks');
      await settleImageWidgets(tester);
      await tester.tap(find.text('私密'));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('nf-tag')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('nf-tag-合成')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('nf-select')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('nf-row-810001')));
      await tester.tap(find.byKey(const ValueKey('nf-row-810002')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('nf-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nf-confirm')));
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('nf-row-810001')), findsNothing);
      expect(
        tester
            .widget<Checkbox>(find.byKey(const ValueKey('nf-check-810002')))
            .value,
        true,
      );
      expect((await repo.bookmarkDetail('810002')).isBookmarked, true);
    },
  );
  testWidgets(
    'series watchlist and adjacent chapter navigation are independent of local removal',
    (tester) async {
      final remote = FakeNovelRepository();
      final local = FakeNovelReadingRepository();
      final c = await mountNovelApp(tester, remote: remote, local: local);
      final router = c.read(appRouterProvider);
      router.push('/novel-series/810200');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('ns-watch')));
      await settleImageWidgets(tester);
      expect((await remote.watchlist()).items, hasLength(1));
      await tester.tap(find.byKey(const ValueKey('ns-read')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('reader-toc')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('reader-directory-series')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('reader-series-810002')));
      await settleImageWidgets(tester);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('雨停后的车站')),
        findsOneWidget,
      );
      expect(
        tester.widget<NovelReaderPage>(find.byType(NovelReaderPage)).id,
        '810002',
      );
      router.push('/reading?type=novel');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('shelf-manage')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('novel-continue-810002')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('shelf-remove')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shelf-confirm')));
      await settleImageWidgets(tester);
      expect((await remote.watchlist()).items, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'novel comments use shared composer and preserve novel reply routes',
    (tester) async {
      final c = await mountNovelApp(tester);
      c.read(appRouterProvider).push('/novels/810001/comments');
      await settleImageWidgets(tester);
      expect(find.text('光影很温柔，感谢分享。'), findsOneWidget);
      await tester.tap(find.text('回复'));
      await settleImageWidgets(tester);
      expect(find.text('回复评论'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('content gate prevents body load and personal record creation', (
    tester,
  ) async {
    final remote = FakeNovelRepository()
      ..detailValue = Novel(id: '810001', title: '受限合成小说', xRestrict: 1);
    final local = FakeNovelReadingRepository();
    final c = await mountNovelApp(tester, remote: remote, local: local);
    c.read(appRouterProvider).push('/novels/810001/read');
    await settleImageWidgets(tester);
    expect(remote.documentCalls, 0);
    expect(local.library.entries, isEmpty);
    await tester.tap(find.text('本次显示'));
    await settleImageWidgets(tester);
    expect(remote.documentCalls, 1);
    expect(local.library.entries, hasLength(1));
  });
  testWidgets(
    'changed body resets stale anchor while empty body remains usable',
    (tester) async {
      final remote = FakeNovelRepository()
        ..documentValue = NovelTextParser().parse('810001', '');
      final local = FakeNovelReadingRepository()
        ..library = NovelLibrary(
          entries: [
            NovelProgress(
              novel: Novel(id: '810001', title: '合成'),
              offset: 100,
              fingerprint: NovelTextParser().parse('810001', '旧正文').fingerprint,
              updatedAt: DateTime.utc(2026),
            ),
          ],
        );
      final c = await mountNovelApp(tester, remote: remote, local: local);
      c.read(appRouterProvider).push('/novels/810001/read');
      await settleImageWidgets(tester);
      expect(find.text('这篇小说暂无正文'), findsOneWidget);
      expect(local.library.entries.single.offset, 0);
      expect(find.textContaining('正文已更新'), findsOneWidget);
    },
  );
  testWidgets(
    'small screen large text allows reader settings and chapter controls',
    (tester) async {
      final c = await mountNovelApp(
        tester,
        size: const Size(320, 568),
        scale: 1.8,
      );
      c.read(appRouterProvider).push('/novels/810001/read');
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('阅读设置'));
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('reader-sheet-close')));
      await settleImageWidgets(tester);
      await tester.tap(find.byTooltip('小说目录'));
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'repeated entry releases document providers and restores local record',
    (tester) async {
      final remote = FakeNovelRepository();
      final c = await mountNovelApp(tester, remote: remote);
      final router = c.read(appRouterProvider);
      for (var i = 0; i < 6; i++) {
        router.push('/novels/810001/read');
        await settleImageWidgets(tester);
        router.pop();
        await settleImageWidgets(tester);
        await tester.pump();
        expect(c.read(novelDocumentProvider('810001').exists), false);
      }
      expect(remote.documentCalls, 6);
      expect(tester.takeException(), isNull);
    },
  );
}

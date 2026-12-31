import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artists/presentation/artist_page.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../../../support/image_loading.dart';
import '../../../support/rankings_fakes.dart';

Finder key(String name) => find.byKey(ValueKey(name));
Future<RankingsFixture> mount(
  WidgetTester tester, {
  RankingsFixture? fixture,
  bool large = false,
}) async {
  tester.view.physicalSize = large
      ? const Size(320, 568)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final f = fixture ?? RankingsFixture();
  if (large) {
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
  }
  addTearDown(f.dispose);
  f.go('/rankings');
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  return f;
}

Future<void> tap(WidgetTester tester, String name) async {
  await tester.ensureVisible(key(name));
  await tester.tap(key(name));
  await settleImageWidgets(tester);
}

Future<void> manualDate(WidgetTester tester, String value) async {
  await tap(tester, 'ranking-date');
  await tap(tester, 'ranking-date-input-toggle');
  await tester.enterText(key('ranking-date-input'), value);
  await tap(tester, 'ranking-date-apply');
}

class EmptyCursor implements PageCursor {
  const EmptyCursor();
}

void main() {
  testWidgets(
    'direct entry returns home and a pushed ranking returns to its origin',
    (tester) async {
      final f = await mount(tester);
      await tester.tap(find.byTooltip('浏览推荐'));
      await settleImageWidgets(tester);
      final router = f.container.read(appRouterProvider);
      expect(router.routeInformationProvider.value.uri.path, '/home');
      router.push('/rankings');
      await settleImageWidgets(tester);
      await tester.tap(find.byTooltip('返回'));
      await settleImageWidgets(tester);
      expect(key('ranking-header'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'double text weekly draft can scroll to earlier weeks and apply',
    (tester) async {
      final f = await mount(tester, large: true);
      await tap(tester, 'ranking-mode-1');
      await tap(tester, 'ranking-date');
      await tap(tester, 'ranking-week-2026-11-02');
      await tap(tester, 'ranking-date-apply');
      expect(f.artworks.calls.last.$1.date, '2026-11-08');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'calendar draft cancels; future dates disabled; apply uses exact date',
    (tester) async {
      final f = await mount(tester);
      await tap(tester, 'ranking-date');
      expect(
        tester.widget<InkWell>(key('ranking-day-2026-12-07')).onTap,
        isNull,
      );
      expect(
        tester.widget<IconButton>(key('ranking-next-month')).onPressed,
        isNull,
      );
      await tap(tester, 'ranking-day-2026-12-02');
      expect(f.artworks.calls.length, 1);
      await tester.tap(find.text('取消'));
      await settleImageWidgets(tester);
      expect(f.artworks.calls.length, 1);
      expect(find.text('最新榜单'), findsOneWidget);
      await tap(tester, 'ranking-date');
      await tap(tester, 'ranking-day-2026-12-02');
      await tap(tester, 'ranking-date-apply');
      expect(f.artworks.calls.last.$1.date, '2026-12-02');
      await tap(tester, 'ranking-date');
      expect(find.text('最新榜单'), findsNothing);
      await tap(tester, 'ranking-date-input-toggle');
      await tap(tester, 'ranking-filter-latest');
      expect(f.artworks.calls.last.$1.date, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('manual draft returns to the correct month without losing date', (
    tester,
  ) async {
    final f = await mount(tester);
    await tap(tester, 'ranking-date');
    await tap(tester, 'ranking-date-input-toggle');
    await tester.enterText(key('ranking-date-input'), '2024-02-29');
    await tap(tester, 'ranking-date-input-toggle');
    expect(key('ranking-day-2024-02-29'), findsOneWidget);
    expect(f.artworks.calls.length, 1);
    await tap(tester, 'ranking-date-apply');
    expect(f.artworks.calls.last.$1.date, '2024-02-29');
  });

  testWidgets(
    'week navigation preserves a chosen Monday and exposes its query date',
    (tester) async {
      final f = await mount(tester);
      await manualDate(tester, '2026-11-30');
      await tap(tester, 'ranking-mode-1');
      await tap(tester, 'ranking-date');
      expect(find.text('查询 2026-11-30'), findsOneWidget);
      await tap(tester, 'ranking-week-2026-11-30');
      await tap(tester, 'ranking-date-apply');
      expect(f.artworks.calls.last.$1.date, '2026-11-30');
      await tap(tester, 'ranking-date');
      await tap(tester, 'ranking-week-2026-11-23');
      await tap(tester, 'ranking-date-apply');
      expect(
        f.artworks.calls.last.$1,
        FeedQuery.ranking(mode: RankingMode.week, date: '2026-11-29'),
      );
      await tap(tester, 'ranking-mode-2');
      expect(f.artworks.calls.last.$1.date, '2026-11-29');
    },
  );

  testWidgets('month navigation changes the calendar only until apply', (
    tester,
  ) async {
    final f = await mount(tester);
    await tap(tester, 'ranking-date');
    await tap(tester, 'ranking-prev-month');
    expect(key('ranking-day-2026-11-30'), findsOneWidget);
    await tap(tester, 'ranking-day-2026-11-30');
    await tap(tester, 'ranking-next-month');
    expect(f.artworks.calls.length, 1);
    await tap(tester, 'ranking-date-apply');
    expect(f.artworks.calls.last.$1.date, '2026-11-30');
  });

  testWidgets(
    'AI ranking selects its own server mode without a generic fallback',
    (tester) async {
      final f = await mount(tester);
      await tap(tester, 'ranking-mode-5');
      expect(f.artworks.calls.last.$1.mode, RankingMode.dayAi);
      expect(key('ranking-filter'), findsNothing);
      expect(f.artworks.calls.length, 2);
      expect(
        tester
            .widget<Semantics>(key('ranking-tab-state-5'))
            .properties
            .selected,
        isTrue,
      );
    },
  );

  testWidgets('account change closes a date draft and resets mode and date', (
    tester,
  ) async {
    final f = await mount(tester);
    await manualDate(tester, '2026-11-30');
    await tap(tester, 'ranking-mode-1');
    await tap(tester, 'ranking-date');
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(tester);
    expect(key('ranking-date-sheet'), findsNothing);
    expect(find.text('最新榜单'), findsOneWidget);
    expect(f.artworks.calls.last.$1, FeedQuery.ranking(mode: RankingMode.day));
    expect(tester.takeException(), isNull);
  });

  testWidgets('late date query cannot replace a new account feed', (
    tester,
  ) async {
    final f = await mount(tester);
    final pending = Completer<PageResult<Artwork>>();
    f.artworks.onRanking = (q, c, s) => q.date != null
        ? pending.future
        : Future.value(PageResult(items: [rankingDetail(1).artwork]));
    await tap(tester, 'ranking-date');
    await tap(tester, 'ranking-day-2026-12-02');
    await tester.tap(key('ranking-date-apply'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(tester);
    pending.complete(PageResult(items: [rankingDetail(0).artwork]));
    await settleImageWidgets(tester);
    expect(key('ranking-row-synthetic-ranking-0'), findsNothing);
    expect(key('ranking-row-synthetic-ranking-1'), findsOneWidget);
  });

  testWidgets(
    'changing mode starts its own cursor and preserves request date',
    (tester) async {
      final f = await mount(tester, fixture: RankingsFixture(pageSize: 2));
      await manualDate(tester, '2026-12-02');
      final day = FeedQuery.ranking(mode: RankingMode.day, date: '2026-12-02');
      await f.container.read(artworkFeedProvider(day).notifier).loadMore();
      await settleImageWidgets(tester);
      expect(f.artworks.calls.last.$2, isNotNull);
      expect(f.container.read(artworkFeedProvider(day)).items, hasLength(4));
      await tap(tester, 'ranking-mode-1');
      expect(
        f.artworks.calls.last.$1,
        FeedQuery.ranking(mode: RankingMode.week, date: '2026-12-02'),
      );
      expect(f.artworks.calls.last.$2, isNull);
      expect(find.text('首项'), findsOneWidget);
    },
  );

  testWidgets('featured title and author open separate destinations', (
    tester,
  ) async {
    final f = await mount(tester);
    final router = f.container.read(appRouterProvider);
    await tester.tap(find.text('车站暮色').first);
    await settleImageWidgets(tester);
    expect(find.byType(ArtworkDetailPage), findsOneWidget);
    router.pop();
    await settleImageWidgets(tester);
    await tap(tester, 'ranking-artist-synthetic-ranking-0');
    expect(
      tester.widget<ArtistPage>(find.byType(ArtistPage)).artistId,
      'synthetic-rank-author-0',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('initial failure retries into ranking rows', (tester) async {
    final f = RankingsFixture()..artworks.failInitial = true;
    await mount(tester, fixture: f);
    expect(find.text('作品加载失败'), findsOneWidget);
    f.artworks.failInitial = false;
    await tester.tap(find.text('重试'));
    await settleImageWidgets(tester);
    expect(key('ranking-row-synthetic-ranking-0'), findsOneWidget);
  });

  testWidgets(
    'refresh and append failures keep rows and retry the same query',
    (tester) async {
      final f = await mount(tester, fixture: RankingsFixture(pageSize: 2));
      final query = FeedQuery.ranking(mode: RankingMode.day);
      final controller = f.container.read(artworkFeedProvider(query).notifier);
      f.artworks.failInitial = true;
      await controller.refresh();
      await settleImageWidgets(tester);
      expect(find.text('重试刷新'), findsOneWidget);
      expect(key('ranking-row-synthetic-ranking-0'), findsOneWidget);
      f.artworks.failInitial = false;
      await tester.tap(find.text('重试刷新'));
      await settleImageWidgets(tester);
      f.artworks.failMore = true;
      await controller.loadMore();
      await settleImageWidgets(tester);
      expect(find.text('重试加载更多'), findsOneWidget);
      final failedCursor = f.artworks.calls.last.$2;
      f.artworks.failMore = false;
      await tester.tap(find.text('重试加载更多'));
      await settleImageWidgets(tester);
      expect(f.artworks.calls.last.$2, same(failedCursor));
      expect(f.container.read(artworkFeedProvider(query)).items, hasLength(4));
    },
  );

  testWidgets('empty page has manual continuation and no automatic drain', (
    tester,
  ) async {
    final f = RankingsFixture();
    f.artworks.onRanking = (q, c, s) async => c == null
        ? PageResult(items: [], nextCursor: const EmptyCursor())
        : PageResult(items: [rankingDetail(2).artwork]);
    await mount(tester, fixture: f);
    expect(find.text('这期榜单暂无作品'), findsNothing);
    expect(find.text('已加载结果中暂无匹配'), findsOneWidget);
    expect(key('ranking-empty-action'), findsNothing);
    expect(f.artworks.calls, hasLength(1));
    await tester.tap(find.text('继续加载'));
    await settleImageWidgets(tester);
    expect(f.artworks.calls, hasLength(2));
    expect(key('ranking-row-synthetic-ranking-2'), findsOneWidget);
  });

  testWidgets('snapshot retains notice and disables cursor continuation', (
    tester,
  ) async {
    final f = RankingsFixture();
    f.artworks.onRanking = (q, c, s) async => PageResult(
      items: [rankingDetail(0).artwork],
      nextCursor: const EmptyCursor(),
      snapshotSavedAt: DateTime.utc(2026, 12, 1),
    );
    await mount(tester, fixture: f);
    expect(find.text('正在显示本地快照'), findsOneWidget);
    expect(find.text('加载更多'), findsNothing);
    expect(find.text('继续加载'), findsNothing);
    expect(key('ranking-row-synthetic-ranking-0'), findsOneWidget);
  });

  testWidgets(
    'bookmark, author and detail remain independent with query round trip',
    (tester) async {
      final f = await mount(tester);
      await manualDate(tester, '2026-12-02');
      await tap(tester, 'bookmark-synthetic-ranking-0');
      expect(
        f.container.read(bookmarkProvider('synthetic-ranking-0')).isBookmarked,
        isTrue,
      );
      final router = f.container.read(appRouterProvider);
      expect(router.routeInformationProvider.value.uri.path, '/rankings');
      await tap(tester, 'ranking-artist-synthetic-ranking-1');
      expect(
        tester.widget<ArtistPage>(find.byType(ArtistPage)).artistId,
        'synthetic-rank-author-1',
      );
      router.pop();
      await settleImageWidgets(tester);
      await tap(tester, 'ranking-thumb-synthetic-ranking-1');
      expect(
        tester
            .widget<ArtworkDetailPage>(find.byType(ArtworkDetailPage))
            .artworkId,
        'synthetic-ranking-1',
      );
      router.pop();
      await settleImageWidgets(tester);
      expect(find.text('2026年12月2日'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unknown metadata and filtered positions do not invent rank or counts',
    (tester) async {
      final f = RankingsFixture(
        details: [
          rankingDetail(0, ai: true),
          rankingDetail(1, missing: true),
          rankingDetail(2),
        ],
      );
      f.controls.value = LocalContentControls(hideAi: true);
      await mount(tester, fixture: f);
      expect(key('ranking-row-synthetic-ranking-0'), findsNothing);
      final row = key('ranking-row-synthetic-ranking-1');
      expect(
        find.descendant(of: row, matching: find.text('首项')),
        findsOneWidget,
      );
      expect(find.descendant(of: row, matching: find.text('0')), findsNothing);
      expect(find.textContaining('TOP'), findsNothing);
      expect(find.text('未命名作品'), findsOneWidget);
      expect(
        tester.widget<InkWell>(key('ranking-artist-synthetic-ranking-1')).onTap,
        isNull,
      );
    },
  );

  testWidgets('compact ranking previews do not resolve hidden artwork images', (
    tester,
  ) async {
    final f = RankingsFixture(details: [rankingDetail(0), rankingDetail(1)]);
    f.controls.value = LocalContentControls(
      rules: [HiddenContentRule(kind: HiddenContentKind.tag, value: '原创')],
    );
    await mount(tester, fixture: f);
    expect(find.byType(ArtworkImage), findsNWidgets(2));
    for (final row in [
      'ranking-row-synthetic-ranking-0',
      'ranking-row-synthetic-ranking-1',
    ]) {
      expect(
        find.descendant(of: key(row), matching: find.byType(AppImage)),
        findsNothing,
      );
    }
    expect(find.byIcon(Icons.visibility_off_outlined), findsNWidgets(2));
  });

  testWidgets('narrow double text dark calendar and keyboard remain operable', (
    tester,
  ) async {
    final f = await mount(tester, large: true);
    await manualDate(tester, '2026-08-31');
    await tap(tester, 'ranking-date');
    // August has six rows; the final day remains reachable inside the sheet.
    await tap(tester, 'ranking-day-2026-08-31');
    await tap(tester, 'ranking-date-input-toggle');
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pump();
    await tester.enterText(key('ranking-date-input'), '2026-08-30');
    await tester.pump();
    final editable = tester.getRect(find.byType(EditableText));
    expect(editable.top, greaterThanOrEqualTo(44));
    expect(
      editable.bottom,
      lessThanOrEqualTo(tester.getRect(key('ranking-date-apply')).top),
    );
    expect(find.byType(EditableText).hitTestable(), findsOneWidget);
    await tap(tester, 'ranking-date-apply');
    expect(f.artworks.calls.last.$1.date, '2026-08-30');
    tester.view.resetViewInsets();
    await settleImageWidgets(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'calendar and bookmark expose selected state and sufficient hit targets',
    (tester) async {
      final handle = tester.ensureSemantics();
      await mount(tester);
      expect(
        tester.getSize(key('bookmark-synthetic-ranking-0')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await tap(tester, 'ranking-date');
      expect(
        tester.getSize(key('ranking-day-2026-12-02')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await tap(tester, 'ranking-day-2026-12-02');
      expect(
        tester
            .getSemantics(key('ranking-day-2026-12-02'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
      expect(
        tester.getSize(key('ranking-date-close')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
    },
  );
}

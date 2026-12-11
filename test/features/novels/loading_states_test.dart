import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/shared/widgets/app_loading.dart';

import '../../support/loading_states_fakes.dart';
import '../../support/novel_detail_fakes.dart';

void main() {
  testWidgets('Y2 list skeleton announces once and becomes real rows', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    final gate = Completer<PageResult<Novel>>();
    final f = await mountLoading(
      t,
      fixture: LoadingFixture(
        remote: LoadingNovels()..recommendationGate = gate,
      ),
    );
    expect(ls('novel-list-skeleton'), findsOneWidget);
    expect(find.bySemanticsLabel('正在加载小说列表'), findsOneWidget);
    semantics.dispose();
    expect(ls('novel-list-end'), findsNothing);
    expect(ls('nf-more'), findsNothing);
    expect(f.images.loaded, isEmpty);
    await t.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh();
    expect(f.remote.calls, hasLength(1));
    gate.complete(PageResult(items: f.remote.recommended));
    await loadingPump(t);
    expect(ls('novel-list-skeleton'), findsNothing);
    expect(ls('search-novel-row-810001'), findsOneWidget);
    expect(ls('novel-list-end'), findsOneWidget);
  });

  testWidgets('Y2 initial error removes skeleton and retry restores it', (
    t,
  ) async {
    final f = await mountLoading(
      t,
      fixture: LoadingFixture(remote: LoadingNovels()..failRecommended = true),
    );
    expect(ls('novel-list-skeleton'), findsNothing);
    expect(ls('novel-list-end'), findsNothing);
    final gate = f.remote.recommendationGate = Completer<PageResult<Novel>>();
    await t.tap(find.text('重试'));
    await loadingPump(t);
    expect(ls('novel-list-skeleton'), findsOneWidget);
    expect(f.remote.calls, hasLength(2));
    gate.complete(PageResult(items: f.remote.recommended));
    await loadingPump(t);
    expect(ls('search-novel-row-810001'), findsOneWidget);
  });

  testWidgets(
    'Y2 refresh retains rows and cursor and suppresses duplicate refresh',
    (t) async {
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(remote: LoadingNovels()..hasMore = true),
      );
      final element = t.element(ls('search-novel-row-810001'));
      final gate = f.remote.recommendationGate = Completer<PageResult<Novel>>();
      final callback = t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh;
      final pending = callback();
      await loadingPump(t);
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      expect(f.remote.calls, hasLength(2));
      expect(ls('novel-list-refreshing'), findsOneWidget);
      expect(ls('novel-list-retained'), findsOneWidget);
      expect(ls('novel-list-skeleton'), findsNothing);
      expect(ls('nf-more'), findsNothing);
      expect(t.element(ls('search-novel-row-810001')), same(element));
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).nextCursor,
        same(f.remote.cursor),
      );
      gate.complete(
        PageResult(
          items: [detailSample(id: '810009', title: '替换后')],
        ),
      );
      await pending;
      await loadingPump(t);
      expect(ls('search-novel-row-810001'), findsNothing);
      expect(ls('search-novel-row-810009'), findsOneWidget);
      expect(ls('novel-list-end'), findsOneWidget);
    },
  );

  testWidgets(
    'Y2 refresh failure keeps data and offers retry without false end',
    (t) async {
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(remote: LoadingNovels()..hasMore = true),
      );
      f.remote.failRecommended = true;
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await loadingPump(t);
      expect(ls('search-novel-row-810001'), findsOneWidget);
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).nextCursor,
        same(f.remote.cursor),
      );
      expect(ls('novel-list-refreshing'), findsNothing);
      expect(ls('novel-list-end'), findsNothing);
      expect(find.text('重试'), findsOneWidget);
      f.remote.failRecommended = false;
      await t.tap(find.text('重试'));
      await loadingPump(t);
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).refreshError,
        isNull,
      );
    },
  );

  testWidgets(
    'Y2 append keeps rows deduplicates repeated clicks and reaches end',
    (t) async {
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(remote: LoadingNovels()..hasMore = true),
      );
      final gate = f.remote.appendGate = Completer<PageResult<Novel>>();
      await t.tap(ls('nf-more'));
      await loadingPump(t);
      final controller = f.container.read(
        novelFeedProvider(loadingQuery).notifier,
      );
      final repeated = controller.loadMore();
      expect(f.remote.calls, hasLength(2));
      expect(ls('novel-list-appending'), findsOneWidget);
      expect(ls('search-novel-row-810001'), findsOneWidget);
      expect(ls('nf-more'), findsNothing);
      expect(ls('novel-list-end'), findsNothing);
      gate.complete(PageResult(items: f.remote.appended));
      await repeated;
      await loadingPump(t);
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).items,
        hasLength(5),
      );
      expect(ls('novel-list-end'), findsOneWidget);
    },
  );

  testWidgets(
    'Y2 append failure retries same cursor and preserves loaded rows',
    (t) async {
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(
          remote: LoadingNovels()
            ..hasMore = true
            ..failMore = true,
        ),
      );
      await t.tap(ls('nf-more'));
      await loadingPump(t);
      expect(ls('novel-list-appending'), findsNothing);
      expect(ls('novel-list-end'), findsNothing);
      expect(ls('search-novel-row-810001'), findsOneWidget);
      expect(find.text('重试加载更多'), findsOneWidget);
      f.remote.failMore = false;
      await t.tap(ls('nf-more'));
      await loadingPump(t);
      expect(f.remote.calls.last.cursor, same(f.remote.calls[1].cursor));
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).items,
        hasLength(5),
      );
    },
  );

  testWidgets('Y2 successful empty result never claims end of a loaded list', (
    t,
  ) async {
    await mountLoading(
      t,
      fixture: LoadingFixture(remote: LoadingNovels()..recommended = []),
    );
    expect(ls('novel-list-skeleton'), findsNothing);
    expect(ls('novel-list-end'), findsNothing);
    expect(ls('nf-more'), findsNothing);
  });

  testWidgets('Y2 empty page with cursor waits for manual continuation', (
    t,
  ) async {
    final f = await mountLoading(
      t,
      fixture: LoadingFixture(
        remote: LoadingNovels()
          ..recommended = []
          ..hasMore = true,
      ),
    );
    expect(ls('nf-more'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -400));
    await loadingPump(t);
    expect(f.remote.calls, hasLength(1));
    expect(ls('novel-list-end'), findsNothing);
    await t.tap(ls('nf-more'));
    await loadingPump(t);
    expect(ls('search-novel-row-810004'), findsOneWidget);
  });

  testWidgets('Y2 looping cursor shows restart instead of end', (t) async {
    final f = await mountLoading(
      t,
      fixture: LoadingFixture(
        remote: LoadingNovels()
          ..hasMore = true
          ..loop = true,
      ),
    );
    await t.tap(ls('nf-more'));
    await loadingPump(t);
    expect(
      f.container.read(novelFeedProvider(loadingQuery)).cursorLoopDetected,
      true,
    );
    expect(ls('nf-restart'), findsOneWidget);
    expect(ls('novel-list-end'), findsNothing);
  });

  for (final identity in ['account', 'user', 'repository']) {
    testWidgets('Y2 pending list ignores old $identity result', (t) async {
      final old = Completer<PageResult<Novel>>(),
          next = Completer<PageResult<Novel>>();
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(
          remote: LoadingNovels()..recommendationGate = old,
        ),
      );
      final signal = f.remote.calls.single.signal;
      f.change(identity);
      f.remote.recommendationGate = next;
      await loadingPump(t);
      expect(signal!.isCancelled, true);
      old.complete(
        PageResult(
          items: [detailSample(id: '999999', title: '旧结果')],
        ),
      );
      await loadingPump(t);
      expect(ls('novel-list-skeleton'), findsOneWidget);
      expect(find.text('旧结果'), findsNothing);
      next.complete(PageResult(items: f.remote.recommended));
      await loadingPump(t);
      expect(ls('search-novel-row-810001'), findsOneWidget);
    });
  }

  testWidgets(
    'Y2 bounded list timeout clears skeleton and ignores late success',
    (t) async {
      final gate = Completer<PageResult<Novel>>();
      final f = await mountLoading(
        t,
        fixture: LoadingFixture(
          remote: LoadingNovels()..recommendationGate = gate,
        ),
      );
      await t.pump(const Duration(seconds: 21));
      await loadingPump(t);
      expect(ls('novel-list-skeleton'), findsNothing);
      expect(
        f.container.read(novelFeedProvider(loadingQuery)).initialError?.kind,
        AppFailureKind.timeout,
      );
      gate.complete(PageResult(items: f.remote.recommended));
      await loadingPump(t);
      expect(ls('search-novel-row-810001'), findsNothing);
      expect(ls('novel-list-end'), findsNothing);
    },
  );

  testWidgets(
    'Y2 detail skeleton blocks actions and starts no dependent reads',
    (t) async {
      final gate = Completer<Novel>();
      final f = await mountLoading(
        t,
        route: '/novels/810001',
        fixture: LoadingFixture(remote: LoadingNovels()..detailGate = gate),
      );
      expect(ls('novel-detail-skeleton'), findsOneWidget);
      expect(ls('novel-detail-skeleton-bottom'), findsOneWidget);
      expect(ls('novel-read'), findsNothing);
      expect(f.remote.calls, isEmpty);
      expect(f.remote.seriesSignals, isEmpty);
      expect(f.images.loaded, isEmpty);
      expect(f.local.library.entries, isEmpty);
      expect(
        t
            .widgetList<IconButton>(find.byType(IconButton))
            .where((b) => b.onPressed != null),
        hasLength(1),
      );
      await t.tap(find.byTooltip('返回'));
      await loadingPump(t);
      await t.pump(const Duration(milliseconds: 400));
      gate.complete(detailSample());
      await loadingPump(t);
      expect(find.text('synthetic novel discovery'), findsOneWidget);
      expect(f.remote.calls, isEmpty);
    },
  );

  testWidgets('Y2 detail resolves to gated real content and live read action', (
    t,
  ) async {
    final gate = Completer<Novel>();
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..detailGate = gate),
    );
    gate.complete(detailSample());
    await loadingPump(t);
    expect(ls('novel-detail-skeleton'), findsNothing);
    expect(ls('novel-detail-cover'), findsOneWidget);
    await t.tap(ls('novel-read'));
    await loadingPump(t);
    expect(find.text('synthetic reader'), findsOneWidget);
    expect(f.remote.documentCalls, 0);
  });

  testWidgets('Y2 pending detail ignores old account content', (t) async {
    final old = Completer<Novel>(), next = Completer<Novel>();
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..detailGate = old),
    );
    final signal = f.remote.lastCancellation;
    f.remote.detailGate = next;
    f.change('account');
    await loadingPump(t);
    old.complete(detailSample(title: '旧详情'));
    await loadingPump(t);
    expect(signal!.isCancelled, true);
    expect(ls('novel-detail-skeleton'), findsOneWidget);
    expect(find.text('旧详情'), findsNothing);
    next.complete(detailSample());
    await loadingPump(t);
    expect(ls('novel-read'), findsOneWidget);
  });

  testWidgets(
    'Y2 local author skeleton keeps detail chapters and read available',
    (t) async {
      final gate = Completer<PageResult<Novel>>();
      final f = await mountLoading(
        t,
        route: '/novels/810001',
        fixture: LoadingFixture(remote: LoadingNovels()..othersGate = gate),
      );
      await t.ensureVisible(ls('novel-others-skeleton'));
      await loadingPump(t);
      expect(ls('novel-detail-skeleton'), findsNothing);
      expect(ls('novel-others-skeleton'), findsOneWidget);
      expect(ls('novel-chapter-810002'), findsOneWidget);
      expect(ls('novel-read'), findsOneWidget);
      expect(ls('novel-author-others'), findsNothing);
      gate.complete(PageResult(items: f.remote.novels));
      await loadingPump(t);
      expect(ls('novel-others-skeleton'), findsNothing);
      expect(ls('novel-author-others'), findsOneWidget);
      expect(f.remote.detailCalls, 1);
    },
  );

  testWidgets('Y2 failed author module retries locally through its skeleton', (
    t,
  ) async {
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..failFeed = true),
    );
    final gate = f.remote.othersGate = Completer<PageResult<Novel>>();
    await t.ensureVisible(ls('novel-others-retry'));
    await t.tap(ls('novel-others-retry'));
    await loadingPump(t);
    expect(ls('novel-others-skeleton'), findsOneWidget);
    expect(ls('novel-read'), findsOneWidget);
    gate.complete(PageResult(items: f.remote.novels));
    await loadingPump(t);
    expect(ls('novel-others-retry'), findsNothing);
    expect(f.remote.detailCalls, 1);
    expect(f.remote.seriesSignals, hasLength(1));
  });

  testWidgets('Y2 chapter skeleton is independent of detail and author works', (
    t,
  ) async {
    final gate = Completer<NovelSeriesResult>();
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..seriesGate = gate),
    );
    expect(ls('novel-chapter-skeleton-0'), findsOneWidget);
    expect(ls('novel-read'), findsOneWidget);
    expect(ls('novel-detail-skeleton'), findsNothing);
    gate.complete(
      NovelSeriesResult(
        const NovelSeries(id: '810200', title: '合成旅途'),
        PageResult(items: f.remote.novels.take(3).toList()),
      ),
    );
    await loadingPump(t);
    expect(ls('novel-chapter-skeleton-0'), findsNothing);
    expect(ls('novel-chapter-810002'), findsOneWidget);
    expect(f.remote.detailCalls, 1);
  });

  testWidgets('Y2 hidden metadata never exposes skeleton as a real module', (
    t,
  ) async {
    final gate = Completer<Novel>();
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..detailGate = gate),
    );
    gate.complete(detailSample(visible: false));
    await loadingPump(t);
    expect(ls('novel-detail-skeleton'), findsNothing);
    expect(ls('novel-read'), findsNothing);
    expect(f.images.loaded, isEmpty);
    expect(f.remote.calls, isEmpty);
  });

  testWidgets('Y2 retrying failed chapters exposes pending local skeleton', (
    t,
  ) async {
    final f = await mountLoading(
      t,
      route: '/novels/810001',
      fixture: LoadingFixture(remote: LoadingNovels()..failSeries = true),
    );
    final gate = f.remote.seriesGate = Completer<NovelSeriesResult>();
    await t.ensureVisible(ls('novel-series-retry'));
    await t.tap(ls('novel-series-retry'));
    await loadingPump(t);
    expect(ls('novel-series-retry'), findsNothing);
    expect(ls('novel-chapter-skeleton-0'), findsOneWidget);
    expect(ls('novel-read'), findsOneWidget);
    gate.complete(
      NovelSeriesResult(
        const NovelSeries(id: '810200', title: '合成旅途'),
        PageResult(items: f.remote.novels.take(3).toList()),
      ),
    );
    await loadingPump(t);
    expect(ls('novel-chapter-skeleton-0'), findsNothing);
    expect(ls('novel-chapter-810002'), findsOneWidget);
    expect(f.remote.detailCalls, 1);
    expect(f.remote.seriesSignals, hasLength(2));
  });

  testWidgets('Y2 home keeps navigation while artwork metadata is pending', (
    t,
  ) async {
    final f = LoadingFixture();
    f.artworks.gate = Completer<PageResult<Artwork>>();
    await mountLoading(t, fixture: f, route: '/home');
    expect(ls('home-loading-skeleton'), findsOneWidget);
    expect(ls('home-category-recommended'), findsOneWidget);
    expect(f.images.loaded, isEmpty);
    f.artworks.gate!.complete(PageResult(items: []));
    await loadingPump(t);
    expect(ls('home-loading-skeleton'), findsNothing);
    expect(f.artworks.calls, 1);
  });

  testWidgets('Y2 home skeleton follows column and pure image preferences', (
    t,
  ) async {
    final f = LoadingFixture();
    f.artworks.gate = Completer<PageResult<Artwork>>();
    await mountLoading(t, fixture: f, route: '/home');
    final p = f.container.read(appPreferencesProvider).value;
    await f.container
        .read(appPreferencesProvider.notifier)
        .update(
          p.copyWith(
            artworkDisplay: p.artworkDisplay.copyWith(
              compactColumns: 3,
              pureImages: true,
            ),
          ),
        );
    await loadingPump(t);
    expect(ls('home-skeleton-image-2-0'), findsOneWidget);
    expect(ls('home-skeleton-image-3-0'), findsNothing);
    expect(f.artworks.calls, 1);
  });

  for (final route in ['/home', '/novels/recommended', '/novels/810001']) {
    testWidgets('Y2 dark narrow large text loading remains usable $route', (
      t,
    ) async {
      final f = LoadingFixture();
      f.artworks.gate = Completer<PageResult<Artwork>>();
      f.remote.recommendationGate = Completer<PageResult<Novel>>();
      f.remote.detailGate = Completer<Novel>();
      await mountLoading(t, fixture: f, route: route, dark: true, large: true);
      expect(t.takeException(), isNull);
      expect(find.byType(AppSkeleton), findsWidgets);
      final vertical = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      final position = t.state<ScrollableState>(vertical).position;
      await t.drag(vertical, const Offset(0, -250));
      await loadingPump(t);
      if (position.maxScrollExtent > 0) expect(position.pixels, greaterThan(0));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Y2 reduced motion refresh announces status without spinner', (
    t,
  ) async {
    final f = await mountLoading(t);
    final gate = f.remote.recommendationGate = Completer<PageResult<Novel>>();
    unawaited(
      t.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh(),
    );
    await loadingPump(t);
    expect(ls('novel-list-refreshing'), findsOneWidget);
    expect(
      find.descendant(
        of: ls('novel-list-refreshing'),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
    gate.complete(PageResult(items: f.remote.recommended));
    await loadingPump(t);
  });
}

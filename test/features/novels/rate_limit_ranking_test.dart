import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_ranking_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/image_loading.dart';
import '../../support/novel_ranking_fakes.dart';
import '../../support/rate_limit_fakes.dart';

void main() {
  Future<RankingFixture> mount(WidgetTester t, {bool large = false}) async {
    final f = RankingFixture(remote: LimitedRanking()..hasMore = true);
    await f.mount(t, date: '2026-12-02', large: large);
    addTearDown(() => f.dispose(t));
    return f;
  }

  testWidgets(
    'refresh 429 preserves content cursor and snapshot; expiry only unlocks manual retry',
    (t) async {
      final f = await mount(t);
      final p = novelRankingFeedProvider(f.query);
      final initial = f.container.read(p);
      (f.remote as LimitedRanking).limit = syntheticRateLimit;
      await f.container.read(p.notifier).refresh();
      await t.pumpAndSettle();
      expect(nr('nr-rate-refresh'), findsOneWidget);
      expect(nr('nr-more'), findsNothing);
      expect(f.container.read(p).items, initial.items);
      expect(f.container.read(p).nextCursor, same(initial.nextCursor));
      expect(f.container.read(p).snapshotSavedAt, initial.snapshotSavedAt);
      await f.container.read(p.notifier).refresh();
      await f.container.read(p.notifier).loadMore();
      expect(f.remote.queries, hasLength(2));
      expect(f.container.read(p).loadMoreError, isNull);
      f.now = f.now.add(const Duration(seconds: 42));
      await t.pump(const Duration(seconds: 1));
      expect(f.remote.queries, hasLength(2));
      (f.remote as LimitedRanking).limit = null;
      await nrTap(t, 'nr-rate-refresh-retry');
      expect(f.remote.queries, hasLength(3));
      expect(f.remote.cursors.last, isNull);
      expect(nr('nr-rate-refresh'), findsNothing);
    },
  );
  testWidgets(
    'append retry preserves scroll and repeats only the failed next cursor',
    (t) async {
      final f = await mount(t);
      final p = novelRankingFeedProvider(f.query);
      final first = f.container.read(p);
      final remote = f.remote as LimitedRanking;
      remote.onlyMore = true;
      remote.limit = syntheticRateLimit;
      await nrTap(t, 'nr-more');
      expect(f.container.read(p).items, first.items);
      expect(f.container.read(p).nextCursor, same(first.nextCursor));
      await t.scrollUntilVisible(
        nr('nr-rate-append'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      final scroll = t
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      final offset = scroll.pixels;
      expect(
        t.widget<TextButton>(nr('nr-rate-append-retry')).onPressed,
        isNull,
      );
      expect(nr('nr-more'), findsNothing);
      f.now = f.now.add(const Duration(seconds: 42));
      await t.pump(const Duration(seconds: 1));
      expect(scroll.pixels, offset);
      expect(remote.queries, hasLength(2));
      remote.limit = null;
      await nrTap(t, 'nr-rate-append-retry');
      expect(remote.cursors, [null, first.nextCursor, first.nextCursor]);
      expect(f.container.read(p).items.length, greaterThan(first.items.length));
      expect(nr('nr-rate-append'), findsNothing);
    },
  );
  testWidgets(
    'mode date and alternate ranking provider share one retained wait',
    (t) async {
      final f = await mount(t);
      final remote = f.remote as LimitedRanking;
      remote.limit = syntheticRateLimit;
      await f.container
          .read(novelRankingFeedProvider(f.query).notifier)
          .refresh();
      await t.pumpAndSettle();
      await nrTap(t, 'nr-mode-week');
      expect(remote.queries, hasLength(2));
      expect(nr('nr-rate-initial-retry'), findsOneWidget);
      const alt = NovelQuery(
        kind: NovelFeedKind.ranking,
        ranking: NovelRanking.month,
        date: '2026-12-01',
      );
      final sub = f.container.listen(novelFeedProvider(alt), (_, _) {});
      await t.pump();
      await t.pump();
      expect(
        f.container.read(novelFeedProvider(alt)).initialError?.kind,
        AppFailureKind.rateLimited,
      );
      expect(remote.queries, hasLength(2));
      f.now = f.now.add(const Duration(seconds: 60));
      await nrTap(t, 'nr-mode-month');
      expect(remote.queries, hasLength(2));
      sub.close();
    },
  );
  testWidgets(
    'unknown wait retry remains explicit and does not invent seconds',
    (t) async {
      final f = await mount(t);
      final remote = f.remote as LimitedRanking;
      remote.limit = const AppFailure(AppFailureKind.rateLimited);
      await f.container
          .read(novelRankingFeedProvider(f.query).notifier)
          .refresh();
      await t.pumpAndSettle();
      expect(find.textContaining('秒后'), findsNothing);
      expect(
        t.widget<TextButton>(nr('nr-rate-refresh-retry')).onPressed,
        isNotNull,
      );
      await t.pump(const Duration(minutes: 2));
      expect(remote.queries, hasLength(2));
      remote.limit = null;
      await nrTap(t, 'nr-rate-refresh-retry');
      expect(remote.queries, hasLength(3));
    },
  );
  testWidgets('late old account failure cannot limit the replacement account', (
    t,
  ) async {
    final f = await mount(t);
    final old = f.remote;
    final response = Completer<PageResult<Novel>>();
    old.gate = response;
    final pending = f.container
        .read(novelRankingFeedProvider(f.query).notifier)
        .refresh();
    f.change('account');
    old.gate = null;
    await settleImageWidgets(t);
    response.completeError(syntheticRateLimit);
    await t.pump();
    await pending;
    expect(
      f.container.read(novelRankingFeedProvider(f.query)).initialError,
      isNull,
    );
  });
  testWidgets('large text inline rate-limit feedback does not overflow', (
    t,
  ) async {
    final f = await mount(t, large: true);
    (f.remote as LimitedRanking).limit = syntheticRateLimit;
    await f.container
        .read(novelRankingFeedProvider(f.query).notifier)
        .refresh();
    await t.pumpAndSettle();
    await t.ensureVisible(nr('nr-rate-refresh'));
    expect(t.takeException(), isNull);
    expect(nr('nr-rate-refresh-retry'), findsOneWidget);
  });
}

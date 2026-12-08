import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_ranking_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/novel_ranking_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets('U1 append timeout keeps prior rows and saved cursor for retry', (
    t,
  ) async {
    final r = RankingRemote()..hasMore = true;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    final gate = Completer<PageResult<Novel>>();
    r.gate = gate;
    await t.tap(nr('nr-more'));
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(r.signals.last!.isCancelled, isTrue);
    expect(nr('nr-hero-830001'), findsOneWidget);
    expect(find.text('追加失败 · 点击重试'), findsOneWidget);
    gate.complete(PageResult(items: [rankNovel(9)]));
    await settleImageWidgets(t);
    expect(
      f.container
          .read(novelRankingFeedProvider(f.query))
          .items
          .any((n) => n.id == '830009'),
      isFalse,
    );
    r.gate = null;
    await nrTap(t, 'nr-more');
    expect(r.cursors, [null, r.cursor, r.cursor]);
    expect(f.container.read(novelRankingFeedProvider(f.query)).items.length, 8);
  });
  testWidgets('U1 concurrent append actions share one outstanding request', (
    t,
  ) async {
    final r = RankingRemote()..hasMore = true;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    final gate = Completer<PageResult<Novel>>();
    r.gate = gate;
    final c = f.container.read(novelRankingFeedProvider(f.query).notifier);
    final first = c.loadMore(), second = c.loadMore();
    await t.pump();
    expect(r.queries.length, 2);
    gate.complete(PageResult(items: [rankNovel(8)]));
    await Future.wait([first, second]);
    await settleImageWidgets(t);
    expect(f.container.read(novelRankingFeedProvider(f.query)).items.length, 8);
  });
  testWidgets('U1 latest day uses no invented date rank or chapter count', (
    t,
  ) async {
    final f = await mountRanking(t);
    expect(f.query.kind, NovelFeedKind.ranking);
    expect(f.query.ranking, NovelRanking.day);
    expect(f.query.date, isNull);
    expect(find.text('最新榜单'), findsOneWidget);
    expect(find.textContaining('TOP'), findsNothing);
    expect(find.textContaining('章'), findsNothing);
    expect(find.text('序号 01'), findsOneWidget);
  });
  for (final mode in NovelRanking.values) {
    testWidgets('U1 ${mode.name} keeps the exact selected date', (t) async {
      final f = await mountRanking(t, date: '2026-12-02');
      await nrTap(t, 'nr-mode-${mode.name}');
      expect(f.query.ranking, mode);
      expect(f.query.date, '2026-12-02');
    });
  }
  testWidgets('U1 selecting active mode does not refetch', (t) async {
    final f = await mountRanking(t);
    await nrTap(t, 'nr-mode-day');
    expect(f.remote.queries.length, 1);
  });
  testWidgets(
    'U1 date draft and month browsing do not request before confirmation',
    (t) async {
      final f = await mountRanking(t, date: '2026-12-02');
      await nrTap(t, 'nr-date');
      await nrTap(t, 'nr-day-2026-12-01');
      await nrTap(t, 'nr-month-prev');
      expect(find.text('2026年11月'), findsOneWidget);
      expect(f.remote.queries.length, 1);
      await nrTap(t, 'nr-date-cancel');
      expect(f.query.date, '2026-12-02');
    },
  );
  testWidgets('U1 date apply changes query once and preserves month ranking', (
    t,
  ) async {
    final f = await mountRanking(
      t,
      mode: NovelRanking.month,
      date: '2026-12-02',
    );
    await nrTap(t, 'nr-date');
    await nrTap(t, 'nr-day-2026-12-01');
    await nrTap(t, 'nr-date-apply');
    expect(f.remote.queries.length, 2);
    expect(f.query.date, '2026-12-01');
    expect(f.query.ranking, NovelRanking.month);
  });
  testWidgets('U1 latest action clears the explicit date only when applied', (
    t,
  ) async {
    final f = await mountRanking(t, date: '2026-12-02');
    await nrTap(t, 'nr-date');
    await nrTap(t, 'nr-date-latest');
    expect(f.remote.queries.length, 1);
    await nrTap(t, 'nr-date-apply');
    expect(f.query.date, isNull);
  });
  testWidgets(
    'U1 future days and future month are disabled in Japan calendar',
    (t) async {
      await mountRanking(t, date: '2026-12-02');
      await nrTap(t, 'nr-date');
      expect(t.widget<TextButton>(nr('nr-day-2026-12-09')).onPressed, isNull);
      expect(
        t.widget<TextButton>(nr('nr-day-2026-12-08')).onPressed,
        isNotNull,
      );
      expect(t.widget<IconButton>(nr('nr-month-next')).onPressed, isNull);
      expect(find.textContaining('未发布'), findsOneWidget);
      expect(find.textContaining('未发布').hitTestable(), findsOneWidget);
      expect(nr('nr-date-latest').hitTestable(), findsOneWidget);
    },
  );
  test(
    'U1 date validator handles Japan boundary leap days and invalid values',
    () {
      final now = DateTime.utc(2026, 12, 7, 15);
      expect(checkedNovelRankingDate('2026-12-08', now), '2026-12-08');
      for (final value in [
        '2026-12-09',
        '2026-02-29',
        '2026-2-01',
        '2006-12-01',
      ]) {
        expect(checkedNovelRankingDate(value, now), isNull);
      }
      expect(checkedNovelRankingDate('2024-02-29', now), '2024-02-29');
    },
  );
  testWidgets('U1 invalid initial date falls back to latest', (t) async {
    final f = await mountRanking(t, date: '2026-02-30');
    expect(f.query.date, isNull);
  });
  testWidgets('U1 empty ranking changes date through explicit action', (
    t,
  ) async {
    final f = await mountRanking(
      t,
      fixture: RankingFixture(remote: RankingRemote()..rows = []),
      date: '2026-12-02',
    );
    expect(find.text('所选榜单暂无内容'), findsOneWidget);
    await nrTap(t, 'nr-primary');
    await nrTap(t, 'nr-day-2026-12-01');
    await nrTap(t, 'nr-date-apply');
    expect(f.query.date, '2026-12-01');
  });
  testWidgets('U1 initial failure retries the preserved query', (t) async {
    final r = RankingRemote()..fail = true;
    final f = await mountRanking(
      t,
      fixture: RankingFixture(remote: r),
      mode: NovelRanking.weekRookie,
      date: '2026-12-02',
    );
    expect(find.text('榜单加载失败'), findsOneWidget);
    r.fail = false;
    await nrTap(t, 'nr-primary');
    expect(f.query.ranking, NovelRanking.weekRookie);
    expect(f.query.date, '2026-12-02');
    expect(nr('nr-hero-830001'), findsOneWidget);
    expect(r.queries.length, 2);
  });
  testWidgets(
    'U1 append failure retains entries and retries only saved cursor',
    (t) async {
      final r = RankingRemote()
        ..hasMore = true
        ..failMore = true;
      final f = await mountRanking(t, fixture: RankingFixture(remote: r));
      await nrTap(t, 'nr-more');
      expect(nr('nr-hero-830001'), findsOneWidget);
      expect(find.text('追加失败 · 点击重试'), findsOneWidget);
      r.failMore = false;
      await nrTap(t, 'nr-more');
      expect(r.cursors, [null, r.cursor, r.cursor]);
      expect(
        f.container.read(novelRankingFeedProvider(f.query)).items.length,
        8,
      );
    },
  );
  testWidgets('U1 cursor loop stops append until explicit refresh', (t) async {
    final r = RankingRemote()
      ..hasMore = true
      ..loop = true;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    await nrTap(t, 'nr-more');
    expect(
      f.container.read(novelRankingFeedProvider(f.query)).cursorLoopDetected,
      isTrue,
    );
    expect(find.text('分页已停止 · 重新加载'), findsOneWidget);
    await nrTap(t, 'nr-more');
    expect(r.cursors.last, isNull);
  });
  testWidgets('U1 empty page with next cursor waits for manual load', (
    t,
  ) async {
    final r = RankingRemote()
      ..rows = []
      ..hasMore = true;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    expect(r.queries.length, 1);
    await nrTap(t, 'nr-more');
    expect(r.queries.length, 2);
    expect(f.container.read(novelRankingFeedProvider(f.query)).items.length, 2);
  });
  testWidgets('U1 refresh failure keeps prior data and exposes retry', (
    t,
  ) async {
    final r = RankingRemote();
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    r.fail = true;
    await f.container
        .read(novelRankingFeedProvider(f.query).notifier)
        .refresh();
    await settleImageWidgets(t);
    expect(nr('nr-hero-830001'), findsOneWidget);
    expect(nr('nr-refresh-retry'), findsOneWidget);
    r.fail = false;
    await nrTap(t, 'nr-refresh-retry');
    expect(nr('nr-refresh-retry'), findsNothing);
  });
  testWidgets(
    'U1 restricted rows are hidden without renumbering source order',
    (t) async {
      await mountRanking(
        t,
        fixture: RankingFixture(
          remote: RankingRemote()
            ..rows = [rankNovel(1, visible: false), rankNovel(2)],
        ),
      );
      expect(find.text('合成榜单小说 1'), findsNothing);
      expect(nr('nr-hero-830001'), findsNothing);
      expect(find.text('序号 02'), findsOneWidget);
    },
  );
  testWidgets('U1 dynamic content rule hides titles and covers immediately', (
    t,
  ) async {
    final f = await mountRanking(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(HiddenContentRule(kind: HiddenContentKind.tag, value: '合成标签'));
    await settleImageWidgets(t);
    expect(find.textContaining('合成榜单小说'), findsNothing);
    expect(find.text('已加载内容暂不可显示'), findsOneWidget);
  });
  testWidgets('U1 visible novel opens existing detail route', (t) async {
    await mountRanking(t);
    await nrTap(t, 'nr-hero-830001');
    expect(find.text('novel:830001'), findsOneWidget);
  });
  testWidgets('U1 unknown statistics do not render fake zero or chapters', (
    t,
  ) async {
    await mountRanking(
      t,
      fixture: RankingFixture(
        remote: RankingRemote()
          ..rows = [
            rankNovel(1, metadata: false),
            rankNovel(2, metadata: false),
          ],
      ),
    );
    expect(find.text('0'), findsNothing);
    expect(find.textContaining('章'), findsNothing);
    expect(find.textContaining(' 字'), findsNothing);
  });
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('U1 $kind replacement cancels late feed and resets query', (
      t,
    ) async {
      final r = RankingRemote()..gate = Completer<PageResult<Novel>>();
      final f = await mountRanking(
        t,
        fixture: RankingFixture(remote: r),
        mode: NovelRanking.month,
        date: '2026-12-02',
      );
      final signal = r.signals.single;
      final gate = r.gate!;
      r.gate = null;
      f.change(kind);
      await settleImageWidgets(t);
      expect(signal!.isCancelled, isTrue);
      expect(f.query.ranking, NovelRanking.day);
      expect(f.query.date, isNull);
      gate.complete(PageResult(items: [rankNovel(9)]));
      await settleImageWidgets(t);
      expect(find.text('合成榜单小说 9'), findsNothing);
    });
    testWidgets('U1 $kind replacement closes the obsolete date draft', (
      t,
    ) async {
      final f = await mountRanking(
        t,
        mode: NovelRanking.week,
        date: '2026-12-02',
      );
      await nrTap(t, 'nr-date');
      await nrTap(t, 'nr-day-2026-12-01');
      f.change(kind);
      await settleImageWidgets(t);
      expect(nr('nr-date-sheet'), findsNothing);
      expect(f.query.date, isNull);
      expect(f.query.ranking, NovelRanking.day);
    });
  }
  testWidgets('U1 twenty second timeout cancels read and ignores late rows', (
    t,
  ) async {
    final gate = Completer<PageResult<Novel>>();
    final r = RankingRemote()..gate = gate;
    await mountRanking(t, fixture: RankingFixture(remote: r));
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(r.signals.single!.isCancelled, isTrue);
    expect(find.text('榜单加载失败'), findsOneWidget);
    gate.complete(PageResult(items: [rankNovel(9)]));
    await settleImageWidgets(t);
    expect(find.text('合成榜单小说 9'), findsNothing);
  });
  testWidgets('U1 mode change cancels old request and ignores its completion', (
    t,
  ) async {
    final gate = Completer<PageResult<Novel>>();
    final r = RankingRemote()..gate = gate;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    final signal = r.signals.single;
    r.gate = null;
    await nrTap(t, 'nr-mode-week');
    gate.complete(PageResult(items: [rankNovel(9)]));
    await settleImageWidgets(t);
    expect(signal!.isCancelled, isTrue);
    expect(f.query.ranking, NovelRanking.week);
    expect(find.text('合成榜单小说 9'), findsNothing);
  });
  testWidgets('U1 disposal cancels the outstanding request', (t) async {
    final gate = Completer<PageResult<Novel>>();
    final r = RankingRemote()..gate = gate;
    final f = await mountRanking(t, fixture: RankingFixture(remote: r));
    await f.dispose(t);
    expect(r.signals.single!.isCancelled, isTrue);
    gate.complete(PageResult(items: []));
    await t.pump();
    expect(t.takeException(), isNull);
  });
  testWidgets('U1 large text keeps tabs calendar apply and cancel reachable', (
    t,
  ) async {
    await mountRanking(t, large: true, date: '2026-12-02');
    await nrTap(t, 'nr-mode-month');
    await nrTap(t, 'nr-date');
    await nrTap(t, 'nr-day-2026-12-01');
    expect(nr('nr-date-apply').hitTestable(), findsOneWidget);
    expect(nr('nr-date-cancel').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await nrTap(t, 'nr-date-apply');
    expect(t.takeException(), isNull);
  });
  testWidgets('U1 browse entry and back preserve recommendation flow', (
    t,
  ) async {
    final f = await mountRanking(t, browse: true);
    await t.tap(find.byKey(const ValueKey('nd-rankings')));
    await settleImageWidgets(t);
    expect(find.text('小说排行榜'), findsOneWidget);
    expect(f.query.kind, NovelFeedKind.ranking);
    await nrTap(t, 'nr-back');
    expect(find.byKey(const ValueKey('novel-search')), findsOneWidget);
  });
  testWidgets('U1 direct back and recommendation action return to novels', (
    t,
  ) async {
    final f = await mountRanking(t);
    await nrTap(t, 'nr-back');
    expect(find.byKey(const ValueKey('novel-search')), findsOneWidget);
    f.router.go('/novels/rankings');
    await settleImageWidgets(t);
    await nrTap(t, 'nr-recommended');
    expect(find.byKey(const ValueKey('novel-search')), findsOneWidget);
  });
}

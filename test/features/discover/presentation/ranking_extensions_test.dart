import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../../support/image_loading.dart';
import '../../../support/rankings_fakes.dart';

Finder key(String v) => find.byKey(ValueKey(v));
Future<void> tap(WidgetTester t, String v) async {
  await t.ensureVisible(key(v));
  await t.tap(key(v));
  await settleImageWidgets(t);
}

Future<void> enterFilterDate(WidgetTester t, String value) async {
  await tap(t, 'ranking-filter-date');
  await tap(t, 'ranking-date-input-toggle');
  await t.enterText(key('ranking-date-input'), value);
  await tap(t, 'ranking-date-apply');
}

Future<RankingsFixture> mount(
  WidgetTester t, {
  RankingsFixture? fixture,
  bool large = false,
}) async {
  t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final f = fixture ?? RankingsFixture();
  addTearDown(f.dispose);
  if (large) {
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
  }
  f.go('/rankings');
  await t.pumpWidget(f.app());
  await settleImageWidgets(t);
  return f;
}

void main() {
  testWidgets(
    'midyear future months are disabled and year one cannot go back',
    (t) async {
      await mount(
        t,
        fixture: RankingsFixture(clock: () => DateTime.utc(2026, 6, 2)),
      );
      await tap(t, 'ranking-mode-2');
      await tap(t, 'ranking-date');
      expect(t.widget<InkWell>(key('ranking-month-2026-7')).onTap, isNull);
      await tap(t, 'ranking-date-input-toggle');
      await t.enterText(key('ranking-date-input'), '0001-01-01');
      await tap(t, 'ranking-date-input-toggle');
      expect(t.widget<IconButton>(key('ranking-prev-month')).onPressed, isNull);
      await tap(t, 'ranking-date-apply');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'AI ranking preserves exact date, actual AI labels and multipage metadata',
    (t) async {
      final f = await mount(
        t,
        fixture: RankingsFixture(
          details: [rankingDetail(0, ai: true, pageCount: 8), rankingDetail(1)],
        ),
      );
      await tap(t, 'ranking-mode-2');
      await tap(t, 'ranking-date');
      await tap(t, 'ranking-date-input-toggle');
      await t.enterText(key('ranking-date-input'), '2026-11-30');
      await tap(t, 'ranking-date-apply');
      await tap(t, 'ranking-mode-5');
      expect(f.artworks.calls.last.$1.mode, RankingMode.dayAi);
      expect(f.artworks.calls.last.$1.date, '2026-11-30');
      expect(key('ranking-pages-synthetic-ranking-0'), findsOneWidget);
      expect(key('ranking-row-synthetic-ranking-1'), findsNothing);
      expect(find.textContaining('· AI生成'), findsOneWidget);
      await tap(t, 'ranking-date');
      expect(key('ranking-day-2026-11-30'), findsOneWidget);
      await tap(t, 'ranking-date-close');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'month grid selects draft only and keeps exact input across reopen',
    (t) async {
      final f = await mount(t);
      await tap(t, 'ranking-mode-2');
      await tap(t, 'ranking-date');
      expect(find.text('选择月份'), findsOneWidget);
      expect(key('ranking-month-2026-12'), findsOneWidget);
      await tap(t, 'ranking-month-2026-11');
      expect(f.artworks.calls.last.$1.date, isNull);
      await tap(t, 'ranking-date-apply');
      expect(f.artworks.calls.last.$1.date, '2026-11-06');
      expect(find.text('2026年11月'), findsOneWidget);
      await tap(t, 'ranking-date');
      await tap(t, 'ranking-date-input-toggle');
      await t.enterText(key('ranking-date-input'), '2024-02-29');
      await tap(t, 'ranking-date-input-toggle');
      expect(key('ranking-month-2024-2'), findsOneWidget);
      await tap(t, 'ranking-date-apply');
      expect(f.artworks.calls.last.$1.date, '2024-02-29');
    },
  );
  testWidgets('month year navigation and close do not change source query', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'ranking-mode-2');
    await tap(t, 'ranking-date');
    expect(t.widget<IconButton>(key('ranking-next-month')).onPressed, isNull);
    await tap(t, 'ranking-prev-month');
    expect(key('ranking-month-2025-12'), findsOneWidget);
    await tap(t, 'ranking-month-2025-12');
    await tap(t, 'ranking-date-close');
    expect(f.artworks.calls.last.$1.date, isNull);
  });
  testWidgets(
    'newcomer and original retain exact date and map to weekly modes',
    (t) async {
      final f = await mount(t);
      await tap(t, 'ranking-filter');
      await enterFilterDate(t, '2026-11-30');
      await tap(t, 'ranking-filter-apply');
      await tap(t, 'ranking-mode-3');
      expect(f.artworks.calls.last.$1.mode, RankingMode.weekRookie);
      expect(f.artworks.calls.last.$1.date, '2026-11-30');
      await tap(t, 'ranking-mode-4');
      expect(f.artworks.calls.last.$1.mode, RankingMode.weekOriginal);
      expect(f.artworks.calls.last.$1.date, '2026-11-30');
    },
  );
  testWidgets('D4 picker follows the draft period and only commits on apply', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-yesterday');
    await tap(t, 'ranking-filter-period-RankingMode.week');
    await tap(t, 'ranking-filter-date');
    await tap(t, 'ranking-week-2026-11-30');
    await tap(t, 'ranking-date-close');
    expect(find.text('2026.12.05'), findsOneWidget);
    await tap(t, 'ranking-filter-period-RankingMode.month');
    await tap(t, 'ranking-filter-date');
    await tap(t, 'ranking-month-2026-11');
    await tap(t, 'ranking-date-apply');
    expect(find.text('2026.11.05'), findsOneWidget);
    expect(f.artworks.calls, hasLength(1));
    await tap(t, 'ranking-filter-reset');
    await tap(t, 'ranking-filter-date');
    expect(key('ranking-day-2026-12-06'), findsOneWidget);
    await tap(t, 'ranking-date-close');
    await tap(t, 'ranking-filter-cancel');
    expect(f.artworks.calls, hasLength(1));
  });
  testWidgets('filter drafts cancel and reset never issue requests', (t) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-category-RankingCategory.male');
    await tap(t, 'ranking-filter-yesterday');
    await tap(t, 'ranking-filter-reset');
    await tap(t, 'ranking-filter-close');
    expect(f.artworks.calls, hasLength(1));
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-category-RankingCategory.female');
    await tap(t, 'ranking-filter-yesterday');
    await tap(t, 'ranking-filter-apply');
    expect(f.artworks.calls.last.$1.mode, RankingMode.dayFemale);
    expect(f.artworks.calls.last.$1.date, '2026-12-05');
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-reset');
    await tap(t, 'ranking-filter-apply');
    expect(f.artworks.calls.last.$1.mode, RankingMode.day);
    expect(f.artworks.calls.last.$1.date, isNull);
  });
  testWidgets(
    'invalid combinations disable apply without silently changing draft',
    (t) async {
      final f = await mount(t);
      await tap(t, 'ranking-filter');
      await tap(t, 'ranking-filter-type-RankingType.manga');
      await tap(t, 'ranking-filter-period-RankingMode.month');
      expect(
        t.widget<FilledButton>(key('ranking-filter-apply')).onPressed,
        isNull,
      );
      expect(key('ranking-filter-unsupported'), findsOneWidget);
      expect(f.artworks.calls, hasLength(1));
      await tap(t, 'ranking-filter-period-RankingMode.day');
      await tap(t, 'ranking-filter-apply');
      expect(f.artworks.calls.last.$1.mode, RankingMode.dayManga);
    },
  );
  testWidgets(
    'novel filter routes to the independent rookie ranking with exact date',
    (t) async {
      final f = await mount(t);
      await tap(t, 'ranking-filter');
      await tap(t, 'ranking-filter-type-RankingType.novels');
      expect(key('ranking-filter-ai'), findsNothing);
      await tap(t, 'ranking-filter-period-RankingMode.week');
      await tap(t, 'ranking-filter-category-RankingCategory.newcomer');
      await enterFilterDate(t, '2026-11-30');
      await tap(t, 'ranking-filter-apply');
      expect(find.text('小说排行榜'), findsOneWidget);
      expect(f.novels.queries, hasLength(1));
      expect(f.novels.queries.single.kind, NovelFeedKind.ranking);
      expect(f.novels.queries.single.ranking, NovelRanking.weekRookie);
      expect(f.novels.queries.single.date, '2026-11-30');
      expect(f.artworks.calls, hasLength(1));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('novel filter rejects unsupported category and pre-2007 date', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-type-RankingType.novels');
    await tap(t, 'ranking-filter-category-RankingCategory.male');
    expect(
      t.widget<FilledButton>(key('ranking-filter-apply')).onPressed,
      isNull,
    );
    await tap(t, 'ranking-filter-category-RankingCategory.general');
    await enterFilterDate(t, '2006-12-31');
    await tap(t, 'ranking-filter-apply');
    expect(find.text('小说榜日期不能早于 2007-01-01'), findsOneWidget);
    expect(key('ranking-filter-sheet'), findsOneWidget);
    expect(f.novels.queries, isEmpty);
    expect(t.takeException(), isNull);
  });
  testWidgets('invalid dates and future days are rejected and editable', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    for (final value in ['2025-02-29', '2026-12-07']) {
      await enterFilterDate(t, value);
      expect(key('ranking-date-sheet'), findsOneWidget);
      await tap(t, 'ranking-date-close');
      expect(key('ranking-filter-sheet'), findsOneWidget);
      expect(f.artworks.calls, hasLength(1));
    }
    await tap(t, 'ranking-filter-today');
    await tap(t, 'ranking-filter-apply');
    expect(f.artworks.calls.last.$1.date, '2026-12-06');
  });
  testWidgets('local AI toggle preserves raw sequence and does not refetch', (
    t,
  ) async {
    final f = await mount(
      t,
      fixture: RankingsFixture(
        details: [rankingDetail(0, ai: true), rankingDetail(1)],
      ),
    );
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-ai');
    await tap(t, 'ranking-filter-apply');
    expect(key('ranking-row-synthetic-ranking-0'), findsNothing);
    expect(key('ranking-row-synthetic-ranking-1'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
    expect(f.artworks.calls, hasLength(1));
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-ai');
    await tap(t, 'ranking-filter-apply');
    expect(key('ranking-row-synthetic-ranking-0'), findsOneWidget);
    expect(f.artworks.calls, hasLength(1));
  });
  testWidgets('local AI switch cannot bypass shared content preference', (
    t,
  ) async {
    final fixture = RankingsFixture(
      details: [rankingDetail(0, ai: true), rankingDetail(1)],
    );
    fixture.controls.value = LocalContentControls(hideAi: true);
    await mount(t, fixture: fixture);
    expect(key('ranking-row-synthetic-ranking-0'), findsNothing);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-ai');
    await tap(t, 'ranking-filter-ai');
    await tap(t, 'ranking-filter-apply');
    expect(key('ranking-row-synthetic-ranking-0'), findsNothing);
  });
  testWidgets('changing scope dismisses the nested picker and its draft', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-date');
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(t);
    expect(key('ranking-date-sheet'), findsNothing);
    expect(key('ranking-filter-sheet'), findsNothing);
    expect(key('ranking-filter'), findsOneWidget);
    expect(f.artworks.calls.last.$1.date, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('account changes close uncommitted filter drafts', (t) async {
    final f = await mount(t);
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-yesterday');
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(t);
    expect(key('ranking-filter-sheet'), findsNothing);
    expect(f.artworks.calls.last.$1.date, isNull);
  });
  testWidgets(
    'late response from previous mode cannot replace current ranking',
    (t) async {
      final f = await mount(t);
      final pending = Completer<PageResult<Artwork>>();
      f.artworks.onRanking = (q, c, s) => q.mode == RankingMode.weekRookie
          ? pending.future
          : Future.value(PageResult(items: [rankingDetail(3).artwork]));
      await t.tap(key('ranking-mode-3'));
      await t.pump();
      await tap(t, 'ranking-mode-4');
      pending.complete(PageResult(items: [rankingDetail(5).artwork]));
      await settleImageWidgets(t);
      expect(key('ranking-row-synthetic-ranking-3'), findsOneWidget);
      expect(key('ranking-row-synthetic-ranking-5'), findsNothing);
    },
  );
  testWidgets('large dark month and filter actions remain reachable', (
    t,
  ) async {
    await mount(t, large: true);
    await tap(t, 'ranking-mode-2');
    await tap(t, 'ranking-date');
    await tap(t, 'ranking-month-2026-1');
    await tap(t, 'ranking-date-apply');
    await tap(t, 'ranking-filter');
    await tap(t, 'ranking-filter-yesterday');
    await tap(t, 'ranking-filter-apply');
    expect(t.takeException(), isNull);
  });
}

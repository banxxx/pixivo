import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/application/history_projection.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';

import '../../../support/history_design_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  test(
    'history ranges include calendar boundaries and exclude future dates',
    () {
      final entries = [
        historyEntry(0, time: DateTime(2026, 12, 1)),
        historyEntry(1, time: DateTime(2026, 11, 30, 23, 59, 59)),
        historyEntry(2, time: DateTime(2026, 12, 7)),
        historyEntry(3, time: historyNow.add(const Duration(seconds: 1))),
        historyEntry(4, time: DateTime(2026, 11, 8)),
        historyEntry(5, time: DateTime(2026, 11, 7, 23, 59)),
      ];
      List<String> ids(HistoryRange r) => projectHistory(
        entries,
        r,
        historyNow,
      ).map((e) => e.artwork.id).toList();
      expect(ids(HistoryRange.week), ['history-2', 'history-0']);
      expect(ids(HistoryRange.today), ['history-2']);
      expect(ids(HistoryRange.month), [
        'history-2',
        'history-0',
        'history-1',
        'history-4',
      ]);
      expect(ids(HistoryRange.all), hasLength(6));
      expect(entries.first.artwork.id, 'history-0');
    },
  );
  test('history grouping handles year boundary in local calendar', () {
    final now = DateTime(2027, 1, 1, 12);
    expect(
      historyDayGroup(DateTime(2027, 1, 1).toUtc(), now),
      HistoryDayGroup.today,
    );
    expect(
      historyDayGroup(DateTime(2026, 12, 31, 23).toUtc(), now),
      HistoryDayGroup.yesterday,
    );
    expect(
      historyDayGroup(DateTime(2026, 12, 30).toUtc(), now),
      HistoryDayGroup.earlier,
    );
  });
  testWidgets('M3 shows actual count groups and no invented page progress', (
    t,
  ) async {
    await mountHistory(t, history: HistoryDesignRepository(count: 8));
    expect(find.text('共 7 个作品'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('昨天'), findsOneWidget);
    expect(find.text('更早'), findsOneWidget);
    expect(find.text('继续上次浏览'), findsOneWidget);
    expect(find.textContaining('第2张'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'range filters count and selection without deleting stored records',
    (t) async {
      final f = await mountHistory(
        t,
        history: HistoryDesignRepository(count: 8),
      );
      await selectHistory(t, [0]);
      await historyTap(t, 'history-range');
      await historyTap(t, 'history-range-today');
      expect(find.text('共 3 个作品'), findsOneWidget);
      expect(historyKey('history-remove-selected'), findsNothing);
      expect(historyKey('history-row-history-3'), findsNothing);
      await historyTap(t, 'history-range');
      await historyTap(t, 'history-range-all');
      expect(find.text('共 8 个作品'), findsOneWidget);
      expect(f.repository.browsing, hasLength(8));
    },
  );
  testWidgets('range cancel preserves selected scope', (t) async {
    await mountHistory(t);
    await historyTap(t, 'history-range');
    await t.tap(find.text('取消'));
    await settleImageWidgets(t);
    expect(find.text('最近7天'), findsOneWidget);
    expect(find.text('共 7 个作品'), findsOneWidget);
  });
  testWidgets('latest resume and row open corresponding actual detail', (
    t,
  ) async {
    final f = await mountHistory(t);
    await historyTap(t, 'history-resume');
    expect(find.text('合成详情 history-0'), findsOneWidget);
    f.router.pop();
    await settleImageWidgets(t);
    await historyTap(t, 'history-row-history-1');
    expect(find.text('合成详情 history-1'), findsOneWidget);
  });
  testWidgets('bookmark action remains independent from row navigation', (
    t,
  ) async {
    final f = await mountHistory(t);
    await historyTap(t, 'bookmark-history-1');
    expect(
      f.container.read(bookmarkProvider('history-1')).confirmedBookmarked,
      isTrue,
    );
    expect(find.text('浏览历史'), findsOneWidget);
    expect(f.repository.removed, isEmpty);
  });
  testWidgets('long press selects safely and back first cancels selection', (
    t,
  ) async {
    await mountHistory(t);
    await t.longPress(historyKey('history-row-history-0'));
    await settleImageWidgets(t);
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(historyKey('bookmark-history-0'), findsNothing);
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(historyKey('history-resume'), findsOneWidget);
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(find.text('合成个人入口'), findsOneWidget);
  });
  testWidgets('clear all explicitly confirms all history even while filtered', (
    t,
  ) async {
    final f = await mountHistory(t, history: HistoryDesignRepository(count: 8));
    await historyTap(t, 'history-range');
    await historyTap(t, 'history-range-today');
    await historyTap(t, 'history-clear-all');
    await t.tap(find.text('取消'));
    await settleImageWidgets(t);
    expect(f.repository.clears, 0);
    await historyTap(t, 'history-clear-all');
    await historyTap(t, 'history-confirm-action');
    expect(f.repository.clears, 1);
    expect(f.repository.browsing, isEmpty);
    expect(find.text('还没有浏览记录'), findsOneWidget);
  });
  testWidgets('clear failure keeps records and permits explicit retry', (
    t,
  ) async {
    final f = await mountHistory(
      t,
      history: HistoryDesignRepository()..failClear = true,
    );
    await historyTap(t, 'history-clear-all');
    await historyTap(t, 'history-confirm-action');
    expect(find.text('历史记录操作失败'), findsOneWidget);
    expect(f.repository.browsing, hasLength(7));
    f.repository.failClear = false;
    await historyTap(t, 'history-clear-all');
    await historyTap(t, 'history-confirm-action');
    expect(f.repository.browsing, isEmpty);
  });
  testWidgets(
    'partial deletion continues independent ids and retries failures only',
    (t) async {
      final f = await mountHistory(
        t,
        history: HistoryDesignRepository()..failed.add('history-1'),
      );
      await selectHistory(t, [0, 1, 2]);
      await confirmHistory(t);
      expect(f.repository.removed, ['history-0', 'history-1', 'history-2']);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.text('1 条记录删除失败，已保留选择，可重试。'), findsOneWidget);
      expect(historyKey('bookmark-select-history-0'), findsNothing);
      f.repository.failed.clear();
      await confirmHistory(t);
      expect(f.repository.removed, [
        'history-0',
        'history-1',
        'history-2',
        'history-1',
      ]);
      expect(historyKey('history-remove-selected'), findsNothing);
    },
  );
  testWidgets(
    'successful deletion is not retried when subsequent refresh fails',
    (t) async {
      final f = await mountHistory(
        t,
        history: HistoryDesignRepository()..failReadAfterRemove = true,
      );
      await selectHistory(t, [0]);
      await confirmHistory(t);
      expect(f.repository.removed, ['history-0']);
      expect(historyKey('history-row-history-0'), findsNothing);
      expect(find.text('历史记录操作失败'), findsOneWidget);
      expect(historyKey('history-remove-selected'), findsNothing);
      f.repository.failReadAfterRemove = false;
      await historyTap(t, 'history-reload');
      expect(f.repository.removed, ['history-0']);
      expect(find.text('历史记录操作失败'), findsNothing);
    },
  );
  for (final replaceRepository in [false, true]) {
    testWidgets(
      '${replaceRepository ? 'repository' : 'account'} change closes confirmation and range modal',
      (t) async {
        final f = await mountHistory(t), original = f.repository;
        void change() {
          if (replaceRepository) {
            f.changeRepository(HistoryDesignRepository());
          } else {
            f.changeAccount();
          }
        }

        await selectHistory(t, [0]);
        await historyTap(t, 'history-remove-selected');
        change();
        await settleImageWidgets(t);
        expect(historyKey('history-confirm-selected'), findsNothing);
        expect(find.textContaining('已选'), findsNothing);
        expect(original.removed, isEmpty);
        await historyTap(t, 'history-range');
        change();
        await settleImageWidgets(t);
        expect(historyKey('history-range-all'), findsNothing);
        await historyTap(t, 'history-clear-all');
        change();
        await settleImageWidgets(t);
        expect(historyKey('history-confirm-action'), findsNothing);
        expect(original.clears, 0);
      },
    );
    testWidgets(
      '${replaceRepository ? 'repository' : 'account'} change stops late deletion before next id',
      (t) async {
        final f = await mountHistory(t);
        final old = f.repository, gate = Completer<void>();
        old.removeGate = gate;
        await selectHistory(t, [0, 1]);
        await historyTap(t, 'history-remove-selected');
        await t.tap(historyKey('history-confirm-selected'));
        await t.pump();
        await t.pump();
        expect(old.removed, ['history-0']);
        if (replaceRepository) {
          f.changeRepository(HistoryDesignRepository());
        } else {
          f.changeAccount();
        }
        await settleImageWidgets(t);
        gate.complete();
        await settleImageWidgets(t);
        expect(old.removed, ['history-0']);
        expect(historyKey('history-remove-selected'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'hidden content masks title author and bookmark including resume',
    (t) async {
      final f = HistoryFixture(history: HistoryDesignRepository(count: 1));
      f.local.value = LocalContentControls(
        rules: [
          HiddenContentRule(
            kind: HiddenContentKind.artwork,
            value: 'history-0',
          ),
        ],
      );
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      expect(find.text('合成作品 0'), findsNothing);
      expect(find.textContaining('合成作者'), findsNothing);
      expect(find.text('内容已隐藏'), findsNWidgets(2));
      expect(historyKey('bookmark-history-0'), findsNothing);
      await selectHistory(t, [0]);
      expect(find.text('合成作品 0'), findsNothing);
      expect(find.text('显示'), findsNothing);
      expect(find.text('已选 1 项'), findsOneWidget);
    },
  );
  testWidgets('privacy and paused recording preserve existing history', (
    t,
  ) async {
    final f = await mountHistory(t);
    await f.container
        .read(historyControllerProvider.notifier)
        .setRecording(browsing: false);
    await settleImageWidgets(t);
    expect(find.text('浏览记录已暂停'), findsOneWidget);
    final p = f.container.read(appPreferencesProvider).value;
    await f.container
        .read(appPreferencesProvider.notifier)
        .update(p.copyWith(privacyMode: true));
    await settleImageWidgets(t);
    expect(find.text('隐私模式已开启，浏览记录暂停'), findsOneWidget);
    expect(f.repository.browsing, hasLength(7));
    await historyTap(t, 'history-settings');
    expect(find.text('合成历史设置'), findsOneWidget);
  });
  testWidgets('filtered empty preserves resume and all-time recovery', (
    t,
  ) async {
    final repo = HistoryDesignRepository(count: 0)
      ..browsing.add(historyEntry(8));
    await mountHistory(t, history: repo);
    expect(find.text('此时间范围内没有浏览记录'), findsOneWidget);
    expect(historyKey('history-resume'), findsOneWidget);
    await historyTap(t, 'history-range');
    await historyTap(t, 'history-range-all');
    expect(find.text('共 1 个作品'), findsOneWidget);
  });
  testWidgets(
    'read error retries and failed refresh retains visible snapshot',
    (t) async {
      final f = await mountHistory(
        t,
        history: HistoryDesignRepository()..failRead = true,
      );
      expect(find.text('历史记录操作失败'), findsOneWidget);
      expect(find.text('还没有浏览记录'), findsNothing);
      expect(find.text('共 0 个作品'), findsNothing);
      expect(find.text('记录数量暂不可用'), findsOneWidget);
      f.repository.failRead = false;
      await historyTap(t, 'history-reload');
      expect(find.text('记录数量暂不可用'), findsNothing);
      expect(find.text('共 7 个作品'), findsOneWidget);
      f.repository.failRead = true;
      await f.container.read(historyControllerProvider.notifier).reload();
      await settleImageWidgets(t);
      expect(historyKey('history-row-history-0'), findsOneWidget);
      expect(find.text('历史记录操作失败'), findsOneWidget);
    },
  );
  testWidgets(
    'loading has no false empty state and blocks destructive actions',
    (t) async {
      final gate = Completer<void>(),
          f = HistoryFixture(
            history: HistoryDesignRepository()..readGate = Completer<void>(),
          );
      f.repository.readGate = gate;
      await f.mount(t, settle: false);
      addTearDown(() => f.dispose(t));
      await t.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('还没有浏览记录'), findsNothing);
      expect(
        t.widget<IconButton>(historyKey('history-clear-all')).onPressed,
        isNull,
      );
      gate.complete();
      await settleImageWidgets(t);
      expect(find.text('共 7 个作品'), findsOneWidget);
    },
  );
  for (final landscape in [false, true]) {
    testWidgets(
      '${landscape ? 'landscape' : 'large text'} range and confirmation remain reachable',
      (t) async {
        await mountHistory(t, large: !landscape, landscape: landscape);
        await historyTap(t, 'history-range');
        await historyTap(t, 'history-range-all');
        await selectHistory(t, [0]);
        await historyTap(t, 'history-remove-selected');
        await historyTap(t, 'history-confirm-selected');
        expect(historyKey('history-row-history-0'), findsNothing);
        await historyTap(t, 'history-clear-all');
        await historyTap(t, 'history-confirm-action');
        expect(find.text('还没有浏览记录'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}

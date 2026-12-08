import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_series_detail_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';

import '../../support/image_loading.dart';
import '../../support/novel_series_fakes.dart';

const nsAction = (kind: NovelActionKind.watch, id: '820100');
void main() {
  for (final mode in ['masked', 'all-hidden']) {
    testWidgets('V1 $mode retry refreshes remote content before revealing it', (
      t,
    ) async {
      final f = SeriesFixture();
      if (mode == 'masked') {
        f.remote.masked = true;
      } else {
        f.remote.chapters = [nsNovel(1, visible: false)];
      }
      await mountSeries(t, fixture: f);
      expect(f.images.loaded, isEmpty);
      f.remote.masked = false;
      f.remote.chapters = [nsNovel(1)];
      f.remote.seriesGate = Completer<NovelSeriesResult>();
      await t.tap(ns('ns-blocked-retry'));
      await t.pump();
      expect(f.remote.calls.length, 2);
      expect(ns('ns-hero'), findsNothing);
      expect(t.widget<TextButton>(ns('ns-blocked-retry')).onPressed, isNull);
      f.remote.seriesGate!.complete(f.remote.result());
      await settleImageWidgets(t);
      expect(ns('ns-hero'), findsOneWidget);
      expect(ns('ns-read'), findsOneWidget);
      expect(ns('ns-blocked-retry'), findsNothing);
      expect(f.remote.writes, 0);
    });
  }

  testWidgets(
    'V1 gate changed during watch preverification prevents mutation',
    (t) async {
      final f = await mountSeries(t);
      f.remote.seriesGate = Completer<NovelSeriesResult>();
      await t.tap(ns('ns-watch'));
      await t.pump();
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(
              kind: HiddenContentKind.artist,
              value: 'synthetic-author',
            ),
          );
      await t.pump();
      f.remote.seriesGate!.complete(f.remote.result());
      await settleImageWidgets(t);
      expect(f.remote.writes, 0);
      expect(ns('ns-hero'), findsNothing);
    },
  );
  testWidgets('V1 first read body failure leaves the saved anchor intact', (
    t,
  ) async {
    final f = SeriesFixture();
    final doc = await f.remote.document('820001');
    final offset = doc.blocks.last.offset;
    f.local.library = NovelLibrary(
      entries: [
        NovelProgress(
          novel: nsNovel(1),
          offset: offset,
          fingerprint: doc.fingerprint,
          updatedAt: DateTime.utc(2026),
        ),
      ],
    );
    f.remote.bodyFail = true;
    await mountSeries(t, fixture: f, realReader: true);
    await nsTap(t, 'ns-menu');
    await nsTap(t, 'ns-menu-first');
    expect(f.local.library.forNovel('820001')!.offset, offset);
    expect(ns('reader-body-retry'), findsOneWidget);
  });
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('V1 $kind change during watch verification prevents a write', (
      t,
    ) async {
      final f = await mountSeries(t);
      final old = f.remote;
      old.seriesGate = Completer<NovelSeriesResult>();
      await t.tap(ns('ns-watch'));
      await t.pump();
      final cancel = old.calls.last.cancellation!;
      f.change(kind);
      await t.pump();
      old.seriesGate!.complete(old.result());
      await settleImageWidgets(t);
      expect(old.writes, 0);
      expect(f.remote.writes, 0);
      expect(cancel.isCancelled, isTrue);
    });
  }
  testWidgets(
    'V1 watch verification timeout permits only a later explicit retry',
    (t) async {
      final f = await mountSeries(t);
      f.remote.seriesGate = Completer<NovelSeriesResult>();
      await t.tap(ns('ns-watch'));
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await t.pump();
      expect(f.remote.writes, 0);
      expect(
        f.container.read(novelActionProvider(nsAction)).failure!.kind,
        AppFailureKind.timeout,
      );
      f.remote.seriesGate!.complete(f.remote.result());
      await settleImageWidgets(t);
      expect(f.remote.writes, 0);
      f.remote.seriesGate = null;
      await nsTap(t, 'ns-watch-retry');
      expect(f.remote.writes, 1);
    },
  );
  testWidgets(
    'V1 refreshing permission loss clears all previously displayed chapters',
    (t) async {
      final f = await mountSeries(t);
      f.remote.seriesError = const AppFailure(AppFailureKind.permissionDenied);
      await f.container
          .read(novelSeriesDetailProvider('820100').notifier)
          .refresh();
      await settleImageWidgets(t);
      expect(ns('ns-hero'), findsNothing);
      expect(
        f.container.read(novelSeriesDetailProvider('820100')).chapters,
        isEmpty,
      );
    },
  );
  testWidgets(
    'V1 append timeout preserves old chapters and cursor for manual retry',
    (t) async {
      final f = SeriesFixture();
      f.remote.next = const SeriesCursor();
      await mountSeries(t, fixture: f);
      f.remote.seriesGate = Completer<NovelSeriesResult>();
      final pending = f.container
          .read(novelSeriesDetailProvider('820100').notifier)
          .loadMore();
      await t.pump(const Duration(seconds: 21));
      await pending;
      await t.pump();
      final s = f.container.read(novelSeriesDetailProvider('820100'));
      expect(s.chapters.length, 5);
      expect(s.next, same(f.remote.next));
      expect(s.appendFailure, isTrue);
      expect(f.remote.calls.last.cancellation!.isCancelled, isTrue);
      f.remote.seriesGate!.complete(f.remote.result(cursor: f.remote.next));
      await settleImageWidgets(t);
      expect(
        f.container.read(novelSeriesDetailProvider('820100')).chapters.length,
        5,
      );
    },
  );
  testWidgets(
    'V1 combines metadata and directory in one read and never invents statistics',
    (t) async {
      final f = await mountSeries(t);
      expect(f.remote.calls.length, 1);
      expect(find.text('合成月光系列'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(find.text('连载中'), findsNothing);
      expect(find.text('目录 · 已加载 5 篇'), findsOneWidget);
      expect(find.text('排序与序号仅对应已加载列表'), findsOneWidget);
    },
  );
  testWidgets(
    'V1 reverse changes loaded order without requesting later pages',
    (t) async {
      final f = await mountSeries(t);
      await nsTap(t, 'ns-reverse');
      expect(
        t.getTopLeft(ns('ns-chapter-820005')).dy,
        lessThan(t.getTopLeft(ns('ns-chapter-820001')).dy),
      );
      expect(f.remote.calls.length, 1);
      await nsTap(t, 'ns-reverse');
      expect(
        t.getTopLeft(ns('ns-chapter-820001')).dy,
        lessThan(t.getTopLeft(ns('ns-chapter-820005')).dy),
      );
    },
  );
  testWidgets(
    'V1 caption expands inline and menu refresh keeps one directory request',
    (t) async {
      final f = await mountSeries(t);
      await nsTap(t, 'ns-caption');
      final text = t.widget<Text>(
        find.descendant(of: ns('ns-caption'), matching: find.byType(Text)),
      );
      expect(text.maxLines, isNull);
      await nsTap(t, 'ns-menu');
      await nsTap(t, 'ns-menu-refresh');
      expect(f.remote.calls.where((c) => c.cursor == null).length, 3);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'V1 first read preflights detail and explicitly starts from beginning',
    (t) async {
      final f = await mountSeries(t);
      await nsTap(t, 'ns-read');
      expect(find.text('reader:820001:1'), findsOneWidget);
      expect(f.remote.detailCalls.single.id, '820001');
      expect(f.local.library.entries, isEmpty);
    },
  );
  testWidgets('V1 continue uses saved novel id without fabricated percentage', (
    t,
  ) async {
    final f = SeriesFixture()..seedProgress();
    await mountSeries(t, fixture: f);
    expect(find.text('继续阅读'), findsOneWidget);
    expect(find.textContaining('42%'), findsNothing);
    await nsTap(t, 'ns-read');
    expect(find.text('reader:820003:resume'), findsOneWidget);
    expect(f.local.library.entries.single.offset, 25);
  });
  testWidgets(
    'V1 chapter selection uses its actual id and preserves saved progress',
    (t) async {
      final f = SeriesFixture()..seedProgress();
      await mountSeries(t, fixture: f);
      await nsTap(t, 'ns-chapter-820002');
      expect(find.text('reader:820002:resume'), findsOneWidget);
      expect(f.local.library.entries.single.novel.id, '820003');
    },
  );
  testWidgets(
    'V1 failed preflight retries same first target without losing intent',
    (t) async {
      final f = SeriesFixture();
      f.remote.failDetail = true;
      await mountSeries(t, fixture: f);
      await nsTap(t, 'ns-read');
      expect(ns('ns-open-retry'), findsOneWidget);
      expect(f.local.library.entries, isEmpty);
      f.remote.failDetail = false;
      await nsTap(t, 'ns-open-retry');
      expect(find.text('reader:820001:1'), findsOneWidget);
    },
  );
  testWidgets('V1 wrong detail identity never opens reader', (t) async {
    final f = SeriesFixture();
    f.remote.wrongDetail = true;
    await mountSeries(t, fixture: f);
    await nsTap(t, 'ns-read');
    expect(ns('ns-open-retry'), findsOneWidget);
    expect(find.textContaining('reader:'), findsNothing);
  });
  testWidgets('V1 preflight timeout cancels and discards late detail', (
    t,
  ) async {
    final f = await mountSeries(t);
    f.remote.detailGate = Completer<Novel>();
    await t.tap(ns('ns-read'));
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(ns('ns-open-retry'), findsOneWidget);
    f.remote.detailGate!.complete(nsNovel(1));
    await settleImageWidgets(t);
    expect(find.textContaining('reader:'), findsNothing);
  });
  for (final kind in ['account', 'user', 'repository', 'local']) {
    testWidgets('V1 $kind change prevents old preflight navigation', (t) async {
      final f = await mountSeries(t);
      final old = f.remote;
      old.detailGate = Completer<Novel>();
      await t.tap(ns('ns-read'));
      await t.pump();
      f.change(kind);
      await settleImageWidgets(t);
      old.detailGate!.complete(nsNovel(1));
      await settleImageWidgets(t);
      expect(find.textContaining('reader:'), findsNothing);
    });
  }
  testWidgets('V1 successful watch verifies once and refreshes revision', (
    t,
  ) async {
    final f = await mountSeries(t);
    final before = f.container.read(novelRevisionProvider);
    await nsTap(t, 'ns-watch');
    expect(f.remote.writes, 1);
    expect(f.remote.watching, isTrue);
    expect(find.text('已加入追更书架。'), findsOneWidget);
    expect(f.container.read(novelRevisionProvider), greaterThan(before));
  });
  testWidgets('V1 watch failure retries once and keeps directory', (t) async {
    final f = await mountSeries(t);
    f.remote.failWrite = true;
    await nsTap(t, 'ns-watch');
    expect(ns('ns-watch-retry'), findsOneWidget);
    expect(find.text('合成月光系列'), findsOneWidget);
    f.remote.failWrite = false;
    await nsTap(t, 'ns-watch-retry');
    expect(f.remote.writes, 2);
    expect(f.remote.watching, isTrue);
  });
  testWidgets('V1 uncertain watch only verifies and never repeats the write', (
    t,
  ) async {
    final f = await mountSeries(t);
    f.remote.failAfterWrite = true;
    await nsTap(t, 'ns-watch');
    expect(f.container.read(novelActionProvider(nsAction)).uncertain, isTrue);
    await nsTap(t, 'ns-watch-retry');
    expect(f.remote.writes, 1);
    f.remote.failAfterWrite = false;
    await nsTap(t, 'ns-watch-retry');
    expect(f.remote.writes, 1);
    expect(f.container.read(novelActionProvider(nsAction)).uncertain, isFalse);
    expect(find.text('已加入追更书架。'), findsNothing);
  });
  testWidgets(
    'V1 watch timeout stays uncertain and ignores cancelled late write',
    (t) async {
      final f = await mountSeries(t);
      f.remote.writeGate = Completer<void>();
      await t.tap(ns('ns-watch'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await t.pump();
      expect(f.container.read(novelActionProvider(nsAction)).uncertain, isTrue);
      await f.container.read(novelActionProvider(nsAction).notifier).set(true);
      expect(f.remote.writes, 1);
      f.remote.writeGate!.complete();
      await settleImageWidgets(t);
      expect(f.remote.watching, isFalse);
      expect(f.container.read(novelActionProvider(nsAction)).uncertain, isTrue);
    },
  );
  testWidgets('V1 unknown watch state requires verification before a write', (
    t,
  ) async {
    final f = SeriesFixture();
    f.remote.unknown = true;
    await mountSeries(t, fixture: f);
    await nsTap(t, 'ns-watch');
    expect(f.remote.writes, 0);
    f.remote.unknown = false;
    await nsTap(t, 'ns-watch');
    expect(f.remote.writes, 0);
    await nsTap(t, 'ns-watch');
    expect(f.remote.writes, 1);
  });
  testWidgets('V1 cancelling unfollow preserves watch and local record', (
    t,
  ) async {
    final f = SeriesFixture()..seedProgress();
    f.remote.watching = true;
    await mountSeries(t, fixture: f);
    await nsTap(t, 'ns-watch');
    await nsTap(t, 'ns-cancel');
    expect(f.remote.writes, 0);
    expect(f.local.library.entries.length, 1);
    await nsTap(t, 'ns-watch');
    await nsTap(t, 'ns-confirm');
    expect(f.remote.writes, 1);
    expect(f.remote.watching, isFalse);
    expect(f.local.library.entries.length, 1);
  });
  testWidgets(
    'V1 guest login returns to series without automatically writing',
    (t) async {
      final f = SeriesFixture()..user = null;
      await mountSeries(t, fixture: f);
      await nsTap(t, 'ns-watch');
      expect(find.text('登录后追更系列'), findsOneWidget);
      expect(f.remote.writes, 0);
      await nsTap(t, 'ns-cancel');
      expect(f.remote.writes, 0);
      await nsTap(t, 'ns-watch');
      await nsTap(t, 'ns-confirm');
      expect(find.text('synthetic-login:/novel-series/820100'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('V1 $kind replacement closes old confirmation', (t) async {
      final f = SeriesFixture();
      f.remote.watching = true;
      await mountSeries(t, fixture: f);
      await nsTap(t, 'ns-watch');
      f.change(kind);
      await settleImageWidgets(t);
      expect(ns('ns-confirm-dialog'), findsNothing);
      expect(f.remote.writes, 0);
    });
  }
  testWidgets('V1 content gate closes modal and removes metadata and images', (
    t,
  ) async {
    final f = SeriesFixture();
    f.remote.watching = true;
    await mountSeries(t, fixture: f);
    await nsTap(t, 'ns-watch');
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: 'synthetic-author',
          ),
        );
    await settleImageWidgets(t);
    expect(ns('ns-confirm-dialog'), findsNothing);
    expect(find.text('合成月光系列'), findsNothing);
    expect(ns('ns-hero'), findsNothing);
    expect(f.remote.writes, 0);
  });
  for (final mode in ['masked', 'all-hidden']) {
    testWidgets('V1 $mode series never loads a cover or exposes content', (
      t,
    ) async {
      final f = SeriesFixture();
      if (mode == 'masked') {
        f.remote.masked = true;
      } else {
        f.remote.chapters = [nsNovel(1, visible: false)];
      }
      await mountSeries(t, fixture: f);
      expect(f.images.loaded, isEmpty);
      expect(ns('ns-hero'), findsNothing);
      expect(ns('ns-read'), findsNothing);
    });
  }
  testWidgets(
    'V1 empty series offers reload and recommendations without invented author',
    (t) async {
      final f = SeriesFixture();
      f.remote.chapters = [];
      f.remote.first = null;
      f.remote.count = null;
      await mountSeries(t, fixture: f);
      expect(find.text('还没有可读章节'), findsOneWidget);
      expect(find.text('返回作者主页'), findsNothing);
      await nsTap(t, 'ns-read');
      expect(find.text('synthetic recommendations'), findsOneWidget);
    },
  );
  testWidgets(
    'V1 failed series retries without touching local reading position',
    (t) async {
      final f = SeriesFixture()..seedProgress();
      f.remote.failSeries = true;
      await mountSeries(t, fixture: f);
      expect(find.text('小说系列加载失败'), findsOneWidget);
      expect(f.local.library.entries.single.offset, 25);
      f.remote.failSeries = false;
      await nsTap(t, 'ns-retry');
      expect(ns('ns-hero'), findsOneWidget);
    },
  );
  testWidgets('V1 directory timeout cancels and ignores late response', (
    t,
  ) async {
    final f = SeriesFixture();
    f.remote.seriesGate = Completer<NovelSeriesResult>();
    await mountSeries(t, fixture: f);
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(f.remote.calls.single.cancellation!.isCancelled, isTrue);
    expect(find.text('小说系列加载失败'), findsOneWidget);
    f.remote.seriesGate!.complete(f.remote.result());
    await settleImageWidgets(t);
    expect(ns('ns-hero'), findsNothing);
  });
  testWidgets(
    'V1 append retries same cursor deduplicates and stops cursor loop',
    (t) async {
      final f = SeriesFixture();
      f.remote.next = const SeriesCursor();
      f.remote.laterNext = f.remote.next;
      await mountSeries(t, fixture: f);
      final c = f.container.read(novelSeriesDetailProvider('820100').notifier);
      f.remote.failAppend = true;
      await c.loadMore();
      await settleImageWidgets(t);
      final cursor = f.container.read(novelSeriesDetailProvider('820100')).next;
      expect(
        f.container.read(novelSeriesDetailProvider('820100')).chapters.length,
        5,
      );
      f.remote.failAppend = false;
      await c.loadMore();
      await settleImageWidgets(t);
      final s = f.container.read(novelSeriesDetailProvider('820100'));
      expect(s.chapters.length, 6);
      expect(s.loop, isTrue);
      expect(s.next, isNull);
      expect(f.remote.calls.last.cursor, same(cursor));
    },
  );
  testWidgets('V1 empty page with cursor waits for manual continuation', (
    t,
  ) async {
    final f = SeriesFixture();
    f.remote.chapters = [];
    f.remote.next = const SeriesCursor();
    await mountSeries(t, fixture: f);
    expect(f.remote.calls.length, 1);
    await nsTap(t, 'ns-load-more');
    expect(
      f.container.read(novelSeriesDetailProvider('820100')).chapters.length,
      2,
    );
  });
  testWidgets('V1 concurrent append shares a single request', (t) async {
    final f = SeriesFixture();
    f.remote.next = const SeriesCursor();
    await mountSeries(t, fixture: f);
    f.remote.seriesGate = Completer<NovelSeriesResult>();
    final c = f.container.read(novelSeriesDetailProvider('820100').notifier);
    final a = c.loadMore(), b = c.loadMore();
    expect(f.remote.calls.length, 2);
    f.remote.seriesGate!.complete(f.remote.result(cursor: f.remote.next));
    await a;
    await b;
    await settleImageWidgets(t);
  });
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('V1 $kind change cancels old directory request', (t) async {
      final f = await mountSeries(t);
      final old = f.remote;
      old.seriesGate = Completer<NovelSeriesResult>();
      final future = f.container
          .read(novelSeriesDetailProvider('820100').notifier)
          .refresh();
      await t.pump();
      final cancel = old.calls.last.cancellation!;
      f.change(kind);
      await t.pump();
      old.seriesGate!.complete(old.result());
      await future;
      await settleImageWidgets(t);
      expect(cancel.isCancelled, isTrue);
    });
  }
  testWidgets('V1 wrong series identity is rejected', (t) async {
    final f = SeriesFixture();
    f.remote.badIdentity = true;
    await mountSeries(t, fixture: f);
    expect(ns('ns-hero'), findsNothing);
    expect(find.text('小说系列加载失败'), findsOneWidget);
  });
  testWidgets('V1 local read failure can retry while keeping directory', (
    t,
  ) async {
    final f = SeriesFixture();
    f.local.failRead = true;
    await mountSeries(t, fixture: f);
    expect(ns('ns-library-retry'), findsOneWidget);
    f.local.failRead = false;
    await nsTap(t, 'ns-library-retry');
    expect(ns('ns-library-retry'), findsNothing);
  });
  testWidgets('V1 large dark page and confirmation keep actions reachable', (
    t,
  ) async {
    final f = SeriesFixture()..user = null;
    await mountSeries(t, fixture: f, large: true, dark: true);
    await nsTap(t, 'ns-watch');
    expect(t.getBottomRight(ns('ns-confirm')).dy, lessThanOrEqualTo(640));
    await nsTap(t, 'ns-cancel');
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'V1 explicit first read resets a prior anchor only after body succeeds',
    (t) async {
      final f = SeriesFixture();
      final doc = await f.remote.document('820001');
      final offset = doc.blocks.last.offset;
      f.local.library = NovelLibrary(
        entries: [
          NovelProgress(
            novel: nsNovel(1),
            offset: offset,
            fingerprint: doc.fingerprint,
            updatedAt: DateTime.utc(2026),
            completed: true,
          ),
        ],
      );
      await mountSeries(t, fixture: f, realReader: true);
      await nsTap(t, 'ns-menu');
      await nsTap(t, 'ns-menu-first');
      expect(f.local.library.forNovel('820001')!.offset, 0);
      expect(f.local.library.forNovel('820001')!.completed, isFalse);
    },
  );
  testWidgets('V1 ordinary continue preserves a prior anchor', (t) async {
    final f = SeriesFixture();
    final doc = await f.remote.document('820001');
    final offset = doc.blocks.last.offset;
    f.local.library = NovelLibrary(
      entries: [
        NovelProgress(
          novel: nsNovel(1),
          offset: offset,
          fingerprint: doc.fingerprint,
          updatedAt: DateTime.utc(2026),
        ),
      ],
    );
    await mountSeries(t, fixture: f, realReader: true);
    await nsTap(t, 'ns-read');
    expect(f.local.library.forNovel('820001')!.offset, offset);
  });
  testWidgets(
    'V1 direct back returns to recommendations and share is honestly unavailable',
    (t) async {
      await mountSeries(t);
      await nsTap(t, 'ns-share');
      expect(find.text('系列分享链接暂不可用'), findsOneWidget);
      await nsTap(t, 'ns-back');
      expect(find.text('synthetic recommendations'), findsOneWidget);
    },
  );
}

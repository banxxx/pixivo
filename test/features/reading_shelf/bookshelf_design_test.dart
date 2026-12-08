import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/application/novel_series_detail_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/reading_shelf/application/shelf_providers.dart';
import 'package:pixivo/features/reading_shelf/domain/shelf_entry.dart';

import '../../support/bookshelf_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  for (final tab in [ShelfTab.novels, ShelfTab.manga]) {
    testWidgets(
      'V2 ${tab.name} removal invalidates an already open series state',
      (t) async {
        final f = await mountShelf(t, tab: tab);
        final id = tab == ShelfTab.novels ? '820100' : '860200';
        if (tab == ShelfTab.novels) {
          final subscription = f.container.listen(
            novelSeriesDetailProvider(id),
            (_, _) {},
          );
          addTearDown(subscription.close);
        } else {
          final subscription = f.container.listen(
            mangaWatchProvider(id),
            (_, _) {},
          );
          addTearDown(subscription.close);
        }
        await settleImageWidgets(t);
        await selectShelf(t, [
          (tab == ShelfTab.novels ? 'novel-watched-' : 'manga-watched-') + id,
        ]);
        await shelfTap(t, 'shelf-remove');
        await shelfTap(t, 'shelf-confirm');
        if (tab == ShelfTab.novels) {
          expect(
            f.container.read(novelSeriesDetailProvider(id)).series!.watching,
            isFalse,
          );
        } else {
          expect(f.container.read(mangaWatchProvider(id)).watching, isFalse);
        }
      },
    );
  }
  testWidgets(
    'V2 pending local removal survives leaving and reopening bookshelf',
    (t) async {
      final f = ShelfFixture()..seed();
      f.novelLocal.removeGate = Completer<void>();
      await mountShelf(t, fixture: f, tab: ShelfTab.local);
      await selectShelf(t, ['novel-continue-820003']);
      await shelfTap(t, 'shelf-remove');
      await t.tap(sh('shelf-confirm'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await settleImageWidgets(t);
      f.router.go('/profile');
      await settleImageWidgets(t);
      f.router.go('/reading');
      await settleImageWidgets(t);
      await shelfTap(t, 'shelf-manage');
      await shelfTap(t, 'shelf-retry-failed');
      expect(f.novelLocal.removed, ['820003']);
      f.novelLocal.removeGate!.complete();
      await settleImageWidgets(t);
      expect(sh('novel-continue-820003'), findsNothing);
    },
  );
  testWidgets('V2 refreshed external rewatch appears after previous removal', (
    t,
  ) async {
    final f = await mountShelf(t);
    await selectShelf(t, ['novel-watched-820100']);
    await shelfTap(t, 'shelf-remove');
    await shelfTap(t, 'shelf-confirm');
    expect(sh('novel-watched-820100'), findsNothing);
    await shelfTap(t, 'shelf-manage');
    f.novels.following['820100'] = true;
    await f.container
        .read(shelfWatchlistProvider(ShelfTab.novels).notifier)
        .refresh();
    await settleImageWidgets(t);
    expect(sh('novel-watched-820100'), findsOneWidget);
  });
  testWidgets(
    'V2 a newly saved local record is not hidden by an older removal',
    (t) async {
      final f = ShelfFixture()..seed();
      final progress = f.novelLocal.library.entries.single;
      await mountShelf(t, fixture: f, tab: ShelfTab.local);
      await selectShelf(t, ['novel-continue-820003']);
      await shelfTap(t, 'shelf-remove');
      await shelfTap(t, 'shelf-confirm');
      await shelfTap(t, 'shelf-manage');
      await f.container.read(novelReadingProvider.notifier).record(progress);
      await settleImageWidgets(t);
      expect(sh('novel-continue-820003'), findsOneWidget);
      await selectShelf(t, ['novel-continue-820003']);
      await shelfTap(t, 'shelf-remove');
      await shelfTap(t, 'shelf-confirm');
      expect(f.novelLocal.removed, ['820003', '820003']);
    },
  );
  testWidgets('V2 refreshed masked series blocks write after selection', (
    t,
  ) async {
    final f = await mountShelf(t);
    await selectShelf(t, ['novel-watched-820100']);
    await shelfTap(t, 'shelf-remove');
    f.novels.masked = true;
    await shelfTap(t, 'shelf-confirm');
    expect(f.novels.writeIds, isEmpty);
  });
  testWidgets('V2 failed refresh retains loaded rows and bounded retry', (
    t,
  ) async {
    final f = await mountShelf(t);
    f.novels.listError = const AppFailure(AppFailureKind.network);
    await f.container
        .read(shelfWatchlistProvider(ShelfTab.novels).notifier)
        .refresh();
    await settleImageWidgets(t);
    expect(sh('novel-watched-820100'), findsOneWidget);
    expect(sh('shelf-page-retry'), findsOneWidget);
    f.novels.listError = null;
    await shelfTap(t, 'shelf-page-retry');
    expect(sh('shelf-page-retry'), findsNothing);
  });
  testWidgets(
    'V2 only active remote tab loads and switching preserves local records',
    (t) async {
      final f = ShelfFixture()..seed();
      await mountShelf(t, fixture: f);
      expect(f.novels.cursors.length, 1);
      expect(f.manga.cursors, isEmpty);
      expect(find.text('更新时间未提供'), findsNWidgets(3));
      await shelfTap(t, 'shelf-tab-manga');
      expect(f.manga.cursors.length, 1);
      await shelfTap(t, 'shelf-tab-local');
      expect(sh('manga-continue-860001'), findsOneWidget);
      expect(sh('novel-continue-820003'), findsOneWidget);
      expect(f.mangaLocal.library.entries.length, 2);
    },
  );
  testWidgets(
    'V2 local records combine by time and retain actual resume routes',
    (t) async {
      final f = ShelfFixture()..seed();
      await mountShelf(t, fixture: f, tab: ShelfTab.local);
      expect(
        t.getTopLeft(sh('manga-continue-860001')).dy,
        lessThan(t.getTopLeft(sh('novel-continue-820003')).dy),
      );
      expect(f.novels.cursors, isEmpty);
      expect(f.manga.cursors, isEmpty);
      await shelfTap(t, 'shelf-continue-novelLocal-820003');
      expect(find.text('destination:/novels/820003/read'), findsOneWidget);
    },
  );
  testWidgets(
    'V2 remote row opens directory and continue uses local chapter id',
    (t) async {
      final f = ShelfFixture()..seed();
      await mountShelf(t, fixture: f);
      await shelfTap(t, 'novel-watched-820100');
      expect(find.text('destination:/novel-series/820100'), findsOneWidget);
      f.router.pop();
      await settleImageWidgets(t);
      await shelfTap(t, 'shelf-continue-novelWatch-820100');
      expect(find.text('destination:/novels/820003/read'), findsOneWidget);
    },
  );
  testWidgets('V2 filter cancellation leaves list and requests unchanged', (
    t,
  ) async {
    final f = await mountShelf(t);
    await shelfTap(t, 'shelf-filter');
    await shelfTap(t, 'shelf-filter-unread');
    await shelfTap(t, 'shelf-filter-close');
    expect(find.byKey(const ValueKey('novel-watched-820100')), findsOneWidget);
    expect(f.novels.cursors.length, 1);
  });
  testWidgets(
    'V2 unread filter and read order affect loaded known items only',
    (t) async {
      final f = ShelfFixture()..seed();
      await mountShelf(t, fixture: f);
      await shelfTap(t, 'shelf-filter');
      await shelfTap(t, 'shelf-filter-unread');
      await shelfTap(t, 'shelf-sort-read');
      await shelfTap(t, 'shelf-filter-apply');
      expect(sh('novel-watched-820100'), findsOneWidget);
      expect(sh('novel-watched-820200'), findsNothing);
      expect(f.novels.cursors.length, 1);
    },
  );
  testWidgets(
    'V2 empty filtered page offers reset without claiming all are read',
    (t) async {
      await mountShelf(t);
      await shelfTap(t, 'shelf-filter');
      await shelfTap(t, 'shelf-filter-unread');
      await shelfTap(t, 'shelf-filter-apply');
      expect(find.text('已加载内容中没有未读更新'), findsOneWidget);
      await shelfTap(t, 'shelf-status-action');
      expect(sh('novel-watched-820100'), findsOneWidget);
    },
  );
  testWidgets('V2 cancel removal writes neither local nor remote', (t) async {
    final f = await mountShelf(t);
    await selectShelf(t, ['novel-watched-820100']);
    await shelfTap(t, 'shelf-remove');
    await shelfTap(t, 'shelf-cancel');
    expect(f.novels.writeIds, isEmpty);
    expect(f.novelLocal.removed, isEmpty);
  });
  testWidgets(
    'V2 mixed local removal preserves remote following and local preferences',
    (t) async {
      final f = ShelfFixture()..seed();
      await mountShelf(t, fixture: f, tab: ShelfTab.local);
      await selectShelf(t, ['manga-continue-860001', 'novel-continue-820003']);
      await shelfTap(t, 'shelf-remove');
      await shelfTap(t, 'shelf-confirm');
      expect(f.mangaLocal.removed, ['860001']);
      expect(f.novelLocal.removed, ['820003']);
      expect(f.manga.writeIds, isEmpty);
      expect(f.novels.writeIds, isEmpty);
      expect(f.mangaLocal.library.entries.length, 1);
      expect(f.novelLocal.library.entries, isEmpty);
    },
  );
  testWidgets('V2 partial local failure retries only unfinished ids', (
    t,
  ) async {
    final f = ShelfFixture()..seed();
    f.novelLocal.failRemoveId = '820003';
    await mountShelf(t, fixture: f, tab: ShelfTab.local);
    await selectShelf(t, ['manga-continue-860001', 'novel-continue-820003']);
    await shelfTap(t, 'shelf-remove');
    await shelfTap(t, 'shelf-confirm');
    expect(f.mangaLocal.removed, ['860001']);
    expect(find.text('已完成 1 项，1 项未完成。'), findsOneWidget);
    f.novelLocal.failRemoveId = null;
    await shelfTap(t, 'shelf-retry-failed');
    expect(f.mangaLocal.removed, ['860001']);
    expect(f.novelLocal.removed, ['820003', '820003']);
  });
  testWidgets(
    'V2 pending local write never repeats and late completion resolves result',
    (t) async {
      final f = ShelfFixture()..seed();
      f.novelLocal.removeGate = Completer<void>();
      await mountShelf(t, fixture: f, tab: ShelfTab.local);
      await selectShelf(t, ['novel-continue-820003']);
      await shelfTap(t, 'shelf-remove');
      await t.tap(sh('shelf-confirm'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await settleImageWidgets(t);
      await shelfTap(t, 'shelf-retry-failed');
      expect(f.novelLocal.removed, ['820003']);
      f.novelLocal.removeGate!.complete();
      await settleImageWidgets(t);
      expect(sh('novel-continue-820003'), findsNothing);
    },
  );
  for (final tab in [ShelfTab.novels, ShelfTab.manga]) {
    testWidgets('V2 ${tab.name} partial unfollow retries only failed series', (
      t,
    ) async {
      final f = ShelfFixture()..seed();
      final first = tab == ShelfTab.novels ? '820100' : '860200',
          second = tab == ShelfTab.novels ? '820200' : '860300';
      final prefix = tab == ShelfTab.novels
          ? 'novel-watched-'
          : 'manga-watched-';
      if (tab == ShelfTab.novels) {
        f.novels.failId = second;
      } else {
        f.manga.failId = second;
      }
      await mountShelf(t, fixture: f, tab: tab);
      await selectShelf(t, [prefix + first, prefix + second]);
      await shelfTap(t, 'shelf-remove');
      await shelfTap(t, 'shelf-confirm');
      expect(find.text('已完成 1 项，1 项未完成。'), findsOneWidget);
      expect(sh(prefix + first), findsNothing);
      f.novels.failId = null;
      f.manga.failId = null;
      await shelfTap(t, 'shelf-retry-failed');
      expect(tab == ShelfTab.novels ? f.novels.writeIds : f.manga.writeIds, [
        first,
        second,
        second,
      ]);
      expect(f.mangaLocal.library.entries.length, 2);
      expect(f.novelLocal.library.entries.length, 1);
    });
    testWidgets(
      'V2 ${tab.name} unknown write is verified without duplicate mutation',
      (t) async {
        final f = ShelfFixture();
        final id = tab == ShelfTab.novels ? '820100' : '860200',
            prefix = tab == ShelfTab.novels
                ? 'novel-watched-'
                : 'manga-watched-';
        f.novels.loseResponse = true;
        f.manga.lostResponse = true;
        await mountShelf(t, fixture: f, tab: tab);
        await selectShelf(t, [prefix + id]);
        await shelfTap(t, 'shelf-remove');
        await shelfTap(t, 'shelf-confirm');
        expect(find.text('核对未确认项'), findsOneWidget);
        await shelfTap(t, 'shelf-retry-failed');
        expect(sh(prefix + id), findsNothing);
        expect(tab == ShelfTab.novels ? f.novels.writeIds : f.manga.writeIds, [
          id,
        ]);
      },
    );
    testWidgets('V2 ${tab.name} write timeout cancels and does not replay', (
      t,
    ) async {
      final f = ShelfFixture();
      final id = tab == ShelfTab.novels ? '820100' : '860200',
          prefix = tab == ShelfTab.novels ? 'novel-watched-' : 'manga-watched-';
      final gate = Completer<void>();
      if (tab == ShelfTab.novels) {
        f.novels.writeGate = gate;
      } else {
        f.manga.writeGate = gate;
      }
      await mountShelf(t, fixture: f, tab: tab);
      await selectShelf(t, [prefix + id]);
      await shelfTap(t, 'shelf-remove');
      await t.tap(sh('shelf-confirm'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await settleImageWidgets(t);
      expect(
        (tab == ShelfTab.novels ? f.novels.writeSignals : f.manga.writeSignals)
            .single!
            .isCancelled,
        isTrue,
      );
      await shelfTap(t, 'shelf-retry-failed');
      expect(tab == ShelfTab.novels ? f.novels.writeIds : f.manga.writeIds, [
        id,
      ]);
      gate.complete();
      await settleImageWidgets(t);
      expect(sh(prefix + id), findsOneWidget);
    });
    testWidgets(
      'V2 ${tab.name} list error retries and revoked refresh clears old rows',
      (t) async {
        final f = ShelfFixture();
        if (tab == ShelfTab.novels) {
          f.novels.listError = const AppFailure(AppFailureKind.network);
        } else {
          f.manga.listError = const AppFailure(AppFailureKind.network);
        }
        await mountShelf(t, fixture: f, tab: tab);
        expect(find.text('书架暂时加载失败'), findsOneWidget);
        f.novels.listError = null;
        f.manga.listError = null;
        await shelfTap(t, 'shelf-status-action');
        if (tab == ShelfTab.novels) {
          f.novels.listError = const AppFailure(
            AppFailureKind.permissionDenied,
          );
        } else {
          f.manga.listError = const AppFailure(AppFailureKind.permissionDenied);
        }
        await f.container.read(shelfWatchlistProvider(tab).notifier).refresh();
        await settleImageWidgets(t);
        expect(f.container.read(shelfWatchlistProvider(tab)).items, isEmpty);
      },
    );
    testWidgets(
      'V2 ${tab.name} masked rows hide metadata and disable selection',
      (t) async {
        final f = ShelfFixture();
        f.novels.masked = true;
        f.manga.masked = true;
        await mountShelf(t, fixture: f, tab: tab);
        expect(find.textContaining('合成小说系列'), findsNothing);
        expect(find.textContaining('合成漫画系列'), findsNothing);
        expect(f.images.loaded, isEmpty);
        expect(t.widget<TextButton>(sh('shelf-manage')).onPressed, isNull);
      },
    );
    testWidgets(
      'V2 ${tab.name} list timeout cancels request and ignores late rows',
      (t) async {
        final f = ShelfFixture();
        if (tab == ShelfTab.novels) {
          f.novels.listGate = Completer();
        } else {
          f.manga.listGate = Completer();
        }
        await mountShelf(t, fixture: f, tab: tab);
        await t.pump(const Duration(seconds: 21));
        await settleImageWidgets(t);
        expect(
          (tab == ShelfTab.novels ? f.novels.signals : f.manga.signals)
              .first!
              .isCancelled,
          isTrue,
        );
        if (tab == ShelfTab.novels) {
          f.novels.listGate!.complete(
            PageResult(items: [f.novels.seriesValue('820100')]),
          );
        } else {
          f.manga.listGate!.complete(PageResult(items: const []));
        }
        await settleImageWidgets(t);
        expect(find.text('书架暂时加载失败'), findsOneWidget);
      },
    );
  }
  for (final kind in [
    'account',
    'user',
    'novels',
    'manga',
    'novelLocal',
    'mangaLocal',
  ]) {
    testWidgets(
      'V2 $kind replacement closes stale confirmation and clears selection',
      (t) async {
        final f = await mountShelf(t);
        await selectShelf(t, ['novel-watched-820100']);
        await shelfTap(t, 'shelf-remove');
        f.change(kind);
        await settleImageWidgets(t);
        expect(sh('shelf-confirm-dialog'), findsNothing);
        expect(sh('shelf-remove'), findsNothing);
        expect(f.novels.writeIds, isEmpty);
      },
    );
  }
  for (final kind in ['account', 'user', 'novels']) {
    testWidgets('V2 $kind change cancels batch and prevents later items', (
      t,
    ) async {
      final f = await mountShelf(t), old = f.novels;
      old.writeGate = Completer<void>();
      await selectShelf(t, ['novel-watched-820100', 'novel-watched-820200']);
      await shelfTap(t, 'shelf-remove');
      await t.tap(sh('shelf-confirm'));
      await t.pump();
      await t.pump();
      f.change(kind);
      await settleImageWidgets(t);
      expect(old.writeSignals.single!.isCancelled, isTrue);
      old.writeGate!.complete();
      await settleImageWidgets(t);
      expect(old.writeIds, ['820100']);
    });
  }
  testWidgets(
    'V2 guest never fetches remote and login returns to selected tab',
    (t) async {
      final f = ShelfFixture()..user = null;
      await mountShelf(t, fixture: f);
      expect(f.novels.cursors, isEmpty);
      expect(f.manga.cursors, isEmpty);
      await shelfTap(t, 'shelf-status-action');
      expect(find.text('login:/reading?tab=novels'), findsOneWidget);
    },
  );
  testWidgets('V2 guest can view local records without account', (t) async {
    final f = ShelfFixture()
      ..user = null
      ..seed();
    await mountShelf(t, fixture: f);
    await shelfTap(t, 'shelf-status-secondary');
    expect(sh('novel-continue-820003'), findsOneWidget);
    expect(f.novels.cursors, isEmpty);
  });
  testWidgets(
    'V2 empty page with cursor continues manually and stops repeated cursor',
    (t) async {
      final f = ShelfFixture();
      f.novels.ids = [];
      f.novels.next = const ShelfCursor();
      f.novels.laterNext = const ShelfCursor();
      await mountShelf(t, fixture: f);
      expect(f.novels.cursors.length, 1);
      await shelfTap(t, 'shelf-load-more');
      expect(f.novels.cursors.length, 2);
      expect(sh('novel-watched-820300'), findsOneWidget);
      expect(sh('shelf-loop-reload'), findsOneWidget);
    },
  );
  testWidgets('V2 append failure keeps cursor and retry deduplicates', (
    t,
  ) async {
    final f = ShelfFixture();
    f.novels.next = const ShelfCursor();
    f.novels.failAppend = true;
    await mountShelf(t, fixture: f);
    await shelfTap(t, 'shelf-load-more');
    f.novels.failAppend = false;
    await shelfTap(t, 'shelf-page-retry');
    expect(sh('novel-watched-820300'), findsOneWidget);
    expect(sh('novel-watched-820400'), findsOneWidget);
    expect(f.novels.cursors, [null, const ShelfCursor(), const ShelfCursor()]);
  });
  for (final kind in ['mangaLocal', 'novelLocal']) {
    testWidgets(
      'V2 $kind read timeout allows retry without overwriting history',
      (t) async {
        final f = ShelfFixture()..seed();
        if (kind == 'mangaLocal') {
          f.mangaLocal.readGate = Completer<MangaReadingLibrary>();
        } else {
          f.novelLocal.readGate = Completer<NovelLibrary>();
        }
        await mountShelf(t, fixture: f, tab: ShelfTab.local);
        await t.pump(const Duration(seconds: 21));
        await settleImageWidgets(t);
        expect(find.text('本机阅读记录读取失败'), findsOneWidget);
        if (kind == 'mangaLocal') {
          final gate = f.mangaLocal.readGate!;
          f.mangaLocal.readGate = null;
          gate.complete(f.mangaLocal.library);
        } else {
          final gate = f.novelLocal.readGate!;
          f.novelLocal.readGate = null;
          gate.complete(f.novelLocal.library);
        }
        await shelfTap(t, 'shelf-local-retry');
        expect(sh('manga-continue-860001'), findsOneWidget);
        expect(sh('novel-continue-820003'), findsOneWidget);
      },
    );
  }
  testWidgets('V2 content rule closes confirmation before any local mutation', (
    t,
  ) async {
    final f = ShelfFixture()..seed();
    await mountShelf(t, fixture: f, tab: ShelfTab.local);
    await selectShelf(t, ['novel-continue-820003']);
    await shelfTap(t, 'shelf-remove');
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: 'synthetic-author',
          ),
        );
    await settleImageWidgets(t);
    expect(sh('shelf-confirm-dialog'), findsNothing);
    expect(f.novelLocal.removed, isEmpty);
  });
  testWidgets('V2 fresh verification rejects mismatched series before write', (
    t,
  ) async {
    final f = await mountShelf(t);
    f.novels.badIdentity = true;
    await selectShelf(t, ['novel-watched-820100']);
    await shelfTap(t, 'shelf-remove');
    await shelfTap(t, 'shelf-confirm');
    expect(f.novels.writeIds, isEmpty);
    expect(find.text('已完成 0 项，1 项未完成。'), findsOneWidget);
  });
  testWidgets('V2 large dark filter and confirm actions remain reachable', (
    t,
  ) async {
    await mountShelf(t, large: true, dark: true);
    await shelfTap(t, 'shelf-filter');
    await shelfTap(t, 'shelf-filter-apply');
    await selectShelf(t, ['novel-watched-820100']);
    await shelfTap(t, 'shelf-remove');
    expect(sh('shelf-confirm'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('V2 direct back and empty discovery keep valid destinations', (
    t,
  ) async {
    final f = ShelfFixture();
    f.novels.ids = [];
    await mountShelf(t, fixture: f);
    await shelfTap(t, 'shelf-status-action');
    expect(find.text('destination:/novels'), findsOneWidget);
  });
}

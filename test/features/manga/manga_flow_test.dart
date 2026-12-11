import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import '../../support/image_loading.dart';
import '../../support/manga_reader_fakes.dart';
import '../../support/manga_flow_fakes.dart';

Future<MangaFixture> mountFlow(
  WidgetTester t, {
  bool continuous = true,
  bool paired = false,
  bool noPageSizes = false,
  bool noSizes = false,
  int? missing,
  int? failed,
  int initial = 11,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = flowFixture(
    continuous: continuous,
    paired: paired,
    noPageSizes: noPageSizes,
    noSizes: noSizes,
    missing: missing,
    initial: initial,
  );
  if (failed != null) f.bundle.failures.add(failed);
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  return f;
}

void main() {
  for (final phase in ['loading', 'failed']) {
    testWidgets('manga flow paired $phase avoids header page label overlap', (
      t,
    ) async {
      final f = flowFixture(continuous: false, paired: true, initial: 10);
      if (phase == 'failed') {
        f.bundle.failures.add(11);
      } else {
        f.bundle.gates[11] = Completer<ByteData>();
      }
      await f.mount(t, size: const Size(844, 600));
      addTearDown(() => f.dispose(t));
      expect(mangaKey('manga-status-page-11'), findsOneWidget);
      await showMangaControls(t);
      expect(mangaKey('manga-status-page-11'), findsNothing);
      expect(
        find.text(phase == 'failed' ? '第 12 页图片未加载' : '第 12 页加载中'),
        findsOneWidget,
      );
      expect(find.text('11–12 / 28'), findsOneWidget);
      if (phase == 'failed') {
        f.bundle.failures.clear();
        await t.tap(mangaKey('manga-retry-11'));
        await waitForRenderedImages(t);
        await mangaPump(t);
        expect(mangaKey('manga-status-11'), findsNothing);
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('manga flow old gallery callback cannot replace resized layout', (
    t,
  ) async {
    final f = await mountFlow(
      t,
      continuous: false,
      paired: true,
      initial: 10,
      size: const Size(844, 600),
    );
    await showMangaControls(t);
    final old = t
        .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
        .onPageChanged!;
    t.view.physicalSize = const Size(390, 844);
    await mangaPump(t);
    final writes = f.local.writes.length;
    old(7);
    await mangaPump(t);
    expect(find.text('11 / 28'), findsOneWidget);
    expect(f.local.writes.length, writes);
  });
  testWidgets('manga flow mixed ratios keep full width and eight pixel seam', (
    t,
  ) async {
    final f = await mountFlow(t);
    await flowOffset(t, 340);
    final a = t.getRect(mangaKey('manga-continuous-page-11')),
        b = t.getRect(mangaKey('manga-continuous-page-12'));
    expect(a.top, closeTo(-340, .01));
    expect(a.height, closeTo(842.05, .01));
    expect(b.top - a.bottom, closeTo(8, .01));
    expect(b.height, closeTo(390 * 1001 / 702, .01));
    expect(f.local.writes.last.pageIndex, 11);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'manga flow local retry keeps mixed neighbors and exact scroll anchor',
    (t) async {
      final f = await mountFlow(t, failed: 12);
      await flowOffset(t, 738.05);
      final sc = flowController(t),
          offset = sc.offset,
          before = Map<int, int>.of(f.bundle.counts);
      final a = t.getRect(mangaKey('manga-status-12')),
          b = t.getRect(mangaKey('manga-continuous-page-13'));
      expect(a.top, closeTo(112, .01));
      expect(b.top, closeTo(a.bottom + 8, .01));
      f.bundle.failures.clear();
      await t.tap(mangaKey('manga-retry-12'));
      await waitForRenderedImages(t);
      await mangaPump(t);
      expect(identical(sc, flowController(t)), isTrue);
      expect(sc.offset, offset);
      expect(f.bundle.counts[12], before[12]! + 1);
      for (final i in [11, 13]) {
        expect(f.bundle.counts[i], before[i]);
      }
      expect(t.getRect(mangaKey('manga-continuous-page-13')), b);
      expect(f.local.writes.last.pageIndex, 11);
    },
  );
  testWidgets(
    'manga flow omitted page sizes use same artwork ratio as status',
    (t) async {
      await mountFlow(t, noPageSizes: true, failed: 12, initial: 12);
      final page = t.getRect(mangaKey('manga-continuous-page-12')),
          status = t.getRect(mangaKey('manga-status-12'));
      expect(page.height, closeTo(390 * 1001 / 702, .01));
      expect(page, status);
      final next = t.getRect(mangaKey('manga-continuous-page-13'));
      expect(next.top - page.bottom, closeTo(8, .01));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga flow missing page uses fallback space without a request', (
    t,
  ) async {
    final f = await mountFlow(t, missing: 12, initial: 12);
    expect(
      t.getSize(mangaKey('manga-continuous-page-12')).height,
      closeTo(390 * 1001 / 702, .01),
    );
    expect(f.bundle.counts[12], isNull);
    expect(mangaKey('manga-retry-12'), findsNothing);
    expect(find.text('第 13 页暂无图片资源'), findsOneWidget);
  });
  testWidgets('manga flow no size height rotation restores page fraction', (
    t,
  ) async {
    final f = await mountFlow(t, noSizes: true, initial: 1);
    await flowOffset(t, 211);
    t.view.physicalSize = const Size(390, 600);
    await mangaPump(t);
    expect(
      t.getRect(mangaKey('manga-continuous-page-1')).top,
      closeTo(-150, .01),
    );
    expect(flowController(t).offset, closeTo(608 + 150, .01));
    expect(f.local.writes.last.pageIndex, 1);
  });
  testWidgets(
    'manga flow mixed width rotation preserves page fractional position',
    (t) async {
      await mountFlow(t);
      await flowOffset(t, 340);
      t.view.physicalSize = const Size(600, 844);
      await mangaPump(t);
      expect(
        t.getRect(mangaKey('manga-continuous-page-11')).top,
        closeTo(-340 * 600 / 390, .01),
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga flow controls and sheets retain same scroll controller', (
    t,
  ) async {
    await mountFlow(t);
    await flowOffset(t, 340);
    final c = flowController(t), offset = c.offset;
    await showMangaControls(t);
    await mangaTap(t, 'manga-settings');
    await mangaTap(t, 'manga-sheet-close');
    expect(identical(c, flowController(t)), isTrue);
    expect(c.offset, offset);
    await mangaTap(t, 'manga-overview');
    await mangaTap(t, 'manga-sheet-close');
    expect(c.offset, offset);
  });
  testWidgets(
    'manga flow returning unchanged page preserves continuous fraction',
    (t) async {
      await mountFlow(t);
      await flowOffset(t, 340);
      await flowMode(t, MangaReadingMode.rightToLeft);
      await flowMode(t, MangaReadingMode.continuous);
      expect(
        t.getRect(mangaKey('manga-continuous-page-11')).top,
        closeTo(-340, .01),
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'manga flow swiping paged reader clears previous continuous fraction',
    (t) async {
      final f = await mountFlow(t);
      await flowOffset(t, 340);
      await flowMode(t, MangaReadingMode.rightToLeft);
      await t.fling(find.byType(PhotoViewGallery), const Offset(300, 0), 1000);
      await mangaPump(t, count: 25);
      expect(find.text('13 / 28'), findsOneWidget);
      await flowMode(t, MangaReadingMode.continuous);
      expect(
        t.getRect(mangaKey('manga-continuous-page-12')).top,
        closeTo(0, .01),
      );
      expect(f.local.writes.last.pageIndex, 12);
    },
  );
  for (final kind in ['account', 'user', 'remote', 'local', 'chapters']) {
    testWidgets('manga flow $kind replacement blocks continuous stale retry', (
      t,
    ) async {
      final f = await mountFlow(t, failed: 12, initial: 12);
      final old = t.widget<TextButton>(mangaKey('manga-retry-12')).onPressed!;
      final before = f.bundle.counts[12];
      f.change(kind);
      old();
      expect(f.bundle.counts[12], before);
      await mangaPump(t);
      final after = f.bundle.counts[12];
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], after);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'manga flow wide controls preserve fixed actions and real spread',
    (t) async {
      final f = await mountFlow(
        t,
        continuous: false,
        paired: true,
        initial: 10,
        size: const Size(844, 600),
      );
      await showMangaControls(t);
      final left = t.getRect(
            find.byKey(const ValueKey(('manga-synthetic', 11))),
          ),
          right = t.getRect(
            find.byKey(const ValueKey(('manga-synthetic', 10))),
          );
      expect(right.left - left.right, closeTo(2, .01));
      expect(left.height, 600);
      expect(right.height, 600);
      expect(right.width, closeTo(600 * 7800 / 16841, .01));
      expect(t.getSize(mangaKey('manga-page-jump')).width, 134);
      expect(t.getSize(mangaKey('manga-overview')).width, 69);
      expect(find.text('11–12 / 28'), findsOneWidget);
      await mangaTap(t, 'manga-next');
      expect(find.text('13–14 / 28'), findsOneWidget);
      expect(f.local.writes.last.pageIndex, 12);
    },
  );
  for (final size in [const Size(760, 600), const Size(844, 390)]) {
    testWidgets('manga flow wide threshold actions remain reachable at $size', (
      t,
    ) async {
      await mountFlow(
        t,
        continuous: false,
        paired: true,
        initial: 10,
        size: size,
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-overview');
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-next');
      expect(find.text('13–14 / 28'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'manga flow wide controls stale callback cannot jump after resize',
    (t) async {
      final f = await mountFlow(
        t,
        continuous: false,
        paired: true,
        initial: 10,
        size: const Size(844, 600),
      );
      await showMangaControls(t);
      final old = t.widget<TextButton>(mangaKey('manga-next')).onPressed!;
      t.view.physicalSize = const Size(390, 844);
      await mangaPump(t);
      final before = f.local.writes.length;
      old();
      await mangaPump(t);
      expect(f.local.writes.length, before);
      expect(find.text('11 / 28'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga flow late image never rewinds continuous scroll', (
    t,
  ) async {
    final f = flowFixture();
    f.bundle.gates[12] = Completer<ByteData>();
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    await flowOffset(t, 738.05);
    await flowOffset(t, 600);
    final c = flowController(t), position = c.offset;
    f.bundle.gates[12]!.complete(f.bundle.pixels);
    await waitForRenderedImages(t);
    await mangaPump(t);
    expect(c.offset, position);
    expect(t.takeException(), isNull);
  });
}

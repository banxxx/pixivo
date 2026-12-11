import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/presentation/manga_status_icon.dart';

import '../../support/image_loading.dart';
import '../../support/manga_reader_fakes.dart';

VoidCallback retry(WidgetTester t) =>
    t.widget<TextButton>(mangaKey('manga-retry-12')).onPressed!;
Future<MangaFixture> failed(
  WidgetTester t, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = MangaFixture(initialPage: 12)..bundle.failures.add(12);
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  await showMangaControls(t);
  return f;
}

void main() {
  testWidgets(
    'manga page states duplicate retry and old success callback cannot reload',
    (t) async {
      final f = await failed(t);
      final before = f.bundle.counts[12]!;
      final gallery = t.element(find.byType(PhotoViewGallery));
      f.bundle.failures.clear();
      final gate = Completer<ByteData>();
      f.bundle.gates[12] = gate;
      final old = retry(t);
      old();
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], before + 1);
      expect(mangaKey('manga-retry-12'), findsNothing);
      expect(find.text('第 13 页加载中'), findsOneWidget);
      expect(
        t.widget<TextButton>(mangaKey('manga-translation')).onPressed,
        isNull,
      );
      gate.complete(f.bundle.pixels);
      await waitForRenderedImages(t);
      await mangaPump(t);
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], before + 1);
      expect(
        identical(t.element(find.byType(PhotoViewGallery)), gallery),
        isTrue,
      );
      expect(
        t.widget<TextButton>(mangaKey('manga-translation')).onPressed,
        isNotNull,
      );
      expect(find.text('13 / 28'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'manga page states failed retry stays local and allows explicit retry again',
    (t) async {
      final f = await failed(t);
      final counts = Map<int, int>.of(f.bundle.counts);
      final writes = f.local.writes.length;
      final old = retry(t);
      old();
      await mangaPump(t);
      expect(find.text('第 13 页图片未加载'), findsOneWidget);
      expect(f.bundle.counts[12], counts[12]! + 1);
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], counts[12]! + 1);
      for (final e in counts.entries) {
        if (e.key != 12) expect(f.bundle.counts[e.key], e.value);
      }
      f.bundle.failures.clear();
      await mangaTap(t, 'manga-retry-12');
      await waitForRenderedImages(t);
      expect(f.bundle.counts[12], counts[12]! + 2);
      expect(f.local.writes.length, writes);
      expect(find.text('13 / 28'), findsOneWidget);
    },
  );
  for (final destination in ['next', 'sheet', 'covered', 'disposed']) {
    testWidgets('manga page states stale retry blocked after $destination', (
      t,
    ) async {
      final f = await failed(t);
      final old = retry(t);
      switch (destination) {
        case 'next':
          await mangaTap(t, 'manga-next');
        case 'sheet':
          await mangaTap(t, 'manga-settings');
        case 'covered':
          f.router.push('/artworks/cover');
          await mangaPump(t);
        case 'disposed':
          await f.dispose(t);
      }
      final before = f.bundle.counts[12];
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], before);
      expect(t.takeException(), isNull);
    });
  }
  for (final kind in ['account', 'user', 'remote', 'local', 'chapters']) {
    testWidgets(
      'manga page states $kind replacement blocks old retry immediately',
      (t) async {
        final f = await failed(t);
        final old = retry(t);
        final before = f.bundle.counts[12];
        f.change(kind);
        old();
        // Synchronous old callbacks must not start an eviction before rebuild.
        expect(f.bundle.counts[12], before);
        await mangaPump(t);
        final after = f.bundle.counts[12];
        old();
        await mangaPump(t);
        expect(f.bundle.counts[12], after);
        expect(f.local.writes.every((v) => v.pageIndex == 12), isTrue);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'manga page states late image completion preserves later page and progress',
    (t) async {
      final f = MangaFixture(initialPage: 12);
      final gate = Completer<ByteData>();
      f.bundle.gates[12] = gate;
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await showMangaControls(t);
      await mangaTap(t, 'manga-next');
      final writes = f.local.writes.length;
      gate.complete(f.bundle.pixels);
      await mangaPump(t);
      expect(find.text('14 / 28'), findsOneWidget);
      expect(f.local.writes.last.pageIndex, 13);
      expect(f.local.writes.length, writes);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'manga page states loading can navigate without fabricated progress',
    (t) async {
      final f = MangaFixture(initialPage: 12)
        ..bundle.gates[12] = Completer<ByteData>();
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await showMangaControls(t);
      expect(find.text('第 13 页加载中'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(mangaKey('manga-retry-12'), findsNothing);
      final rect = t.getRect(mangaKey('manga-status-12'));
      expect(rect.width / rect.height, closeTo(702 / 1001, .0001));
      await mangaTap(t, 'manga-previous');
      expect(find.text('12 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'manga page states missing resource retains index and has no fake retry',
    (t) async {
      final f = MangaFixture(
        initialPage: 12,
        detail: mangaReaderDetail(missing: 12),
      );
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await showMangaControls(t);
      expect(find.text('第 13 页暂无图片资源'), findsOneWidget);
      expect(mangaKey('manga-retry-12'), findsNothing);
      expect(f.bundle.counts[12], isNull);
      await mangaTap(t, 'manga-next');
      expect(find.text('14 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'manga page states thumbnail retry stays in overview and preserves position',
    (t) async {
      final f = await failed(t);
      await mangaTap(t, 'manga-overview');
      final button = find.descendant(
        of: mangaKey('manga-overview-grid'),
        matching: mangaKey('manga-retry-12'),
      );
      final old = t.widget<TextButton>(button).onPressed!;
      final before = f.bundle.counts[12]!;
      f.bundle.failures.clear();
      await t.ensureVisible(button);
      await t.tap(button);
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], before + 1);
      expect(mangaKey('manga-overview-grid'), findsOneWidget);
      expect(f.local.writes.last.pageIndex, 12);
      await mangaTap(t, 'manga-sheet-close');
      old();
      await mangaPump(t);
      expect(f.bundle.counts[12], before + 1);
      expect(t.takeException(), isNull);
    },
  );
  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('manga page states large text retry reachable at $size', (
      t,
    ) async {
      final f = await failed(t, size: size, scale: 2);
      expect(mangaKey('manga-status-page-12'), findsNothing);
      f.bundle.failures.clear();
      await t.drag(mangaKey('manga-status-scroll-12'), const Offset(0, -400));
      await mangaPump(t);
      final target = t.getRect(mangaKey('manga-retry-12'));
      expect(
        target.top,
        greaterThanOrEqualTo(t.getRect(mangaKey('manga-top-controls')).bottom),
      );
      expect(
        target.bottom,
        lessThanOrEqualTo(t.getRect(mangaKey('manga-bottom-controls')).top),
      );
      await t.tap(mangaKey('manga-retry-12'));
      await waitForRenderedImages(t);
      await mangaPump(t);
      expect(mangaKey('manga-retry-12'), findsNothing);
      expect(f.local.writes.last.pageIndex, 12);
      expect(t.takeException(), isNull);
    });
  }
  for (final mode in [
    'wide-fit',
    'paired',
    'portrait-with-paired-preference',
  ]) {
    testWidgets(
      'manga page states adaptive retry preserves geometry in $mode',
      (t) async {
        final paired = mode != 'wide-fit';
        final f = MangaFixture(
          initialPage: 12,
          local: MangaReaderLocal()
            ..library = MangaReadingLibrary(
              preferences: MangaReadingPreferences(
                doublePage: paired,
                imageFit: mode == 'paired'
                    ? MangaImageFit.screen
                    : MangaImageFit.width,
              ),
            ),
        )..bundle.failures.add(12);
        await f.mount(
          t,
          size: mode.startsWith('portrait')
              ? const Size(320, 568)
              : const Size(844, 390),
          scale: 2,
        );
        addTearDown(() => f.dispose(t));
        await showMangaControls(t);
        final pageRect = t.getRect(mangaKey('manga-status-12'));
        expect(pageRect.width / pageRect.height, closeTo(702 / 1001, .0001));
        final gallery = t.element(find.byType(PhotoViewGallery));
        f.bundle.failures.clear();
        await t.drag(mangaKey('manga-status-scroll-12'), const Offset(0, -600));
        await mangaPump(t);
        await t.tap(mangaKey('manga-retry-12'));
        await waitForRenderedImages(t);
        await mangaPump(t);
        expect(mangaKey('manga-retry-12'), findsNothing);
        expect(f.local.writes.last.pageIndex, 12);
        expect(
          identical(gallery, t.element(find.byType(PhotoViewGallery))),
          isTrue,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'manga page states loading icon honors reduced motion and resumes',
    (t) async {
      Future<void> mount(bool reduced, bool loading) => t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: MangaStatusIcon(loading: loading),
          ),
        ),
      );
      await mount(false, true);
      await t.pump(const Duration(milliseconds: 300));
      final turns = t
          .widget<RotationTransition>(find.byType(RotationTransition))
          .turns;
      expect(turns.value, greaterThan(0));
      await mount(true, true);
      await t.pump(const Duration(milliseconds: 300));
      expect(turns.value, 0);
      await mount(false, true);
      await t.pump(const Duration(milliseconds: 300));
      expect(turns.value, greaterThan(0));
      await mount(false, false);
      await t.pump(const Duration(milliseconds: 300));
      expect(turns.value, 0);
      expect(t.takeException(), isNull);
    },
  );
}

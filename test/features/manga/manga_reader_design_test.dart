import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import '../../support/manga_reader_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets('S3 stale preference failure cannot pollute replacement reader', (
    t,
  ) async {
    final local = MangaReaderLocal();
    final f = await mountMangaReader(t, local: local);
    await showMangaControls(t);
    await mangaTap(t, 'manga-settings');
    local.preferenceGate = Completer<void>();
    local.failPreferences = true;
    await t.tap(mangaKey('manga-show-page'));
    await mangaPump(t);
    f.change('remote');
    await mangaPump(t);
    local.preferenceGate!.complete();
    await mangaPump(t);
    expect(f.container.read(mangaReadingProvider).failure, isNull);
    expect(
      f.container
          .read(mangaReadingProvider)
          .library!
          .preferences
          .showPageNumber,
      false,
    );
  });
  testWidgets(
    'S3 restoration failure prevents overwrite and explicit retry loads library',
    (t) async {
      final local = MangaReaderLocal()..failRead = true;
      final f = await mountMangaReader(t, local: local);
      expect(find.byType(PhotoViewGallery), findsNothing);
      expect(local.writes, isEmpty);
      local.failRead = false;
      f.container.invalidate(mangaReadingProvider);
      await mangaPump(t);
      expect(find.byType(PhotoViewGallery), findsOneWidget);
      expect(local.writes.last.pageIndex, 11);
    },
  );
  testWidgets(
    'S3 slider selects exact index and single-page slider is disabled',
    (t) async {
      final first = await mountMangaReader(t);
      await showMangaControls(t);
      final slider = t.widget<Slider>(mangaKey('manga-progress-slider'));
      slider.onChanged!(18);
      await mangaPump(t);
      expect(find.text('19 / 28'), findsOneWidget);
      await first.dispose(t);
      await mountMangaReader(
        t,
        detail: mangaReaderDetail(count: 1),
        initialPage: 0,
      );
      await showMangaControls(t);
      expect(
        t.widget<Slider>(mangaKey('manga-progress-slider')).onChanged,
        isNull,
      );
    },
  );

  testWidgets('S3 starts immersive without controls or permanent thumbnails', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    expect(mangaKey('manga-top-controls'), findsNothing);
    expect(mangaKey('manga-immersive-counter'), findsNothing);
    expect(find.byType(GridView), findsNothing);
    expect(f.systemUi.last, isTrue);
    final gallery = t.element(find.byType(PhotoViewGallery));
    await showMangaControls(t);
    expect(find.text('12 / 28'), findsOneWidget);
    expect(f.systemUi.last, isFalse);
    await showMangaControls(t);
    expect(
      identical(t.element(find.byType(PhotoViewGallery)), gallery),
      isTrue,
    );
    expect(mangaKey('manga-bottom-controls'), findsNothing);
  });
  testWidgets('S3 controls follow direction and change logical progress', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    expect(
      t.getCenter(mangaKey('manga-next')).dx,
      lessThan(t.getCenter(mangaKey('manga-previous')).dx),
    );
    await mangaTap(t, 'manga-next');
    expect(find.text('13 / 28'), findsOneWidget);
    await mangaTap(t, 'manga-settings');
    await mangaTap(t, 'manga-option-MangaReadingMode.leftToRight');
    await mangaTap(t, 'manga-sheet-close');
    expect(find.text('13 / 28'), findsOneWidget);
    expect(
      t.getCenter(mangaKey('manga-next')).dx,
      greaterThan(t.getCenter(mangaKey('manga-previous')).dx),
    );
    await t.drag(find.byType(PhotoViewGallery), const Offset(-300, 0));
    await mangaPump(t);
    expect(find.text('14 / 28'), findsOneWidget);
    expect(f.local.library.entries.first.pageIndex, 13);
  });
  testWidgets(
    'S3 badge preference preserves gallery and appears only while immersive',
    (t) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      final gallery = t.element(find.byType(PhotoViewGallery));
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-show-page');
      await mangaTap(t, 'manga-sheet-close');
      expect(
        identical(t.element(find.byType(PhotoViewGallery)), gallery),
        isTrue,
      );
      expect(mangaKey('manga-immersive-counter'), findsNothing);
      await showMangaControls(t);
      expect(mangaKey('manga-immersive-counter'), findsOneWidget);
      expect(f.local.library.preferences.showPageNumber, isTrue);
    },
  );
  testWidgets(
    'S3 failed preference keeps confirmed setting and permits explicit retry',
    (t) async {
      final local = MangaReaderLocal()..failPreferences = true;
      final f = await mountMangaReader(t, local: local);
      await showMangaControls(t);
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-show-page');
      expect(mangaKey('manga-settings-failed'), findsOneWidget);
      expect(f.local.library.preferences.showPageNumber, isFalse);
      local.failPreferences = false;
      await mangaTap(t, 'manga-show-page');
      expect(local.preferenceWrites, 2);
      expect(local.library.preferences.showPageNumber, isTrue);
    },
  );
  testWidgets(
    'S3 turning off remember prevents later progress and restoration',
    (t) async {
      final local = MangaReaderLocal()
        ..library = MangaReadingLibrary(
          preferences: const MangaReadingPreferences(rememberPosition: false),
          entries: [
            MangaReadingProgress(
              artwork: mangaReaderDetail().artwork,
              pageIndex: 8,
              pageCount: 28,
              updatedAt: DateTime.utc(2026),
            ),
          ],
        );
      await mountMangaReader(t, local: local, initialPage: null);
      await showMangaControls(t);
      expect(find.text('1 / 28'), findsOneWidget);
      await mangaTap(t, 'manga-next');
      expect(local.writes, isEmpty);
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-remember');
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-next');
      expect(local.writes.last.pageIndex, 2);
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-remember');
      await mangaTap(t, 'manga-sheet-close');
      final count = local.writes.length;
      await mangaTap(t, 'manga-next');
      expect(local.writes.length, count);
    },
  );
  testWidgets('S3 fit width uses source ratio and retains the logical page', (
    t,
  ) async {
    await mountMangaReader(t, size: const Size(844, 390));
    await showMangaControls(t);
    await mangaTap(t, 'manga-settings');
    await mangaTap(t, 'manga-option-MangaImageFit.width');
    await mangaTap(t, 'manga-sheet-close');
    await waitForRenderedImages(t, allowErrors: true);
    await mangaPump(t);
    final gallery = t.widget<PhotoViewGallery>(find.byType(PhotoViewGallery));
    final options = gallery.builder!(
      t.element(find.byType(PhotoViewGallery)),
      11,
    );
    expect(options.childSize!.height, closeTo(844 * 1001 / 702, .01));
    expect(options.basePosition, Alignment.topCenter);
    expect(find.text('12 / 28'), findsOneWidget);
    await t.tapAt(const Offset(422, 150));
    await mangaPump(t);
    final image = find.byKey(const ValueKey(('manga-synthetic', 11)));
    final before = t.getTopLeft(image).dy;
    final drag = await t.startGesture(const Offset(422, 200));
    await drag.moveBy(const Offset(0, -30));
    await t.pump(const Duration(milliseconds: 50));
    await drag.moveBy(const Offset(0, -60));
    await t.pump(const Duration(milliseconds: 50));
    await drag.moveBy(const Offset(0, -60));
    await drag.up();
    await mangaPump(t);
    expect(t.getTopLeft(image).dy, lessThan(before));
    await t.tapAt(const Offset(422, 150));
    await mangaPump(t);
    expect(find.text('12 / 28'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'S3 overview starts near current page and selecting dismisses directly',
    (t) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-overview');
      expect(mangaKey('manga-index-11').hitTestable(), findsOneWidget);
      expect(find.text('12 · 当前页'), findsOneWidget);
      await mangaTap(t, 'manga-index-12');
      expect(find.byType(GridView), findsNothing);
      expect(find.text('13 / 28'), findsOneWidget);
      expect(f.local.library.entries.first.pageIndex, 12);
    },
  );
  for (final input in ['', '0', '29', '999999999999999999999999']) {
    testWidgets('S3 jump rejects "$input" without changing original position', (
      t,
    ) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-page-jump');
      await t.enterText(mangaKey('manga-page-input'), input);
      await t.pump();
      expect(
        t.widget<FilledButton>(mangaKey('manga-jump-submit')).onPressed,
        isNull,
      );
      expect(find.text('请输入 1–28 范围内的页码'), findsOneWidget);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await mangaPump(t);
      expect(mangaKey('manga-page-input'), findsOneWidget);
      expect(f.local.library.entries.first.pageIndex, 11);
    });
  }
  testWidgets(
    'S3 valid jump and IME submit select exact page and retain input on error',
    (t) async {
      await mountMangaReader(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-page-jump');
      await t.enterText(mangaKey('manga-page-input'), '0');
      await t.pump();
      expect(
        t.widget<TextField>(mangaKey('manga-page-input')).controller!.text,
        '0',
      );
      await t.enterText(mangaKey('manga-page-input'), '18');
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.done);
      await mangaPump(t);
      expect(find.text('18 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 cancelling jump preserves gallery identity and current page',
    (t) async {
      await mountMangaReader(t);
      await showMangaControls(t);
      final gallery = t.element(find.byType(PhotoViewGallery));
      await mangaTap(t, 'manga-page-jump');
      await t.enterText(mangaKey('manga-page-input'), '18');
      await mangaTap(t, 'manga-sheet-close');
      expect(find.text('12 / 28'), findsOneWidget);
      expect(
        identical(t.element(find.byType(PhotoViewGallery)), gallery),
        isTrue,
      );
    },
  );
  for (final kind in ['account', 'user', 'local', 'remote']) {
    testWidgets(
      'S3 $kind replacement dismisses stale setting and ignores late result',
      (t) async {
        final local = MangaReaderLocal();
        final f = await mountMangaReader(t, local: local);
        await showMangaControls(t);
        await mangaTap(t, 'manga-settings');
        local.preferenceGate = Completer<void>();
        await t.tap(mangaKey('manga-show-page'));
        await mangaPump(t);
        f.change(kind);
        await mangaPump(t);
        expect(mangaKey('manga-show-page'), findsNothing);
        local.preferenceGate!.complete();
        await mangaPump(t);
        expect(
          f.container
              .read(mangaReadingProvider)
              .library!
              .preferences
              .showPageNumber,
          isFalse,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'S3 per-page failure retry leaves other resources and logical page intact',
    (t) async {
      final f = MangaFixture()..bundle.failures.add(11);
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await showMangaControls(t);
      expect(find.text('第 12 页图片未加载'), findsOneWidget);
      expect(
        t.widget<TextButton>(mangaKey('manga-translation')).onPressed,
        isNull,
      );
      final count = f.bundle.counts[11]!;
      f.bundle.failures.clear();
      await mangaTap(t, 'manga-retry-11');
      await waitForRenderedImages(t, allowErrors: true);
      await mangaPump(t);
      expect(f.bundle.counts[11], count + 1);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(
        t.widget<TextButton>(mangaKey('manga-translation')).onPressed,
        isNotNull,
      );
      expect(f.bundle.counts.keys.every((p) => p >= 10 && p <= 12), isTrue);
    },
  );
  testWidgets(
    'S3 pending page keeps its aspect ratio and allows reading next page',
    (t) async {
      final f = MangaFixture()..bundle.gates[11] = Completer<ByteData>();
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await showMangaControls(t);
      final r = t.getSize(mangaKey('manga-status-11'));
      expect(r.width / r.height, closeTo(702 / 1001, .001));
      expect(find.text('第 12 页加载中'), findsOneWidget);
      await mangaTap(t, 'manga-next');
      expect(find.text('13 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 missing metadata retains page number without a fabricated image request',
    (t) async {
      final f = await mountMangaReader(
        t,
        detail: mangaReaderDetail(missing: 11),
      );
      await showMangaControls(t);
      expect(find.text('第 12 页暂无图片资源'), findsOneWidget);
      expect(mangaKey('manga-retry-11'), findsNothing);
      expect(f.bundle.counts[11], isNull);
      await mangaTap(t, 'manga-next');
      expect(find.text('13 / 28'), findsOneWidget);
    },
  );
  testWidgets('S3 bookmark control uses shared artwork bookmark state', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    await mangaTap(t, 'bookmark-manga-synthetic');
    expect(
      f.container.read(bookmarkProvider('manga-synthetic')).isBookmarked,
      isTrue,
    );
  });
  testWidgets('S3 small large-text controls and settings remain reachable', (
    t,
  ) async {
    await mountMangaReader(t, size: const Size(320, 568), scale: 2);
    await showMangaControls(t);
    await mangaTap(t, 'manga-settings');
    await mangaTap(t, 'manga-show-page');
    await mangaTap(t, 'manga-sheet-close');
    await mangaTap(t, 'manga-next');
    expect(find.text('13 / 28'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('S3 unknown total does not claim known completion', (t) async {
    await mountMangaReader(t, detail: mangaReaderDetail(known: false));
    await showMangaControls(t);
    expect(find.textContaining('28（总数未知）'), findsOneWidget);
  });
}

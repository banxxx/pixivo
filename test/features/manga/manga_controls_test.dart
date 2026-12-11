import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';

import '../../support/manga_reader_fakes.dart';

class DelayedMangaBookmark extends DemoArtworkRepository {
  DelayedMangaBookmark(this.detail) : super(details: [detail]);
  final ArtworkDetail detail;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async => ArtworkDetail(
    artwork: detail.artwork.withBookmark(null),
    pages: detail.pages,
  );
  final gate = Completer<BookmarkDetail>();
  int checks = 0;
  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    checks++;
    return gate.future;
  }
}

VoidCallback toggle(WidgetTester t) => t
    .widget<Semantics>(
      find
          .ancestor(
            of: mangaKey('manga-viewport'),
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.onTap != null,
            ),
          )
          .first,
    )
    .properties
    .onTap!;
VoidCallback action(WidgetTester t, String key) =>
    t.widget<TextButton>(mangaKey(key)).onPressed!;
VoidCallback select(WidgetTester t, int index) =>
    t.widget<InkWell>(mangaKey('manga-index-$index')).onTap!;

void main() {
  testWidgets(
    'manga single page navigation is visibly disabled without writes',
    (t) async {
      final f = await mountMangaReader(
        t,
        detail: mangaReaderDetail(count: 1),
        initialPage: 0,
      );
      await showMangaControls(t);
      final before = f.local.writes.length;
      for (final key in ['manga-next', 'manga-previous']) {
        expect(t.widget<TextButton>(mangaKey(key)).onPressed, isNull);
        final label = t.widget<Text>(
          find.descendant(of: mangaKey(key), matching: find.byType(Text)),
        );
        expect(label.style!.color, Colors.white38);
      }
      expect(
        t.widget<Slider>(mangaKey('manga-progress-slider')).onChanged,
        isNull,
      );
      expect(f.local.writes.length, before);
    },
  );
  testWidgets(
    'manga controls live slider drag continues across rebuilt controls',
    (t) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      final slider = mangaKey('manga-progress-slider');
      final original = t.widget<Slider>(slider).onChanged!;
      final area = t.getRect(slider);
      final gesture = await t.startGesture(
        Offset(area.right - area.width * 11 / 27, area.center.dy),
      );
      await gesture.moveTo(Offset(area.left + area.width * .4, area.center.dy));
      await mangaPump(t);
      final first = f.local.writes.last.pageIndex;
      await gesture.moveTo(Offset(area.left + area.width * .2, area.center.dy));
      await mangaPump(t);
      await gesture.up();
      final last = f.local.writes.last.pageIndex;
      expect(first, greaterThan(11));
      expect(last, greaterThan(first));
      original(2);
      await mangaPump(t);
      expect(f.local.writes.last.pageIndex, last);
    },
  );
  testWidgets(
    'manga overview rotation keeps current page visible and selectable',
    (t) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-overview');
      t.view.physicalSize = const Size(844, 390);
      await mangaPump(t);
      expect(mangaKey('manga-index-11').hitTestable(), findsOneWidget);
      await mangaTap(t, 'manga-index-11');
      expect(f.local.writes.last.pageIndex, 11);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  for (final destination in ['current', 'hidden', 'covered']) {
    testWidgets(
      'manga bookmark delayed edit stays scoped to $destination controls',
      (t) async {
        final f = MangaFixture();
        final remote = DelayedMangaBookmark(f.detail);
        f.remote = remote;
        await f.mount(t);
        addTearDown(() => f.dispose(t));
        await showMangaControls(t);
        final semantics = find
            .ancestor(
              of: mangaKey('bookmark-manga-synthetic'),
              matching: find.byWidgetPredicate(
                (w) => w is Semantics && w.properties.onLongPress != null,
              ),
            )
            .first;
        final edit = t.widget<Semantics>(semantics).properties.onLongPress!;
        edit();
        edit();
        await mangaPump(t);
        expect(remote.checks, 1);
        if (destination == 'hidden') await showMangaControls(t);
        if (destination == 'covered') {
          f.router.push('/artworks/cover');
          await mangaPump(t);
        }
        remote.gate.complete(BookmarkDetail(isBookmarked: false));
        await mangaPump(t);
        expect(
          find.byKey(const ValueKey('bookmark-sheet-manga-synthetic')),
          destination == 'current' ? findsOneWidget : findsNothing,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('manga controls repeated and stale toggle preserves gallery', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    final gallery = t.element(find.byType(PhotoViewGallery));
    final old = toggle(t);
    old();
    old();
    await mangaPump(t);
    expect(mangaKey('manga-top-controls'), findsOneWidget);
    toggle(t)();
    await mangaPump(t);
    old();
    await mangaPump(t);
    expect(mangaKey('manga-top-controls'), findsNothing);
    expect(
      identical(gallery, t.element(find.byType(PhotoViewGallery))),
      isTrue,
    );
    expect(f.local.writes.last.pageIndex, 11);
    expect(f.systemUi.last, isTrue);
  });
  testWidgets('manga controls hidden stale actions cannot jump or bookmark', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    final next = action(t, 'manga-next');
    final slider = t
        .widget<Slider>(mangaKey('manga-progress-slider'))
        .onChanged!;
    final bookmark = t
        .widget<IconButton>(mangaKey('bookmark-manga-synthetic'))
        .onPressed!;
    final overview = action(t, 'manga-overview');
    final before = f.local.writes.length;
    await showMangaControls(t);
    next();
    slider(20);
    bookmark();
    overview();
    await mangaPump(t);
    expect(f.local.writes.length, before);
    expect(
      f.container.read(bookmarkProvider('manga-synthetic')).isBookmarked,
      isNot(true),
    );
    expect(mangaKey('manga-overview-grid'), findsNothing);
    await showMangaControls(t);
    next();
    slider(20);
    bookmark();
    overview();
    await mangaPump(t);
    expect(find.text('12 / 28'), findsOneWidget);
    expect(mangaKey('manga-overview-grid'), findsNothing);
  });
  testWidgets('manga controls covered route rejects retained actions', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    final next = action(t, 'manga-next'),
        overview = action(t, 'manga-overview');
    final oldToggle = toggle(t);
    final back = t.widget<IconButton>(mangaKey('manga-back')).onPressed!;
    final before = f.local.writes.length;
    f.router.push('/artworks/cover');
    await mangaPump(t);
    next();
    overview();
    oldToggle();
    back();
    await mangaPump(t);
    expect(find.text('合成作品详情'), findsOneWidget);
    expect(f.local.writes.length, before);
    f.router.pop();
    await mangaPump(t);
    expect(find.text('12 / 28'), findsOneWidget);
  });
  testWidgets('manga controls old gallery cannot replace a newer jump', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    final old = t
        .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
        .onPageChanged!;
    await mangaTap(t, 'manga-next');
    final before = f.local.writes.length;
    old(4);
    await mangaPump(t);
    expect(find.text('13 / 28'), findsOneWidget);
    expect(f.local.writes.length, before);
  });
  testWidgets('manga overview duplicate selection closes only its own route', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    await mangaTap(t, 'manga-overview');
    final pick = select(t, 12);
    final before = f.local.writes.length;
    pick();
    pick();
    await mangaPump(t);
    expect(mangaKey('manga-overview-grid'), findsNothing);
    expect(find.text('13 / 28'), findsOneWidget);
    expect(f.local.writes.length, before + 1);
    pick();
    await mangaPump(t);
    expect(find.text('13 / 28'), findsOneWidget);
  });
  testWidgets('manga overview dismissed callback cannot select or pop reader', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    await mangaTap(t, 'manga-overview');
    final pick = select(t, 12);
    final close = t
        .widget<IconButton>(mangaKey('manga-sheet-close'))
        .onPressed!;
    final before = f.local.writes.length;
    close();
    close();
    await mangaPump(t);
    pick();
    close();
    await mangaPump(t);
    expect(find.text('12 / 28'), findsOneWidget);
    expect(f.local.writes.length, before);
  });
  testWidgets(
    'manga overview reselecting current page retains gallery and progress',
    (t) async {
      final f = await mountMangaReader(t);
      await showMangaControls(t);
      final gallery = t.element(find.byType(PhotoViewGallery));
      final before = f.local.writes.length;
      await mangaTap(t, 'manga-overview');
      await mangaTap(t, 'manga-index-11');
      expect(
        identical(gallery, t.element(find.byType(PhotoViewGallery))),
        isTrue,
      );
      expect(f.local.writes.length, before);
      expect(find.text('12 / 28'), findsOneWidget);
    },
  );
  for (final known in [true, false]) {
    testWidgets('manga overview honest total known=$known', (t) async {
      await mountMangaReader(t, detail: mangaReaderDetail(known: known));
      await showMangaControls(t);
      await mangaTap(t, 'manga-overview');
      expect(
        find.text(known ? '上下滑动查看全部 28 页' : '上下滑动查看已加载页，完整页数未知'),
        findsOneWidget,
      );
      if (!known) expect(find.text('上下滑动查看全部 28 页'), findsNothing);
    });
  }
  testWidgets(
    'manga overview missing page retains original index without request',
    (t) async {
      final f = await mountMangaReader(
        t,
        detail: mangaReaderDetail(missing: 12),
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-overview');
      expect(find.text('13'), findsOneWidget);
      await mangaTap(t, 'manga-index-12');
      expect(find.text('13 / 28'), findsOneWidget);
      expect(f.local.writes.last.pageIndex, 12);
      expect(f.bundle.counts[12], isNull);
    },
  );
  testWidgets('manga overview last row starts within scroll extent', (t) async {
    await mountMangaReader(t, initialPage: 27);
    await showMangaControls(t);
    await mangaTap(t, 'manga-overview');
    expect(mangaKey('manga-index-27').hitTestable(), findsOneWidget);
    final grid = t.widget<GridView>(mangaKey('manga-overview-grid'));
    expect(
      grid.controller!.offset,
      lessThanOrEqualTo(grid.controller!.position.maxScrollExtent),
    );
    await mangaTap(t, 'manga-index-26');
    expect(find.text('27 / 28'), findsOneWidget);
  });
  testWidgets('manga overview can scroll back to first original page', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await showMangaControls(t);
    await mangaTap(t, 'manga-overview');
    t.widget<GridView>(mangaKey('manga-overview-grid')).controller!.jumpTo(0);
    await mangaPump(t);
    await mangaTap(t, 'manga-index-0');
    expect(find.text('1 / 28'), findsOneWidget);
    expect(f.local.writes.last.pageIndex, 0);
  });
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      'manga overview ignores stale selection after $change replacement',
      (t) async {
        final f = await mountMangaReader(t);
        await showMangaControls(t);
        await mangaTap(t, 'manga-overview');
        final pick = select(t, 12), oldLocal = f.local;
        f.change(change);
        pick();
        await mangaPump(t);
        pick();
        await mangaPump(t);
        expect(mangaKey('manga-overview-grid'), findsNothing);
        expect(oldLocal.writes.any((p) => p.pageIndex == 12), isFalse);
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final wide in [false, true]) {
    testWidgets(
      'manga overview adaptive layout wide=$wide keeps actions reachable',
      (t) async {
        await mountMangaReader(
          t,
          size: wide ? const Size(844, 390) : const Size(320, 568),
          scale: wide ? 1 : 2,
        );
        await showMangaControls(t);
        await mangaTap(t, 'manga-overview');
        expect(mangaKey('manga-index-11').hitTestable(), findsOneWidget);
        expect(mangaKey('manga-sheet-close').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        await mangaTap(t, 'manga-index-11');
        expect(mangaKey('manga-overview-grid'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}

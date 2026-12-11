import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../support/image_loading.dart';
import '../../support/manga_continuation_fakes.dart';
import '../../support/manga_reader_fakes.dart';

ScrollController continuousController(WidgetTester t) =>
    t.widget<ListView>(mangaKey('manga-continuous-list')).controller!;

void main() {
  testWidgets(
    'S3 content gate invalidation dismisses completion and blocks next action',
    (t) async {
      final f = await mountMangaContinuation(t, initialPage: 27);
      await showMangaControls(t);
      await mangaTap(t, 'manga-finish');
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(
              kind: HiddenContentKind.artwork,
              value: f.detail.artwork.id,
            ),
          );
      await mangaPump(t);
      expect(mangaKey('manga-completion-sheet'), findsNothing);
      expect(mangaKey('manga-continue-next'), findsNothing);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
    },
  );
  testWidgets(
    'S3 dismissed chapter preflight cannot navigate after late success',
    (t) async {
      final current = mangaReaderDetail(),
          next = mangaReaderDetail(id: 'chapter-next');
      final f = await mountMangaContinuation(t, details: [current, next]);
      final remote = ContinuationArtworkRepository([current, next])
        ..gate = Completer();
      f.remote = remote;
      f.container.invalidate(artworkRepositoryProvider);
      await mangaPump(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      await mangaTap(t, 'manga-chapter-chapter-next');
      await mangaTap(t, 'manga-sheet-close');
      remote.gate!.complete(next);
      await mangaPump(t);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
      expect(mangaKey('manga-chapter-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'S3 completion cannot skip an unavailable immediate next chapter',
    (t) async {
      final current = mangaReaderDetail();
      final repo = MangaContinuationRepository([
        continuationChapter(mangaReaderDetail(id: 'newest')),
        const MangaChapter(id: 'unavailable', title: 'Private title'),
        continuationChapter(current),
      ]);
      await mountMangaContinuation(t, chapters: repo, initialPage: 27);
      await showMangaControls(t);
      await mangaTap(t, 'manga-finish');
      expect(mangaKey('manga-continue-next'), findsNothing);
      expect(find.textContaining('已读到最新'), findsNothing);
      expect(find.text('Private title'), findsNothing);
      expect(find.text('章节暂不可用，当前阅读位置已保留'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 continuous sheets and controls preserve fractional scroll anchor',
    (t) async {
      await mountMangaContinuation(t, continuous: true);
      final sc = continuousController(t);
      sc.jumpTo(sc.offset + 140);
      await mangaPump(t);
      final offset = sc.offset;
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      await mangaTap(t, 'manga-sheet-close');
      expect(identical(sc, continuousController(t)), isTrue);
      expect(sc.offset, closeTo(offset, .01));
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-sheet-close');
      expect(sc.offset, closeTo(offset, .01));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'S3 continuous retry changes only failed image and retains neighbors and offset',
    (t) async {
      final f = MangaFixture(
        initialPage: 11,
        local: MangaReaderLocal()
          ..library = MangaReadingLibrary(
            preferences: const MangaReadingPreferences(
              mode: MangaReadingMode.continuous,
            ),
          ),
      )..bundle.failures.add(12);
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      final sc = continuousController(t);
      sc.jumpTo(sc.offset + 450);
      await mangaPump(t);
      final offset = sc.offset, before = Map<int, int>.of(f.bundle.counts);
      expect(mangaKey('manga-status-12'), findsOneWidget);
      f.bundle.failures.clear();
      await t.tap(mangaKey('manga-retry-12'));
      await waitForRenderedImages(t, allowErrors: true);
      await mangaPump(t);
      expect(sc.offset, closeTo(offset, .01));
      expect(f.bundle.counts[12], before[12]! + 1);
      for (final n in [11, 13]) {
        expect(f.bundle.counts[n], before[n]);
      }
      expect(mangaKey('manga-status-12'), findsNothing);
    },
  );
  testWidgets(
    'S3 continuous anchor updates logical progress and ending remains reachable',
    (t) async {
      final f = await mountMangaContinuation(
        t,
        continuous: true,
        initialPage: 0,
        count: 3,
      );
      final sc = continuousController(t);
      sc.jumpTo(600);
      await mangaPump(t);
      expect(
        f.container
            .read(mangaReadingProvider)
            .library!
            .forArtwork(f.detail.artwork.id)!
            .pageIndex,
        1,
      );
      sc.jumpTo(sc.position.maxScrollExtent);
      await mangaPump(t);
      await mangaTap(t, 'manga-continuous-finish');
      expect(mangaKey('manga-completion-sheet'), findsOneWidget);
      expect(
        f.container
            .read(mangaReadingProvider)
            .library!
            .forArtwork(f.detail.artwork.id)!
            .completed,
        isTrue,
      );
    },
  );
  testWidgets('S3 continuous width change preserves page fraction', (t) async {
    await mountMangaContinuation(t, continuous: true, initialPage: 1);
    var sc = continuousController(t);
    sc.jumpTo(sc.offset + 180);
    await mangaPump(t);
    t.view.physicalSize = const Size(600, 844);
    await mangaPump(t);
    sc = continuousController(t);
    final h = 600 * 1001 / 702;
    expect(sc.offset, closeTo(h + 8 + 180 * 600 / 390, .1));
  });
  testWidgets(
    'S3 wide spread uses adjacent complete pages and compact controls',
    (t) async {
      await mountMangaContinuation(
        t,
        doublePage: true,
        size: const Size(844, 600),
        initialPage: 10,
      );
      await showMangaControls(t);
      expect(find.text('11–12 / 28'), findsOneWidget);
      expect(find.text('下一组'), findsOneWidget);
      final a = t.getRect(find.byKey(const ValueKey(('manga-synthetic', 10))));
      final b = t.getRect(find.byKey(const ValueKey(('manga-synthetic', 11))));
      expect(a.left - b.right, closeTo(2, .01));
      expect(a.height, closeTo(600, .01));
      expect(a.width / a.height, closeTo(702 / 1001, .01));
      await mangaTap(t, 'manga-next');
      expect(find.text('13–14 / 28'), findsOneWidget);
    },
  );
  testWidgets('S3 odd final spread never invents a partner page', (t) async {
    await mountMangaContinuation(
      t,
      doublePage: true,
      size: const Size(844, 600),
      initialPage: 4,
      count: 5,
    );
    await showMangaControls(t);
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.byKey(const ValueKey(('manga-synthetic', 5))), findsNothing);
    expect(t.widget<TextButton>(mangaKey('manga-next')).onPressed, isNull);
  });
  testWidgets(
    'S3 wide settings constrain width disable width-fit while paired and restore selection',
    (t) async {
      await mountMangaContinuation(
        t,
        doublePage: true,
        size: const Size(844, 600),
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-settings');
      expect(t.getSize(find.byType(AppFrostedModalSurface)).width, 420);
      expect(
        t
            .widget<TextButton>(mangaKey('manga-option-MangaImageFit.width'))
            .onPressed,
        isNull,
      );
      await mangaTap(t, 'manga-double-page');
      expect(
        t
            .widget<TextButton>(mangaKey('manga-option-MangaImageFit.width'))
            .onPressed,
        isNotNull,
      );
      await mangaTap(t, 'manga-option-MangaImageFit.width');
      await mangaTap(t, 'manga-sheet-close');
      expect(find.text('12 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 wide continuous stays single and paired preference returns on paged mode',
    (t) async {
      await mountMangaContinuation(
        t,
        doublePage: true,
        size: const Size(844, 600),
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-option-MangaReadingMode.continuous');
      await mangaTap(t, 'manga-sheet-close');
      expect(mangaKey('manga-continuous-list'), findsOneWidget);
      await mangaTap(t, 'manga-settings');
      await mangaTap(t, 'manga-option-MangaReadingMode.leftToRight');
      await mangaTap(t, 'manga-sheet-close');
      expect(find.text('11–12 / 28'), findsOneWidget);
    },
  );
  testWidgets('S3 current chapter closes directory without replacing gallery', (
    t,
  ) async {
    await mountMangaContinuation(t);
    await showMangaControls(t);
    final element = t.element(find.byType(PhotoViewGallery));
    await mangaTap(t, 'manga-chapters');
    await mangaTap(t, 'manga-chapter-manga-synthetic');
    expect(mangaKey('manga-chapter-sheet'), findsNothing);
    expect(
      identical(element, t.element(find.byType(PhotoViewGallery))),
      isTrue,
    );
    expect(find.text('12 / 28'), findsOneWidget);
  });
  testWidgets(
    'S3 other chapter restores saved progress without forcing its first page',
    (t) async {
      final current = mangaReaderDetail(),
          next = mangaReaderDetail(id: 'chapter-next', title: '第 13 话');
      final local = MangaReaderLocal()
        ..library = MangaReadingLibrary(
          entries: [
            MangaReadingProgress(
              artwork: next.artwork,
              pageIndex: 5,
              pageCount: 28,
              updatedAt: DateTime.utc(2026),
            ),
          ],
        );
      final f = await mountMangaContinuation(
        t,
        details: [current, next],
        local: local,
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      await mangaTap(t, 'manga-chapter-chapter-next');
      await showMangaControls(t);
      expect(find.text('6 / 28'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/chapter-next/read',
      );
    },
  );
  testWidgets(
    'S3 unavailable chapter remains disabled with original reading intact',
    (t) async {
      final current = mangaReaderDetail();
      final repo = MangaContinuationRepository([
        const MangaChapter(id: 'hidden', title: 'Private title'),
        continuationChapter(current),
      ]);
      await mountMangaContinuation(t, chapters: repo);
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      expect(
        t.widget<TextButton>(mangaKey('manga-chapter-hidden')).onPressed,
        isNull,
      );
      expect(find.text('Private title'), findsNothing);
      await mangaTap(t, 'manga-sheet-close');
      expect(find.text('12 / 28'), findsOneWidget);
    },
  );
  testWidgets('S3 chapter sorting and locate use loaded identities', (t) async {
    final details = [
      for (var i = 0; i < 12; i++)
        mangaReaderDetail(
          id: i == 5 ? 'manga-synthetic' : 'chapter-$i',
          title: '第 $i 话',
        ),
    ];
    final repo = MangaContinuationRepository(
      details.reversed.map(continuationChapter).toList(),
      pageSize: 12,
    );
    await mountMangaContinuation(
      t,
      details: [
        details[5],
        ...details.where((d) => d.artwork.id != 'manga-synthetic'),
      ],
      chapters: repo,
    );
    await showMangaControls(t);
    await mangaTap(t, 'manga-chapters');
    await mangaTap(t, 'manga-chapter-sort');
    expect(find.text('正序 · 最早在前'), findsOneWidget);
    await mangaTap(t, 'manga-chapter-locate');
    expect(
      t.getRect(mangaKey('manga-chapter-manga-synthetic')).top,
      greaterThanOrEqualTo(t.getRect(mangaKey('manga-chapter-list')).top - 1),
    );
    expect(repo.reads, 1);
  });
  testWidgets(
    'S3 chapter initial failure retries without losing title or close',
    (t) async {
      final repo = MangaContinuationRepository([
        continuationChapter(mangaReaderDetail()),
      ])..failRead = true;
      await mountMangaContinuation(t, chapters: repo);
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      expect(find.text('章节目录'), findsOneWidget);
      expect(mangaKey('manga-sheet-close'), findsOneWidget);
      repo.failRead = false;
      await mangaTap(t, 'manga-chapter-load');
      expect(mangaKey('manga-chapter-manga-synthetic'), findsOneWidget);
      expect(repo.reads, 2);
    },
  );
  testWidgets(
    'S3 chapter append failure retains loaded rows and retries same cursor once',
    (t) async {
      final current = mangaReaderDetail();
      final repo = MangaContinuationRepository([
        continuationChapter(current),
        for (var i = 0; i < 9; i++)
          continuationChapter(mangaReaderDetail(id: 'chapter-$i')),
      ])..failAppend = true;
      await mountMangaContinuation(t, chapters: repo);
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      await t.drag(mangaKey('manga-chapter-list'), const Offset(0, -140));
      await mangaPump(t);
      expect(repo.reads, 2);
      expect(mangaKey('manga-chapter-manga-synthetic'), findsOneWidget);
      repo.failAppend = false;
      await mangaTap(t, 'manga-chapter-load');
      expect(repo.reads, 3);
      expect(repo.cursors[1], repo.cursors[2]);
    },
  );
  for (final kind in ['account', 'user', 'local', 'remote', 'chapters']) {
    testWidgets(
      'S3 $kind replacement dismisses chapter sheet and ignores late load',
      (t) async {
        final repo = MangaContinuationRepository([
          continuationChapter(mangaReaderDetail()),
        ])..readGate = Completer<MangaSeriesPage>();
        final f = await mountMangaContinuation(t, chapters: repo);
        await showMangaControls(t);
        await mangaTap(t, 'manga-chapters');
        f.change(kind);
        await mangaPump(t);
        expect(mangaKey('manga-chapter-sheet'), findsNothing);
        repo.readGate!.complete(repo.result());
        await mangaPump(t);
        expect(mangaKey('manga-chapter-sheet'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'S3 completion next chapter starts first page after saving current completion',
    (t) async {
      final current = mangaReaderDetail(),
          next = mangaReaderDetail(id: 'chapter-next', title: '第 13 话');
      final local = MangaReaderLocal()
        ..library = MangaReadingLibrary(
          entries: [
            MangaReadingProgress(
              artwork: next.artwork,
              pageIndex: 8,
              pageCount: 28,
              updatedAt: DateTime.utc(2026),
            ),
          ],
        );
      final f = await mountMangaContinuation(
        t,
        details: [current, next],
        local: local,
        initialPage: 27,
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-finish');
      await mangaTap(t, 'manga-continue-next');
      await showMangaControls(t);
      expect(find.text('1 / 28'), findsOneWidget);
      expect(local.library.forArtwork(current.artwork.id)!.completed, isTrue);
      expect(
        f.router.routeInformationProvider.value.uri.queryParameters['page'],
        '0',
      );
    },
  );
  testWidgets('S3 completion latest never offers fabricated next chapter', (
    t,
  ) async {
    final current = mangaReaderDetail();
    final f = await mountMangaContinuation(
      t,
      details: [current],
      initialPage: 27,
    );
    await showMangaControls(t);
    await mangaTap(t, 'manga-finish');
    expect(mangaKey('manga-continue-next'), findsNothing);
    expect(find.textContaining('已读到最新'), findsOneWidget);
    await mangaTap(t, 'manga-restart');
    expect(find.text('1 / 28'), findsOneWidget);
    expect(f.local.library.forArtwork(current.artwork.id)!.completed, isFalse);
  });
  testWidgets(
    'S3 completion directory replaces modal and current chapter returns last page',
    (t) async {
      await mountMangaContinuation(t, initialPage: 27);
      await showMangaControls(t);
      await mangaTap(t, 'manga-finish');
      await mangaTap(t, 'manga-finish-directory');
      expect(find.byType(AppFrostedModalSurface), findsOneWidget);
      expect(mangaKey('manga-completion-sheet'), findsNothing);
      await mangaTap(t, 'manga-chapter-manga-synthetic');
      expect(find.text('28 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 completion lookup failure does not claim latest and permits retry',
    (t) async {
      final repo = MangaContinuationRepository([
        continuationChapter(mangaReaderDetail()),
      ])..failRead = true;
      await mountMangaContinuation(t, chapters: repo, initialPage: 27);
      await showMangaControls(t);
      await mangaTap(t, 'manga-finish');
      expect(find.textContaining('已读到最新'), findsNothing);
      expect(mangaKey('manga-continue-next'), findsNothing);
      repo.failRead = false;
      await mangaTap(t, 'manga-completion-load');
      expect(find.textContaining('已读到最新'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 chapter preflight failure stays in source and retry fetches again',
    (t) async {
      final current = mangaReaderDetail(),
          next = mangaReaderDetail(id: 'chapter-next');
      final f = await mountMangaContinuation(t, details: [current, next]);
      final remote = ContinuationArtworkRepository([current, next])
        ..failTarget = true;
      f.remote = remote;
      f.container.invalidate(artworkRepositoryProvider);
      await mangaPump(t);
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      await mangaTap(t, 'manga-chapter-chapter-next');
      expect(mangaKey('manga-chapter-open-failed'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
      remote.failTarget = false;
      await mangaTap(t, 'manga-chapter-chapter-next');
      expect(remote.targetReads, 2);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/chapter-next/read',
      );
    },
  );
  testWidgets('S3 late preflight after account replacement cannot navigate', (
    t,
  ) async {
    final current = mangaReaderDetail(),
        next = mangaReaderDetail(id: 'chapter-next');
    final f = await mountMangaContinuation(t, details: [current, next]);
    final remote = ContinuationArtworkRepository([current, next])
      ..gate = Completer();
    f.remote = remote;
    f.container.invalidate(artworkRepositoryProvider);
    await mangaPump(t);
    await showMangaControls(t);
    await mangaTap(t, 'manga-chapters');
    await mangaTap(t, 'manga-chapter-chapter-next');
    f.change('account');
    await mangaPump(t);
    remote.gate!.complete(next);
    await mangaPump(t);
    expect(
      f.router.routeInformationProvider.value.uri.path,
      '/artworks/manga-synthetic/read',
    );
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'S3 failed progress save blocks next navigation and permits explicit retry',
    (t) async {
      final f = await mountMangaContinuation(t, initialPage: 27);
      await showMangaControls(t);
      f.local.failWrite = true;
      await mangaTap(t, 'manga-finish');
      await mangaTap(t, 'manga-continue-next');
      expect(mangaKey('manga-chapter-open-failed'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
      f.local.failWrite = false;
      await mangaTap(t, 'manga-continue-next');
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/chapter-next/read',
      );
    },
  );
  testWidgets('S3 standalone disables directory with explicit explanation', (
    t,
  ) async {
    await mountMangaContinuation(
      t,
      details: [mangaReaderDetail(hasSeries: false)],
    );
    await showMangaControls(t);
    expect(t.widget<TextButton>(mangaKey('manga-chapters')).onPressed, isNull);
    expect(find.text('独立作品，没有章节目录'), findsOneWidget);
  });
  testWidgets(
    'S3 large text directory and completion remain scrollable without overflow',
    (t) async {
      await mountMangaContinuation(
        t,
        size: const Size(320, 568),
        scale: 2,
        initialPage: 27,
      );
      await showMangaControls(t);
      await mangaTap(t, 'manga-chapters');
      expect(t.takeException(), isNull);
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-finish');
      expect(t.takeException(), isNull);
      await mangaTap(t, 'manga-sheet-close');
    },
  );
}

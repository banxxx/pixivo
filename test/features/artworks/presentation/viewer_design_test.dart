import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pixivo/features/manga/presentation/manga_reader_page.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';

import '../../../support/viewer_fakes.dart';

void main() {
  testWidgets(
    'double tap zoom survives control and thumbnail visibility changes',
    (t) async {
      final f = ViewerFixture();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      await f.mount(t);
      double scale() {
        final raw = find
            .descendant(
              of: find.byType(PhotoView).first,
              matching: find.byType(RawImage),
            )
            .first;
        final transform = find
            .ancestor(of: raw, matching: find.byType(Transform))
            .first;
        return t.widget<Transform>(transform).transform.getMaxScaleOnAxis();
      }

      final initial = scale();
      await t.tapAt(const Offset(195, 400));
      await t.pump(const Duration(milliseconds: 80));
      await t.tapAt(const Offset(195, 400));
      await t.pumpAndSettle();
      final zoomed = scale();
      expect(zoomed, greaterThan(initial));
      await viewerMenu(t, 'thumbnails');
      expect(scale(), closeTo(zoomed, .001));
      await t.tapAt(const Offset(195, 400));
      await t.pump(const Duration(milliseconds: 350));
      expect(find.byKey(const ValueKey('viewer-more')), findsNothing);
      expect(scale(), closeTo(zoomed, .001));
    },
  );

  Finder k(String key) => find.byKey(ValueKey(key));
  Future<ViewerFixture> mount(
    WidgetTester t, {
    ViewerFixture? fixture,
    int page = 1,
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final f = fixture ?? ViewerFixture();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await f.close(t);
    });
    await f.mount(t, page: page);
    return f;
  }

  testWidgets('H1 has logical thumbnails and four connected actions', (
    t,
  ) async {
    await mount(t);
    expect(find.text('2 / 5'), findsOneWidget);
    expect(k('viewer-thumb-1'), findsOneWidget);
    expect(k('share-artwork-synthetic-viewer'), findsOneWidget);
    expect(k('bookmark-synthetic-viewer'), findsOneWidget);
    expect(k('viewer-original'), findsOneWidget);
    expect(k('save-original-synthetic-viewer'), findsOneWidget);
    expect(
      t.getRect(find.byType(PhotoViewGallery)),
      const Rect.fromLTWH(0, 100, 390, 624),
    );
    expect(t.getSize(k('viewer-thumb-1')), const Size(48, 48));
  });

  testWidgets('H1 thumbnails match the canvas spacing and centered positions', (
    t,
  ) async {
    await mount(t);
    expect(
      t.getRect(k('viewer-thumbnails')),
      const Rect.fromLTWH(24, 714, 342, 48),
    );
    expect(
      [
        for (var index = 0; index < 5; index++)
          t.getRect(k('viewer-thumb-image-$index')),
      ],
      [
        for (final x in [89.0, 133.0, 177.0, 221.0, 265.0])
          Rect.fromLTWH(x, 724, 36, 36),
      ],
    );
    expect(t.getSize(k('viewer-thumb-2')), const Size(48, 48));
  });

  testWidgets('H2 expands the image viewport without changing logical page', (
    t,
  ) async {
    await mount(t);
    final controller = t
        .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
        .pageController;
    await viewerMenu(t, 'fullscreen');
    expect(
      t.getRect(find.byType(PhotoViewGallery)),
      const Rect.fromLTWH(0, 0, 390, 844),
    );
    expect(find.text('2 / 5'), findsOneWidget);
    expect(k('viewer-bottom-scrim'), findsOneWidget);
    expect(
      identical(
        controller,
        t
            .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
            .pageController,
      ),
      isTrue,
    );
    await viewerMenu(t, 'fullscreen');
    expect(t.getRect(find.byType(PhotoViewGallery)).top, 100);
  });

  testWidgets(
    'H3 removes thumbnails while preserving page and original selection',
    (t) async {
      await mount(t);
      await t.tap(k('viewer-original'));
      await settleViewer(t);
      await viewerMenu(t, 'fullscreen');
      final state = t.state(find.byType(PhotoView).first);
      await viewerMenu(t, 'thumbnails');
      expect(k('viewer-thumbnails'), findsNothing);
      expect(find.byTooltip('已选择原图'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(identical(state, t.state(find.byType(PhotoView).first)), isTrue);
      await viewerMenu(t, 'thumbnails');
      expect(k('viewer-thumbnails'), findsOneWidget);
    },
  );

  testWidgets('control visibility retains photo state and image bounds', (
    t,
  ) async {
    await mount(t);
    final photo = t.state(find.byType(PhotoView).first);
    final bounds = t.getRect(find.byType(PhotoViewGallery));
    await t.tapAt(const Offset(195, 420));
    await t.pump(const Duration(milliseconds: 350));
    expect(k('viewer-more'), findsNothing);
    expect(k('viewer-actions'), findsNothing);
    expect(t.getRect(find.byType(PhotoViewGallery)), bounds);
    expect(identical(photo, t.state(find.byType(PhotoView).first)), isTrue);
    await t.tapAt(const Offset(195, 420));
    await t.pump(const Duration(milliseconds: 350));
    expect(k('viewer-more'), findsOneWidget);
  });

  testWidgets('thumbnail selection keeps missing logical slots addressable', (
    t,
  ) async {
    await mount(
      t,
      fixture: ViewerFixture(detail: viewerDetail(missing: {2})),
    );
    await t.tap(k('viewer-thumb-2'));
    await settleViewer(t);
    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('第 3 页暂无图片资源'), findsOneWidget);
    expect(find.text('无原图'), findsOneWidget);
    await t.tap(k('viewer-thumb-3'));
    await settleViewer(t);
    expect(find.text('4 / 5'), findsOneWidget);
    expect(find.text('第 3 页暂无图片资源'), findsNothing);
  });

  testWidgets('large galleries build bounded nearby preview thumbnails', (
    t,
  ) async {
    final f = await mount(
      t,
      page: 500,
      fixture: ViewerFixture(
        network: true,
        detail: viewerDetail(count: 1000, network: true),
      ),
    );
    expect(k('viewer-thumb-500').hitTestable(), findsOneWidget);
    expect(f.images.requests.map((e) => e.$1).toSet().length, lessThan(20));
    expect(
      f.images.requests.any((e) => e.$1.path.contains('original')),
      isFalse,
    );
    expect(f.images.prefetches.length, 1);
    expect(f.images.prefetches.single.path, contains('501-preview'));
    expect(f.images.requests.where((e) => e.$2 == 36), isNotEmpty);
    await t.tap(k('viewer-thumb-501'));
    await settleViewer(t);
    expect(find.text('502 / 1000'), findsOneWidget);
    expect(f.images.prefetches.last.path, contains('502-preview'));
  });

  testWidgets(
    'narrow long gallery keeps adjacent thumbnail targets selectable',
    (t) async {
      await mount(
        t,
        page: 500,
        size: const Size(320, 568),
        fixture: ViewerFixture(
          network: true,
          detail: viewerDetail(count: 1000, network: true),
        ),
      );

      final previous = t.getRect(k('viewer-thumb-499'));
      final current = t.getRect(k('viewer-thumb-500'));
      final next = t.getRect(k('viewer-thumb-501'));
      expect(t.getRect(k('viewer-thumbnails')).width, 272);
      expect(previous.width, 48);
      expect(current.width, 48);
      expect(next.width, 48);
      expect(current.center.dx - previous.center.dx, 44);
      expect(next.center.dx - current.center.dx, 44);
      expect(k('viewer-thumb-499').hitTestable(), findsOneWidget);
      expect(k('viewer-thumb-500').hitTestable(), findsOneWidget);
      expect(k('viewer-thumb-501').hitTestable(), findsOneWidget);

      await t.tap(k('viewer-thumb-499'));
      await settleViewer(t);
      expect(find.text('500 / 1000'), findsOneWidget);

      await t.tap(k('viewer-thumb-501'));
      await settleViewer(t);
      expect(find.text('502 / 1000'), findsOneWidget);
    },
  );

  testWidgets('original-only pages and thumbnails never load implicitly', (
    t,
  ) async {
    final f = await mount(
      t,
      fixture: ViewerFixture(
        network: true,
        detail: viewerDetail(originalOnly: true, network: true),
      ),
    );
    expect(f.images.requests, isEmpty);
    expect(f.images.prefetches, isEmpty);
    await t.tap(k('viewer-original'));
    await settleViewer(t);
    expect(f.images.requests.map((e) => e.$1.path).toSet(), {
      '/synthetic/1-original.png',
    });
    expect(f.images.requests.every((e) => e.$2 == null), isTrue);
    await t.tap(k('viewer-thumb-2'));
    await settleViewer(t);
    expect(find.text('预览图暂不可用'), findsOneWidget);
    expect(
      f.images.requests.every((e) => e.$1.path.contains('1-original')),
      isTrue,
    );
  });

  testWidgets(
    'content gate mounts neither gallery nor thumbnails nor prefetch',
    (t) async {
      final f = await mount(
        t,
        fixture: ViewerFixture(
          network: true,
          detail: viewerDetail(gated: true, network: true),
        ),
      );
      expect(find.byType(PhotoViewGallery), findsNothing);
      expect(k('viewer-thumbnails'), findsNothing);
      expect(f.images.requests, isEmpty);
      expect(f.images.prefetches, isEmpty);
    },
  );

  testWidgets(
    'preload network gate applies independently of visible thumbnails',
    (t) async {
      final f = ViewerFixture(network: true, access: NetworkAccess.offline);
      await mount(t, fixture: f);
      expect(f.images.prefetches, isEmpty);
      expect(f.images.requests, isNotEmpty);
    },
  );

  testWidgets(
    'download action saves the selected logical page and long press opens options',
    (t) async {
      final f = await mount(t);
      await t.tap(k('viewer-thumb-3'));
      await settleViewer(t);
      await t.tap(k('save-original-synthetic-viewer'));
      await settleViewer(t);
      expect(f.manager.state.jobs.single.pages.single.index, 3);
      expect(f.manager.state.jobs.single.format, DownloadFormat.original);
      expect(
        t
            .getRect(
              find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .bottom,
        closeTo(t.getRect(k('viewer-controls')).top - 16, 1),
      );
      await t.longPress(k('save-original-synthetic-viewer'));
      await settleViewer(t);
      expect(k('download-options-sheet'), findsOneWidget);
      expect(find.text('下载作品'), findsOneWidget);
    },
  );

  testWidgets('sharing remains anchored and suppresses duplicate submissions', (
    t,
  ) async {
    final f = await mount(t);
    f.media.pending = Completer<DownloadShareOutcome>();
    await t.tap(k('share-artwork-synthetic-viewer'));
    await settleViewer(t);
    await t.tap(k('artwork-share-system'));
    await t.pump();
    await t.tap(k('artwork-share-system'));
    await t.pump();
    expect(f.media.shares.length, 1);
    expect(f.media.shares.single.$1, 'synthetic-viewer');
    expect(f.media.shares.single.$2!.width, greaterThanOrEqualTo(48));
    expect(f.media.shares.single.$2!.height, greaterThanOrEqualTo(48));
    f.media.pending!.complete(DownloadShareOutcome.dismissed);
    await settleViewer(t);
  });

  testWidgets('viewer share opens the same artwork QR preview', (t) async {
    await mount(
      t,
      fixture: ViewerFixture(detail: viewerDetail(id: '123456')),
    );
    await t.tap(k('share-artwork-123456'));
    await settleViewer(t);
    expect(k('artwork-share-poster'), findsOneWidget);
    expect(k('artwork-share-qr'), findsOneWidget);
    await t.tap(k('artwork-share-qr'));
    await settleViewer(t);
    expect(k('artwork-share-image-qr'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('https://www.pixiv.net/artworks/123456'), findsOneWidget);
  });

  testWidgets(
    'late share failure after account change does not affect new viewer',
    (t) async {
      final f = await mount(t);
      f.media.pending = Completer<DownloadShareOutcome>();
      await t.tap(k('share-artwork-synthetic-viewer'));
      await settleViewer(t);
      await t.tap(k('artwork-share-system'));
      await t.pump();
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      f.media.pending!.complete(DownloadShareOutcome.unavailable);
      await settleViewer(t);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('2 / 5'), findsOneWidget);
    },
  );

  testWidgets(
    'bookmark action shares confirmed state and keeps viewer position',
    (t) async {
      final f = await mount(t);
      await t.tap(k('bookmark-synthetic-viewer'));
      await settleViewer(t);
      expect(
        f.container.read(bookmarkProvider('synthetic-viewer')).isBookmarked,
        isTrue,
      );
      expect(find.text('已收藏'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(
        t
            .getRect(
              find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .bottom,
        closeTo(t.getRect(k('viewer-controls')).top - 16, 1),
      );
      await t.longPress(k('bookmark-synthetic-viewer'));
      await t.pumpAndSettle();
      expect(find.text('自定义收藏'), findsOneWidget);
    },
  );

  testWidgets(
    'snapshot refresh retains display choices and current logical page',
    (t) async {
      final f = await mount(
        t,
        fixture: ViewerFixture(detail: viewerDetail(snapshot: true)),
      );
      await t.tap(k('viewer-thumb-3'));
      await settleViewer(t);
      await viewerMenu(t, 'fullscreen');
      await viewerMenu(t, 'thumbnails');
      f.repository.detail = viewerDetail();
      await viewerMenu(t, 'refresh');
      expect(find.text('4 / 5'), findsOneWidget);
      expect(k('viewer-thumbnails'), findsNothing);
      expect(t.getRect(find.byType(PhotoViewGallery)).top, 0);
      expect(f.repository.calls, 2);
    },
  );

  testWidgets(
    'refreshed page range clamps current page without invalid controller state',
    (t) async {
      final f = await mount(t);
      await t.tap(k('viewer-thumb-4'));
      await settleViewer(t);
      f.repository.detail = viewerDetail(count: 2);
      f.container.invalidate(artworkProvider('synthetic-viewer'));
      await settleViewer(t);
      expect(find.text('2 / 2'), findsOneWidget);
      f.repository.detail = viewerDetail(count: 1);
      f.container.invalidate(artworkProvider('synthetic-viewer'));
      await settleViewer(t);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.text('页码无效'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'account change discards original, fullscreen and thumbnail choices',
    (t) async {
      final f = await mount(t);
      await t.tap(k('viewer-original'));
      await settleViewer(t);
      await viewerMenu(t, 'fullscreen');
      await viewerMenu(t, 'thumbnails');
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      expect(find.byTooltip('已选择原图'), findsNothing);
      expect(k('viewer-thumbnails'), findsOneWidget);
      expect(t.getRect(find.byType(PhotoViewGallery)).top, 100);
    },
  );

  testWidgets(
    'late retry on replaced image service cannot restart current gallery',
    (t) async {
      final f = ViewerFixture(network: true);
      f.images.broken = true;
      await mount(t, fixture: f);
      f.images.evictGate = Completer<void>();
      await t.tap(find.widgetWithText(TextButton, '重试图片'));
      await t.pump();
      f.activeImages = ViewerImages();
      f.container.invalidate(imageCacheServiceProvider);
      await settleViewer(t);
      final controller = t
          .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
          .pageController;
      f.images.evictGate!.complete();
      await settleViewer(t);
      expect(f.images.evictions.length, 1);
      expect(
        identical(
          controller,
          t
              .widget<PhotoViewGallery>(find.byType(PhotoViewGallery))
              .pageController,
        ),
        isTrue,
      );
      expect(find.text('图片加载失败'), findsNothing);
    },
  );

  testWidgets(
    'single page has no redundant thumbnails and disables their menu',
    (t) async {
      await mount(
        t,
        page: 0,
        fixture: ViewerFixture(detail: viewerDetail(count: 1)),
      );
      expect(k('viewer-thumbnails'), findsNothing);
      await t.tap(k('viewer-more'));
      await t.pumpAndSettle();
      expect(
        t.widget<CheckedPopupMenuItem>(k('viewer-menu-thumbnails')).enabled,
        isFalse,
      );
    },
  );

  for (final spec in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
  ]) {
    testWidgets('viewer and menu fit ${spec.$1} at text scale ${spec.$2}', (
      t,
    ) async {
      await mount(t, size: spec.$1, scale: spec.$2);
      expect(t.takeException(), isNull);
      await viewerMenu(t, 'fullscreen');
      await viewerMenu(t, 'thumbnails');
      expect(t.takeException(), isNull);
      expect(k('viewer-original').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('reader entry uses the current logical page', (t) async {
    await mount(t);
    await t.tap(k('viewer-thumb-3'));
    await settleViewer(t);
    await viewerMenu(t, 'reader');
    expect(
      t.widget<MangaReaderPage>(find.byType(MangaReaderPage)).initialPage,
      3,
    );
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'support/image_loading.dart';

void main() {
  testWidgets('a changed page link repositions an already open viewer', (
    tester,
  ) async {
    final container = await _mount(tester, _detail(pageCount: 3, sparse: true));
    container.read(appRouterProvider).go('/artworks/synthetic/view?page=0');
    await _settleImages(tester);
    expect(find.text('1 / 3'), findsOneWidget);
    container.read(appRouterProvider).go('/artworks/synthetic/view?page=2');
    await _settleImages(tester);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(_assetName(_visibleImage(tester)), 'assets/demo/window.webp');
  });

  testWidgets(
    'viewer opens by ID with a preview and loads an original explicitly',
    (tester) async {
      final container = await _mount(tester, _detail());
      container.read(appRouterProvider).push('/artworks/synthetic');
      await _settleImages(tester);
      container.read(appRouterProvider).push('/artworks/synthetic/view');
      await _settleImages(tester);

      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.byType(PhotoViewGallery), findsOneWidget);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/night.webp');
      expect(_visibleImage(tester), isA<ResizeImage>());
      await tester.tap(find.byTooltip('查看原图'));
      await _settleImages(tester);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/silver.webp');
      expect(_visibleImage(tester), isA<AssetImage>());
      expect(find.text('原图'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await _settleImages(tester);
      expect(find.byType(PhotoViewGallery), findsNothing);
      expect(find.byTooltip('看图设置'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sparse pages retain their real index and show missing resources',
    (tester) async {
      final container = await _mount(
        tester,
        _detail(pageCount: 3, sparse: true),
      );
      container.read(appRouterProvider).push('/artworks/synthetic/view?page=2');
      await _settleImages(tester);
      expect(find.text('3 / 3'), findsOneWidget);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/window.webp');

      await tester.drag(find.byType(PhotoViewGallery), const Offset(350, 0));
      await _settleImages(tester);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('第 2 页暂无图片资源'), findsOneWidget);
      expect(find.text('查看原图'), findsNothing);
      await tester.drag(find.byType(PhotoViewGallery), const Offset(350, 0));
      await _settleImages(tester);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/night.webp');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'known resource indexes determine page range when total count is absent',
    (tester) async {
      final container = await _mount(
        tester,
        _detail(sparse: true, pageCount: null),
      );
      container.read(appRouterProvider).push('/artworks/synthetic/view?page=2');
      await _settleImages(tester);
      expect(find.text('3 / 3'), findsOneWidget);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/window.webp');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invalid page links provide a return path without opening the gallery',
    (tester) async {
      final container = await _mount(tester, _detail());
      for (final value in ['-1', 'not-a-page', '2']) {
        container
            .read(appRouterProvider)
            .go('/artworks/synthetic/view?page=$value');
        await _settleImages(tester);
        expect(find.text('页码无效'), findsOneWidget);
        expect(find.byType(PhotoViewGallery), findsNothing);
        await tester.tap(find.byTooltip('返回'));
        await _settleImages(tester);
        expect(find.byTooltip('看图设置'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('original-only resources wait for explicit loading', (
    tester,
  ) async {
    final images = ImageVariants(
      original: Uri.parse('asset:///assets/demo/night.webp'),
    );
    final container = await _mount(tester, _detail(images: images));
    container.read(appRouterProvider).push('/artworks/synthetic/view');
    await _settleImages(tester);
    expect(find.text('预览图暂不可用'), findsOneWidget);
    final gallery = tester.widget<PhotoViewGallery>(
      find.byType(PhotoViewGallery),
    );
    final page = gallery.builder!(
      tester.element(find.byType(PhotoViewGallery)),
      0,
    );
    expect(page.imageProvider, isNull);
    await tester.tap(find.byTooltip('查看原图'));
    await _settleImages(tester);
    expect(_assetName(_visibleImage(tester)), 'assets/demo/night.webp');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'image failures offer local retry and can recover with an available original',
    (tester) async {
      final images = ImageVariants(
        large: Uri.parse('asset:///assets/demo/synthetic-missing-image.webp'),
        original: Uri.parse('asset:///assets/demo/night.webp'),
      );
      final container = await _mount(tester, _detail(images: images));
      container.read(appRouterProvider).push('/artworks/synthetic/view');
      await _settleImages(tester);
      expect(find.text('图片加载失败'), findsOneWidget);
      await tester.tap(find.text('重试图片'));
      await _settleImages(tester);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.text('图片加载失败'), findsOneWidget);
      await tester.tap(find.byTooltip('查看原图'));
      await _settleImages(tester);
      expect(find.text('图片加载失败'), findsNothing);
      expect(_assetName(_visibleImage(tester)), 'assets/demo/night.webp');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tapping the image hides and restores the viewer controls', (
    tester,
  ) async {
    final container = await _mount(tester, _detail());
    container.read(appRouterProvider).push('/artworks/synthetic/view');
    await _settleImages(tester);
    await tester.tapAt(const Offset(195, 420));
    await tester.pump(const Duration(milliseconds: 350));
    await _settleImages(tester);
    expect(find.byTooltip('返回'), findsNothing);
    await tester.tapAt(const Offset(195, 420));
    await tester.pump(const Duration(milliseconds: 350));
    await _settleImages(tester);
    expect(find.byTooltip('返回'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account generation changes discard original-view selection', (
    tester,
  ) async {
    final repository = DemoArtworkRepository(details: [_detail()]);
    final container = await _mount(tester, null, repository: repository);
    container.read(appRouterProvider).push('/artworks/synthetic/view');
    await _settleImages(tester);
    await tester.tap(find.byTooltip('查看原图'));
    await _settleImages(tester);
    expect(find.text('原图'), findsOneWidget);
    container.updateOverrides([
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artistRepositoryProvider.overrideWithValue(DemoArtistRepository()),
      artworkRepositoryProvider.overrideWithValue(repository),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'synthetic', accountEpoch: 2),
      ),
    ]);
    await _settleImages(tester);
    expect(find.byTooltip('查看原图'), findsOneWidget);
    expect(_assetName(_visibleImage(tester)), 'assets/demo/night.webp');
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  ArtworkDetail? detail, {
  DemoArtworkRepository? repository,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artistRepositoryProvider.overrideWithValue(DemoArtistRepository()),
      artworkRepositoryProvider.overrideWithValue(
        repository ?? DemoArtworkRepository(details: [detail!]),
      ),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'synthetic', accountEpoch: 1),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settleImages(tester);
  return container;
}

Future<void> _settleImages(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester, allowErrors: true);
  final photos = tester.widgetList<PhotoView>(find.byType(PhotoView));
  for (final photo in photos) {
    final provider = photo.imageProvider;
    if (provider != null) {
      await waitForImageProvider(
        tester,
        provider,
        tester.element(find.byType(PhotoViewGallery)),
        allowErrors: true,
      );
    }
  }
  await tester.pumpAndSettle();
}

ImageProvider _visibleImage(WidgetTester tester) => tester
    .widgetList<PhotoView>(find.byType(PhotoView))
    .firstWhere((photo) => photo.imageProvider != null)
    .imageProvider!;

String _assetName(ImageProvider provider) {
  if (provider is ResizeImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return (provider as AssetImage).assetName;
}

ArtworkDetail _detail({
  ImageVariants? images,
  int? pageCount = 1,
  bool sparse = false,
}) {
  final variants =
      images ??
      ImageVariants(
        large: Uri.parse('asset:///assets/demo/night.webp'),
        original: Uri.parse('asset:///assets/demo/silver.webp'),
      );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic',
      title: '合成查看器作品',
      artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
      kind: ArtworkKind.illustration,
      images: variants,
      pageCount: pageCount,
      size: ImageSize(width: 768, height: 1376),
    ),
    pages: [
      ArtworkPage(index: 0, images: variants),
      if (sparse)
        ArtworkPage(
          index: 2,
          images: ImageVariants(
            large: Uri.parse('asset:///assets/demo/window.webp'),
          ),
        ),
    ],
  );
}

import 'package:pixivo/shared/widgets/app_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/domain/viewing_preferences_repository.dart';

import 'image_loading.dart';
import 'bookmark_actions.dart';

/// Runs the same synthetic app flow under WidgetTester and device bindings.
void registerBrowseFlowTests() {
  testWidgets(
    'original content hides translated tags and keeps original search target',
    (tester) async {
      _configureViewport(tester);
      final container = await _mount(tester, _MemoryViewingPreferences());
      addTearDown(container.dispose);
      await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
      await _settle(tester);
      await tester.tap(
        find.byKey(const ValueKey('discover-entry-/trending-tags')),
      );
      await _settle(tester);
      expect(find.text('Synthetic translation'), findsOneWidget);
      await container
          .read(appPreferencesProvider.notifier)
          .update(
            container
                .read(appPreferencesProvider)
                .value
                .copyWith(contentLanguage: ContentLanguage.original),
          );
      await _settle(tester);
      expect(find.text('Synthetic translation'), findsNothing);
      expect(find.byKey(const ValueKey('trending-tag-合成主题')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('trending-tag-合成主题')));
      await _settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('tag-name'))).data,
        '#合成主题',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('browse, view multiple pages, save, and return across tabs', (
    tester,
  ) async {
    _configureViewport(tester);
    final container = await _mount(tester, _MemoryViewingPreferences());
    addTearDown(container.dispose);

    expect(find.text('合成双页作品'), findsOneWidget);
    await tester.ensureVisible(find.text('加载更多'));
    await tester.tap(find.text('加载更多'));
    await _settle(tester);
    expect(find.text('合成单页作品'), findsOneWidget);
    await tester.tap(find.text('合成双页作品'));
    await _settle(tester);
    expect(find.byTooltip('看图设置'), findsOneWidget);

    final detailScroll = _scrollable('artwork-synthetic-multi');
    await tester.scrollUntilVisible(
      find.text('推荐作品'),
      300,
      scrollable: detailScroll,
      maxScrolls: 6,
    );
    await _settle(tester);
    expect(find.text('推荐作品'), findsOneWidget);
    await tester.drag(detailScroll, const Offset(0, 900));
    await _settle(tester);
    await tester.tap(find.byType(ArtworkImage).first);
    await _settle(tester);
    expect(find.byType(PhotoViewGallery), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.drag(find.byType(PhotoViewGallery), const Offset(-350, 0));
    await _settle(tester);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('图片加载失败'), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    expect(find.byType(PhotoViewGallery), findsNothing);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    final saveButton = find
        .byKey(const ValueKey('bookmark-synthetic-multi'))
        .hitTestable();
    for (
      var attempt = 0;
      attempt < 6 && saveButton.evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(detailScroll, const Offset(0, -180));
      await _settle(tester);
    }
    expect(saveButton, findsOneWidget);
    await tester.tap(saveButton);
    await confirmBookmarkVisibility(tester);
    await _settle(tester);
    expect(
      container.read(bookmarkProvider('synthetic-multi')).isBookmarked,
      isTrue,
    );
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    expect(find.byTooltip('取消收藏 合成双页作品'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
    await _settle(tester);
    expect(find.text('热门标签'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
    await _settle(tester);
    await tester.tap(find.text('我的收藏'));
    await _settle(tester);
    expect(find.text('合成双页作品'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('main-navigation-0')));
    await _settle(tester);
    expect(find.text('合成单页作品'), findsOneWidget);
    expect(find.byTooltip('取消收藏 合成双页作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved viewing preferences restore after the app is recreated', (
    tester,
  ) async {
    _configureViewport(tester);
    final preferences = _MemoryViewingPreferences();
    final first = await _mount(tester, preferences);
    var firstDisposed = false;
    addTearDown(() {
      if (!firstDisposed) first.dispose();
    });
    await _openSettings(tester);
    final immersive = find.descendant(
      of: find.byKey(const ValueKey('viewing-immersive-setting')),
      matching: find.byType(AppSwitch),
    );
    expect(tester.widget<AppSwitch>(immersive).value, isTrue);
    await tester.tap(immersive);
    await _settle(tester);
    expect(preferences.value, isFalse);
    expect(first.read(immersiveArtworkProvider), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    first.dispose();
    firstDisposed = true;
    await tester.pump();
    final restored = await _mount(tester, preferences);
    addTearDown(restored.dispose);
    await _openSettings(tester);
    expect(tester.widget<AppSwitch>(immersive).value, isFalse);
    expect(restored.read(immersiveArtworkProvider), isFalse);
    expect(preferences.reads, 2);
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _MemoryViewingPreferences preferences,
) async {
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(pageSize: 1, details: _details()),
      ),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(
          artworks: _details().map((detail) => detail.artwork).toList(),
        ),
      ),
      currentUserIdProvider.overrideWithValue('demo'),
      viewingPreferencesRepositoryProvider.overrideWithValue(preferences),
      discoveryRepositoryProvider.overrideWithValue(
        const _SyntheticDiscoveryRepository(),
      ),
    ],
  );
  await container
      .read(appPreferencesProvider.notifier)
      .update(
        const AppPreferences(
          interaction: InteractionPreferences(
            bookmarkRange: DefaultBookmarkRange.lastUsed,
          ),
        ),
      );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return container;
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
  await _settle(tester);
  await tester.tap(find.byTooltip('设置'));
  await _settle(tester);
  await tester.tap(find.text('外观与语言'));
  await _settle(tester);
  await tester.ensureVisible(
    find.byKey(const ValueKey('viewing-immersive-setting')),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester);
  for (final element in find.byType(PhotoView).evaluate()) {
    final provider = (element.widget as PhotoView).imageProvider;
    if (provider != null) {
      await waitForImageProvider(tester, provider, element);
    }
  }
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

void _configureViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _scrollable(String key) => find
    .descendant(
      of: find.byKey(PageStorageKey(key)),
      matching: find.byType(Scrollable),
    )
    .first;

List<ArtworkDetail> _details() {
  final firstImages = ImageVariants(
    large: Uri.parse('asset:///assets/demo/night.webp'),
  );
  final secondImages = ImageVariants(
    large: Uri.parse('asset:///assets/demo/silver.webp'),
  );
  final size = ImageSize(width: 768, height: 1376);
  const artist = Artist(id: 'synthetic-artist', name: '合成作者');
  return [
    ArtworkDetail(
      artwork: Artwork(
        id: 'synthetic-multi',
        title: '合成双页作品',
        artist: artist,
        images: firstImages,
        kind: ArtworkKind.illustration,
        size: size,
        pageCount: 2,
        tags: [ArtworkTag(name: '合成主题')],
      ),
      pages: [
        ArtworkPage(index: 0, images: firstImages, size: size),
        ArtworkPage(index: 1, images: secondImages, size: size),
      ],
    ),
    ArtworkDetail(
      artwork: Artwork(
        id: 'synthetic-single',
        title: '合成单页作品',
        artist: artist,
        images: secondImages,
        kind: ArtworkKind.illustration,
        size: size,
        pageCount: 1,
      ),
      pages: [ArtworkPage(index: 0, images: secondImages, size: size)],
    ),
  ];
}

final class _MemoryViewingPreferences implements ViewingPreferencesRepository {
  bool? value;
  int reads = 0;

  @override
  Future<bool?> readImmersiveArtwork() async {
    reads++;
    return value;
  }

  @override
  Future<void> writeImmersiveArtwork(bool enabled) async {
    value = enabled;
  }
}

final class _SyntheticDiscoveryRepository implements DiscoveryRepository {
  const _SyntheticDiscoveryRepository();

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return [
      TrendingTag(
        name: '合成主题',
        translatedName: 'Synthetic translation',
        artwork: _details().first.artwork,
      ),
    ];
  }
}

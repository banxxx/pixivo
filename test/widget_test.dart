import 'package:pixivo/shared/widgets/app_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';

import 'support/image_loading.dart';
import 'support/bookmark_actions.dart';

Future<void> mountApp(WidgetTester tester, ProviderContainer container) async {
  // These flows explicitly exercise the editor; production defaults to direct
  // saving after O13. Keep that deliberate fixture choice in memory.
  await container
      .read(appPreferencesProvider.notifier)
      .update(
        container
            .read(appPreferencesProvider)
            .value
            .copyWith(
              interaction: const InteractionPreferences(directBookmark: false),
            ),
      );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
}

void main() {
  testWidgets(
    'retrieval routes opened directly can return to recommendations',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          artworkRepositoryOverride,
          discoveryRepositoryOverride,
          artistRepositoryOverride,
          demoCurrentUserIdOverride,
        ],
      );
      addTearDown(container.dispose);
      await mountApp(tester, container);
      for (final path in ['/rankings', '/latest']) {
        container.read(appRouterProvider).go(path);
        await settleImageWidgets(tester);
        await tester.tap(find.byTooltip('浏览推荐'));
        await settleImageWidgets(tester);
        expect(
          container
              .read(appRouterProvider)
              .routerDelegate
              .currentConfiguration
              .uri
              .path,
          '/home',
        );
        expect(find.byKey(const ValueKey('main-navigation-1')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('navigation supports enlarged labels in a landscape viewport', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryOverride,
        discoveryRepositoryOverride,
        artistRepositoryOverride,
        demoCurrentUserIdOverride,
      ],
    );
    addTearDown(container.dispose);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountApp(tester, container);
    tester.view.physicalSize = const Size(844, 390);
    await settleImageWidgets(tester);
    for (var index = 0; index < 3; index++) {
      final navigation = find.byKey(ValueKey('main-navigation-$index'));
      expect(tester.getSize(navigation).height, greaterThanOrEqualTo(60));
      await tester.tap(navigation);
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('tabs retain feed position and share saved artworks', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryOverride,
        discoveryRepositoryOverride,
        artistRepositoryOverride,
        demoCurrentUserIdOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);

    await tester.tap(find.byTooltip('收藏 夜行电车'));
    await confirmBookmarkVisibility(tester);
    await tester.drag(
      find.byKey(const PageStorageKey('home-scroll-recommended')),
      const Offset(0, -300),
    );
    await settleImageWidgets(tester);
    final before = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const PageStorageKey('home-scroll-recommended')),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;

    await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
    await settleImageWidgets(tester);
    expect(find.text('热门标签'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
    await settleImageWidgets(tester);
    await tester.tap(find.text('我的收藏'));
    await settleImageWidgets(tester);
    expect(find.text('夜行电车'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('main-navigation-0')));
    await settleImageWidgets(tester);

    final after = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const PageStorageKey('home-scroll-recommended')),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    expect(after, closeTo(before, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail uses route id and returns to the feed', (tester) async {
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryOverride,
        discoveryRepositoryOverride,
        artistRepositoryOverride,
        demoCurrentUserIdOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);

    await tester.tap(find.text('夜行电车').first);
    await settleImageWidgets(tester);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(find.byKey(const ValueKey('main-navigation-1')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('bookmark-night')).hitTestable(),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('artwork-night')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settleImageWidgets(tester);
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const ValueKey('bookmark-night'))),
      alignment: 0.5,
    );
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('bookmark-night')));
    await confirmBookmarkVisibility(tester);
    await settleImageWidgets(tester);
    expect(container.read(bookmarkProvider('night')).isBookmarked, isTrue);
    await tester.tap(find.byTooltip('返回'));
    await settleImageWidgets(tester);
    expect(find.byTooltip('取消收藏 夜行电车'), findsOneWidget);

    container.read(appRouterProvider).go('/artworks/missing');
    await settleImageWidgets(tester);
    expect(find.text('作品不可见'), findsOneWidget);
    await tester.tap(find.text('浏览推荐'));
    await settleImageWidgets(tester);
    expect(find.byKey(const ValueKey('main-navigation-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('viewing preference changes the actual picture top inset', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryOverride,
        discoveryRepositoryOverride,
        artistRepositoryOverride,
        demoCurrentUserIdOverride,
      ],
    );
    addTearDown(container.dispose);
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await mountApp(tester, container);

    container.read(appRouterProvider).push('/artworks/night');
    await settleImageWidgets(tester);
    expect(tester.getTopLeft(find.byType(ArtworkImage).first).dy, 0);
    final settingsButton = find.byTooltip('看图设置');
    await tester.ensureVisible(settingsButton);
    await settleImageWidgets(tester);
    await Scrollable.ensureVisible(
      tester.element(settingsButton),
      alignment: 0.5,
    );
    await settleImageWidgets(tester);
    await tester.tap(settingsButton);
    await settleImageWidgets(tester);
    await tester.tap(find.text('外观与语言'));
    await settleImageWidgets(tester);
    final immersive = find.descendant(
      of: find.byKey(const ValueKey('viewing-immersive-setting')),
      matching: find.byType(AppSwitch),
    );
    await tester.scrollUntilVisible(
      immersive,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(immersive);
    await settleImageWidgets(tester);
    expect(container.read(immersiveArtworkProvider), isFalse);
    container.read(appRouterProvider).pop();
    await settleImageWidgets(tester);
    container.read(appRouterProvider).pop();
    await settleImageWidgets(tester);
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const PageStorageKey('artwork-night')),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await settleImageWidgets(tester);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('detail-main-image'))).dy,
      68,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed feed can retry through the repository boundary', (
    tester,
  ) async {
    final repository = RecoveringRepository();
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        discoveryRepositoryOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);
    expect(find.text('暂时无法加载推荐'), findsOneWidget);

    repository.fail = false;
    await tester.tap(find.text('重新加载'));
    await settleImageWidgets(tester);
    expect(find.text('暂时没有推荐作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing image dimensions and names have stable fallbacks', (
    tester,
  ) async {
    final repository = DemoArtworkRepository(
      details: [
        ArtworkDetail(
          artwork: Artwork(
            id: 'unknown',
            title: '',
            artist: const Artist(),
            images: const ImageVariants(),
            kind: ArtworkKind.illustration,
          ),
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        discoveryRepositoryOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);
    expect(find.text('未命名作品'), findsOneWidget);
    expect(find.text('未知作者'), findsOneWidget);
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);

    await tester.tap(find.text('未命名作品'));
    await settleImageWidgets(tester);
    expect(
      tester.getSize(find.byType(ArtworkImage).first),
      const Size(390, 390),
    );
    expect(find.text('未知作者'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail permission failures show the unavailable state', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(
          UnavailableDetailRepository(),
        ),
        discoveryRepositoryOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);
    container.read(appRouterProvider).push('/artworks/night');
    await settleImageWidgets(tester);

    expect(find.text('作品不可见'), findsOneWidget);
    expect(find.text('作品加载失败'), findsNothing);
    expect(find.text('重试'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('related works retry independently from the loaded detail', (
    tester,
  ) async {
    final repository = RecoveringRelatedRepository();
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        artistRepositoryOverride,
        discoveryRepositoryOverride,
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);
    container.read(appRouterProvider).push('/artworks/night');
    await settleImageWidgets(tester);
    expect(repository.detailCalls, 1);
    expect(repository.relatedCalls, 1);
    expect(find.text('作品加载失败'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('重新加载推荐作品'),
      350,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('artwork-night')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    repository.failRelated = false;
    await tester.tap(find.text('重新加载推荐作品'));
    await settleImageWidgets(tester);
    expect(repository.detailCalls, 1);
    expect(repository.relatedCalls, 2);
    expect(find.text('重新加载推荐作品'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class RecoveringRepository extends DemoArtworkRepository {
  bool fail = true;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    if (fail) throw const AppFailure(AppFailureKind.serviceUnavailable);
    return PageResult(items: []);
  }
}

class UnavailableDetailRepository extends DemoArtworkRepository {
  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async => throw const AppFailure(AppFailureKind.permissionDenied);
}

class RecoveringRelatedRepository extends DemoArtworkRepository {
  bool failRelated = true;
  int detailCalls = 0;
  int relatedCalls = 0;

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailCalls++;
    return super.getDetail(artworkId, cancellation: cancellation);
  }

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    if (query is RelatedFeedQuery) {
      relatedCalls++;
      if (failRelated) {
        throw const AppFailure(AppFailureKind.serviceUnavailable);
      }
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

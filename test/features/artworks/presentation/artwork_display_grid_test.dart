import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_grid.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import '../../../support/content_fakes.dart';
import '../../../support/image_loading.dart';

Artwork syntheticArtwork(
  int i, {
  bool sensitive = false,
  bool brokenImage = false,
}) => Artwork(
  id: '$i',
  title: '合成作品$i',
  artist: const Artist(id: 'synthetic-artist', name: '完整合成作者名称'),
  images: ImageVariants(
    medium: Uri.parse(
      brokenImage
          ? 'asset:///assets/demo/synthetic-missing.png'
          : 'asset:///assets/demo/night.webp',
    ),
  ),
  size: ImageSize(width: 400, height: 420 + i % 4 * 100),
  kind: ArtworkKind.manga,
  pageCount: 8,
  isBookmarked: false,
  ageRestriction: sensitive ? 1 : 0,
);

void main() {
  testWidgets(
    'pure mode hides information but retains selection and content confirmation',
    (tester) async {
      final policy = SyntheticContentControls()
        ..value = LocalContentControls(confirmSensitive: true);
      final c = ProviderContainer(
        overrides: [
          artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
          contentControlsRepositoryProvider.overrideWithValue(policy),
        ],
      );
      addTearDown(c.dispose);
      var selections = 0;
      await _mount(
        tester,
        c,
        ArtworkGrid(
          artworks: [syntheticArtwork(0, sensitive: true)],
          selectedIds: const {},
          onSelectionChanged: (_) => selections++,
        ),
      );
      await _set(tester, c, const ArtworkDisplayPreferences(pureImages: true));
      expect(find.text('合成作品0'), findsNothing);
      expect(find.text('完整合成作者名称'), findsNothing);
      expect(find.byKey(const ValueKey('bookmark-0')), findsNothing);
      expect(find.byKey(const ValueKey('content-reveal-0')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('content-reveal-0')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('sensitive-continue')));
      await settleImageWidgets(tester);
      expect(selections, 0);
      expect(find.byKey(const ValueKey('content-reveal-0')), findsNothing);
      expect(find.text('8'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('bookmark-select-0')));
      expect(selections, 1);
    },
  );

  testWidgets(
    'image-only errors keep retry and inside information never covers retry',
    (tester) async {
      final c = _container();
      addTearDown(c.dispose);
      await _mount(
        tester,
        c,
        ArtworkGrid(artworks: [syntheticArtwork(0, brokenImage: true)]),
      );
      await _set(
        tester,
        c,
        const ArtworkDisplayPreferences(
          infoPosition: ArtworkInfoPosition.inside,
          typePosition: ArtworkTypePosition.inside,
        ),
      );
      expect(find.byTooltip('重试图片'), findsOneWidget);
      expect(find.text('合成作品0'), findsNothing);
      await _set(tester, c, const ArtworkDisplayPreferences(pureImages: true));
      expect(find.byTooltip('重试图片'), findsOneWidget);
      await tester.tap(find.byTooltip('重试图片'));
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('page count sits six pixels inside the artwork corner', (
    tester,
  ) async {
    final c = _container();
    addTearDown(c.dispose);
    await _mount(tester, c, ArtworkGrid(artworks: [syntheticArtwork(0)]));
    final image = tester.getRect(find.byKey(const ValueKey('artwork-open-0')));
    final badge = tester.getRect(find.byKey(const ValueKey('artwork-pages-0')));
    expect(badge.size, const Size(28, 16));
    expect(badge.topRight, image.topRight + const Offset(-6, 6));
  });

  testWidgets(
    'title, artist and bookmark retain distinct targets and full labels',
    (tester) async {
      final c = _container();
      addTearDown(c.dispose);
      final router = await _mount(
        tester,
        c,
        ArtworkGrid(artworks: [syntheticArtwork(0)]),
      );
      final artist = find.byKey(const ValueKey('artwork-artist-0'));
      final bookmark = find.byKey(const ValueKey('bookmark-0'));
      expect(tester.getSize(artist).height, 48);
      expect(tester.getSize(bookmark), const Size(48, 48));
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('完整合成作者名称'), findsOneWidget);
      semantics.dispose();
      await tester.tap(find.text('合成作品0'));
      await tester.pumpAndSettle();
      expect(find.text('synthetic detail'), findsOneWidget);
      router.pop();
      await settleImageWidgets(tester);
      await tester.tap(artist);
      await tester.pumpAndSettle();
      expect(find.text('synthetic artist'), findsOneWidget);
      router.pop();
      await settleImageWidgets(tester);
      await _set(
        tester,
        c,
        const ArtworkDisplayPreferences(
          showTitle: false,
          showAuthor: false,
          showBookmark: false,
          typePosition: ArtworkTypePosition.hidden,
        ),
      );
      expect(find.text('合成作品0'), findsNothing);
      expect(find.byKey(const ValueKey('bookmark-0')), findsNothing);
      expect(find.text('完整合成作者名称'), findsNothing);
      final rect = tester.getRect(find.byType(ArtworkCard));
      final imageRect = tester.getRect(
        find.byKey(const ValueKey('artwork-open-0')),
      );
      expect(rect.height, imageRect.height);
      expect(tester.takeException(), isNull);
    },
  );

  for (final initialScroll in [100.0, 2500.0]) {
    testWidgets(
      'column changes retain visible anchor from offset $initialScroll',
      (tester) async {
        final c = _container();
        addTearDown(c.dispose);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        final artworks = List.generate(90, syntheticArtwork);
        await _mount(
          tester,
          c,
          ArtworkGrid(artworks: artworks),
          controller: controller,
        );
        controller.jumpTo(initialScroll);
        await settleImageWidgets(tester);
        for (final columns in [3, 1, 2]) {
          final visible =
              find.byType(ArtworkCard).evaluate().where((e) {
                final rect = tester.getRect(find.byWidget(e.widget));
                return rect.bottom > 0 && rect.top < 700;
              }).toList()..sort(
                (a, b) => int.parse((a.widget as ArtworkCard).artwork.id)
                    .compareTo(int.parse((b.widget as ArtworkCard).artwork.id)),
              );
          final anchor = (visible.first.widget as ArtworkCard).artwork.id;
          await _set(
            tester,
            c,
            ArtworkDisplayPreferences(compactColumns: columns),
          );
          final item = find.byKey(ValueKey(anchor));
          expect(
            item,
            findsOneWidget,
            reason: 'anchor $anchor after $columns columns',
          );
          final rect = tester.getRect(item);
          expect(
            rect.bottom,
            greaterThan(0),
            reason: 'anchor $anchor after $columns columns',
          );
          expect(
            rect.top,
            lessThan(700),
            reason: 'anchor $anchor after $columns columns',
          );
          expect(controller.offset, greaterThan(0));
          expect(tester.takeException(), isNull);
        }
        if (initialScroll > 100) {
          for (final width in [1024.0, 600.0, 390.0]) {
            final visible =
                find.byType(ArtworkCard).evaluate().where((e) {
                  final r = tester.getRect(find.byWidget(e.widget));
                  return r.bottom > 0 && r.top < 700;
                }).toList()..sort(
                  (a, b) => int.parse(
                    (a.widget as ArtworkCard).artwork.id,
                  ).compareTo(int.parse((b.widget as ArtworkCard).artwork.id)),
                );
            final anchor = (visible.first.widget as ArtworkCard).artwork.id;
            tester.view.physicalSize = Size(width, 700);
            await settleImageWidgets(tester);
            final rect = tester.getRect(find.byKey(ValueKey(anchor)));
            expect(
              rect.bottom,
              greaterThan(0),
              reason: 'resized anchor $anchor at $width',
            );
            expect(
              rect.top,
              lessThan(700),
              reason: 'resized anchor $anchor at $width',
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  }

  testWidgets(
    'phone three and tablet five columns adapt to larger type without rewriting preference',
    (tester) async {
      final c = _container();
      addTearDown(c.dispose);
      await _mount(
        tester,
        c,
        ArtworkGrid(artworks: List.generate(20, syntheticArtwork)),
      );
      const p = ArtworkDisplayPreferences(
        compactColumns: 3,
        expandedColumns: 5,
        infoPosition: ArtworkInfoPosition.inside,
        typePosition: ArtworkTypePosition.inside,
      );
      await _set(tester, c, p);
      expect(
        tester.getSize(find.byKey(const ValueKey('0'))).width,
        closeTo(334 / 3, .01),
      );
      tester.view.physicalSize = const Size(1024, 700);
      await settleImageWidgets(tester);
      expect(
        tester.getSize(find.byKey(const ValueKey('0'))).width,
        closeTo(944 / 5, .01),
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 700);
      await settleImageWidgets(tester);
      expect(find.text('当前字号下显示 1 列'), findsOneWidget);
      expect(c.read(artworkDisplayPreferencesProvider).compactColumns, 3);
      expect(tester.takeException(), isNull);
    },
  );
}

ProviderContainer _container() => ProviderContainer(
  overrides: [
    artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
  ],
);

Future<void> _set(
  WidgetTester tester,
  ProviderContainer c,
  ArtworkDisplayPreferences next,
) async {
  await c
      .read(appPreferencesProvider.notifier)
      .update(
        c.read(appPreferencesProvider).value.copyWith(artworkDisplay: next),
      );
  await settleImageWidgets(tester);
}

Future<GoRouter> _mount(
  WidgetTester tester,
  ProviderContainer c,
  Widget sliver, {
  ScrollController? controller,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 700);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: CustomScrollView(controller: controller, slivers: [sliver]),
        ),
      ),
      GoRoute(
        path: '/artworks/:id',
        builder: (_, _) => const Scaffold(body: Text('synthetic detail')),
      ),
      GoRoute(
        path: '/artists/:id',
        builder: (_, _) => const Scaffold(body: Text('synthetic artist')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        locale: const Locale('zh'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('zh')],
      ),
    ),
  );
  await settleImageWidgets(tester);
  return router;
}

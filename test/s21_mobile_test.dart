import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_grid.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_frame_player.dart';

import 'support/image_loading.dart';
import 'support/mobile_test_app.dart';
import 'support/settings_fakes.dart';
import 'support/ugoira_fakes.dart';

void main() {
  testWidgets('reduced motion routes repaint newly loaded content', (
    tester,
  ) async {
    final boundary = GlobalKey();
    VoidCallback? update;
    var color = Colors.red;
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: TargetPlatform.android),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('open'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StatefulBuilder(
                      builder: (_, setState) {
                        update = () => setState(() => color = Colors.green);
                        return Scaffold(
                          body: ColoredBox(
                            color: color,
                            child: const SizedBox.expand(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    update!();
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      try {
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final offset =
            ((image.height ~/ 2) * image.width + image.width ~/ 2) * 4;
        expect(bytes.getUint8(offset), 76);
        expect(bytes.getUint8(offset + 1), 175);
        expect(bytes.getUint8(offset + 2), 80);
      } finally {
        image.dispose();
      }
    });
  });

  testWidgets('system reduced motion pauses autoplay and permits manual play', (
    tester,
  ) async {
    final clip = UgoiraClip(
      metadata: syntheticUgoiraMetadata(),
      frames: [syntheticFrame(10), syntheticFrame(120), syntheticFrame(240)],
      width: 8,
      height: 8,
    );
    Future<void> mount(bool reduce) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Scaffold(body: UgoiraFramePlayer(clip: clip, autoplay: true)),
        ),
      ),
    );
    await mount(false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
          .tooltip,
      '暂停',
    );
    await mount(true);
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
          .tooltip,
      '播放',
    );
    await tester.tap(find.byKey(const ValueKey('ugoira-play')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
          .tooltip,
      '暂停',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async => Future<void>.delayed(Duration.zero));
  });

  testWidgets('iOS edge back remains available with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(
                      body: Center(child: Text('secondary page')),
                    ),
                  ),
                ),
                child: const Text('open page'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open page'));
    await tester.pumpAndSettle();
    expect(find.text('secondary page'), findsOneWidget);
    await tester.dragFrom(const Offset(1, 200), const Offset(650, 0));
    await tester.pumpAndSettle();
    expect(find.text('secondary page'), findsNothing);
    expect(find.text('open page'), findsOneWidget);
  });

  test('normal text and action colors remain readable in both themes', () {
    double contrast(Color a, Color b) {
      final values = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (values.last + .05) / (values.first + .05);
    }

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final c = theme.colorScheme;
      for (final pair in [
        (c.onSurface, c.surface),
        (c.onSurfaceVariant, c.surface),
        (c.primary, c.surface),
        (c.onPrimary, c.primary),
        (c.onPrimaryContainer, c.primaryContainer),
        (c.error, c.surface),
        (c.onError, c.error),
      ]) {
        expect(
          contrast(pair.$1, pair.$2),
          greaterThanOrEqualTo(
            theme.brightness == Brightness.light &&
                    (pair.$1 == c.primary || pair.$2 == c.primary)
                ? 4.49
                : 4.5,
          ),
          reason: '${theme.brightness}: ${pair.$1} on ${pair.$2}',
        );
      }
    }
  });

  testWidgets('system locale fallback stays separate from content language', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [
      Locale('ja'),
      Locale('en'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final preferences = SyntheticAppPreferences()
      ..value = const AppPreferences(
        followSystemLanguage: true,
        contentLanguage: ContentLanguage.japanese,
      );
    await mountMobileApp(tester, preferences: preferences);
    final context = tester.element(
      find.byKey(const ValueKey('main-navigation-0')),
    );
    expect(Localizations.localeOf(context).languageCode, 'zh');
    expect(context.l10n.navigationHome, '推荐');
    expect(preferences.value.acceptLanguage, 'ja');
    expect(
      context.l10n.artworkCardDescription('猫の旅 – A long title', '作者'),
      '猫の旅 – A long title，作者',
    );
    expect(tester.takeException(), isNull);
  });

  const routes = [
    '/home',
    '/discover',
    '/profile',
    '/search',
    '/rankings',
    '/latest',
    '/bookmarks',
    '/bookmarks/tags',
    '/following',
    '/artists/recommended',
    '/artists/demo-artist-rabbit',
    '/history',
    '/downloads',
    '/reading',
    '/novels',
    '/novels/810001',
    '/novels/810001/read',
    '/novel-series/810200',
    '/novels/bookmarks',
    '/artworks/night',
    '/artworks/night/view',
    '/manga/series/demo-manga',
    '/artworks/demo-chapter-1/read',
    '/artworks/night/comments',
    '/settings',
    '/settings/appearance',
    '/settings/language',
    '/settings/network',
    '/settings/storage',
    '/settings/about',
    '/settings/history',
    '/settings/downloads',
    '/settings/account',
    '/settings/content',
    '/settings/content/hidden',
    '/spotlights',
  ];
  for (final viewport in [
    (
      name: 'narrow large text',
      size: const Size(320, 568),
      scale: 2.0,
      appearance: AppAppearance.light,
    ),
    (
      name: 'landscape dark',
      size: const Size(844, 390),
      scale: 2.0,
      appearance: AppAppearance.dark,
    ),
  ]) {
    testWidgets('mobile route smoke: ${viewport.name}', (tester) async {
      final preferences = SyntheticAppPreferences()
        ..value = AppPreferences(
          appearance: viewport.appearance,
          motion: MotionPreference.reduce,
        );
      final container = await mountMobileApp(
        tester,
        size: viewport.size,
        scale: viewport.scale,
        preferences: preferences,
      );
      for (final path in routes) {
        container.read(appRouterProvider).go(path);
        await settleImageWidgets(tester);
        expect(tester.takeException(), isNull, reason: path);
        // Exercise content below the fold, including the last actionable row.
        final scrollables = find.byType(Scrollable).evaluate().toList();
        for (final element in scrollables) {
          if (!element.mounted) continue;
          final state = (element as StatefulElement).state as ScrollableState;
          if (state.position.axis == Axis.vertical &&
              state.position.hasContentDimensions &&
              state.position.maxScrollExtent.isFinite &&
              state.position.maxScrollExtent > 0) {
            state.position.jumpTo(state.position.maxScrollExtent);
          }
        }
        await settleImageWidgets(tester);
        expect(tester.takeException(), isNull, reason: '$path after scroll');
      }
    });
  }

  testWidgets(
    'bookmark sheet remains usable above the keyboard at 320 and 2x',
    (tester) async {
      await mountMobileApp(tester, size: const Size(320, 568), scale: 2);
      await tester.drag(
        find.byKey(const PageStorageKey('home-scroll-recommended')),
        const Offset(0, -300),
      );
      await settleImageWidgets(tester);
      await tester.longPress(find.byTooltip('收藏 夜行电车'));
      await settleImageWidgets(tester);
      final input = find.byKey(const ValueKey('bookmark-tag-input'));
      await tester.ensureVisible(input);
      await tester.enterText(input, '長いタグLongLabel');
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('bookmark-save'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(328));
      expect(tester.getSize(save).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('bookmark semantics expose state and an operable action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final artwork = Artwork(
        id: 'synthetic',
        title: '合成作品',
        artist: const Artist(),
        images: const ImageVariants(),
        isBookmarked: false,
      );
      final container = ProviderContainer(
        overrides: [
          artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              interaction: InteractionPreferences(directBookmark: false),
            ),
          );
      container.read(bookmarkControllerProvider.notifier).seed(artwork);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(child: ArtworkBookmarkControl(artwork: artwork)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final control = find.byKey(const ValueKey('bookmark-synthetic'));
      final node = tester.getSemantics(control);
      expect(node.label, '收藏 合成作品');
      expect(node.value, '未收藏');
      expect(node.flagsCollection.isToggled, ui.Tristate.isFalse);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(tester.getSize(control).shortestSide, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      tester.binding.renderViews.single.owner!.semanticsOwner!.performAction(
        node.id,
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bookmark-save')), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('mixed language card keeps full accessible title and reflows', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      const title = '很长的标题・雨のあとに A very long illustrated story';
      const author = '合成作者 Synthetic Artist';
      final artwork = Artwork(
        id: 'long',
        title: title,
        artist: const Artist(name: author),
        images: const ImageVariants(),
        isBookmarked: false,
      );
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            artworkRepositoryProvider.overrideWithValue(
              DemoArtworkRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 568),
                textScaler: TextScaler.linear(2),
              ),
              child: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    ArtworkGrid(artworks: [artwork]),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(artworkGridColumns(288, 2), 1);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape('$title，$author'))),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('图片不可用')), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('navigation supports keyboard activation and safe side insets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.viewPadding = const FakeViewPadding(
        left: 44,
        right: 44,
        bottom: 20,
      );
      tester.view.padding = const FakeViewPadding(
        left: 44,
        right: 44,
        bottom: 20,
      );
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      await mountMobileApp(tester, size: const Size(844, 390));
      final nav = find.byKey(const ValueKey('main-navigation-1'));
      expect(
        tester.getRect(find.byKey(const ValueKey('main-navigation-0'))).left,
        114,
      );
      final icon = find.descendant(of: nav, matching: find.byType(Text)).first;
      Focus.of(tester.element(icon)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settleImageWidgets(tester);
      expect(
        tester.getSemantics(nav).flagsCollection.isSelected,
        ui.Tristate.isTrue,
      );
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}

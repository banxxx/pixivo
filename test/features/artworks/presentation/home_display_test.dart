import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_grid.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../../support/home_display_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  for (final entry in homeDisplayModes.entries) {
    testWidgets(
      '${entry.key} applies saved display mode to the complete home feed',
      (tester) async {
        final width = entry.key == 'A10' ? 1024.0 : 390.0;
        final f = await mountDisplay(tester, entry.value, width: width);
        final card = firstCard();
        final image = inside(card, find.byType(ArtworkImage));
        final columns = entry.value.preferredColumns(width);
        expect(
          tester.getSize(card).width,
          closeTo((width - 32 - 12 * (columns - 1)) / columns, .01),
        );
        if (entry.value.pureImages) {
          expect(inside(card, find.text('夜行电车')), findsNothing);
          expect(inside(card, find.text('插画')), findsNothing);
          expect(
            inside(
              card,
              find.byKey(const ValueKey('bookmark-synthetic-display-0')),
            ),
            findsNothing,
          );
          await tester.tap(image);
          await settleImageWidgets(tester);
          expect(f.container.read(appRouterProvider).canPop(), isTrue);
          expect(find.byTooltip('看图设置'), findsOneWidget);
        } else {
          final title = inside(card, find.text('夜行电车'));
          final badge = inside(card, find.text('插画'));
          expect(title, findsOneWidget);
          if (entry.key == 'A6') {
            expect(
              tester.getRect(title).top,
              greaterThan(tester.getRect(badge).bottom + 4),
            );
            expect(
              tester
                  .getSize(
                    find
                        .ancestor(of: title, matching: find.byType(InkWell))
                        .first,
                  )
                  .width,
              closeTo(tester.getSize(card).width, .01),
            );
          }
          if (entry.key == 'A8' || entry.key == 'A9') {
            expect(
              tester.getRect(badge).top,
              lessThan(tester.getRect(image).top + 30),
            );
          }
          if (entry.key == 'A9') {
            expect(
              tester.getRect(title).bottom,
              lessThan(tester.getRect(image).bottom),
            );
            expect(
              tester.getRect(inside(card, find.text('8'))).top,
              lessThan(tester.getRect(image).top + 30),
            );
          }
          expect(
            tester.getSize(
              find.byKey(const ValueKey('bookmark-synthetic-display-0')),
            ),
            const Size(48, 48),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'inside title, author, image and bookmark keep separate real actions',
    (tester) async {
      final f = await mountDisplay(tester, homeDisplayModes['A9']!);
      final card = firstCard();
      await tester.tap(
        inside(
          card,
          find.byKey(const ValueKey('bookmark-synthetic-display-0')),
        ),
      );
      await settleImageWidgets(tester);
      expect(
        f.container.read(bookmarkProvider('synthetic-display-0')).isBookmarked,
        isTrue,
      );
      expect(f.container.read(appRouterProvider).canPop(), isFalse);
      final heart = inside(
        card,
        find.byWidgetPredicate(
          (w) => w is AppGlyphIcon && w.glyph == AppGlyph.heartFilled,
        ),
      );
      expect(heart, findsOneWidget);
      expect(tester.getSize(heart), const Size(14, 14));
      await tester.tap(inside(card, find.text('合成画师 1')));
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('home-header')), findsNothing);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      await tester.tap(inside(firstCard(), find.text('夜行电车')));
      await settleImageWidgets(tester);
      expect(find.byTooltip('看图设置'), findsOneWidget);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      await tester.tapAt(
        tester
                .getRect(inside(firstCard(), find.byType(ArtworkImage)))
                .topCenter +
            const Offset(0, 45),
      );
      await settleImageWidgets(tester);
      expect(find.byTooltip('看图设置'), findsOneWidget);
    },
  );

  testWidgets(
    'display settings change home without replacing its loaded query',
    (tester) async {
      final f = await mountDisplay(tester, const ArtworkDisplayPreferences());
      final state = f.container.read(
        artworkFeedProvider(const FeedQuery.recommended()),
      );
      f.container.read(appRouterProvider).push('/settings/display');
      await settleImageWidgets(tester);
      await tester.tap(find.text('3 列'));
      await settleImageWidgets(tester);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      expect(tester.getSize(firstCard()).width, closeTo(334 / 3, .01));
      expect(
        f.container.read(artworkFeedProvider(const FeedQuery.recommended())),
        same(state),
      );
      f.container.read(appRouterProvider).push('/settings/display');
      await settleImageWidgets(tester);
      final pure = inside(
        find.byKey(const ValueKey('display-pure')),
        find.byType(AppSwitch),
      );
      await tester.ensureVisible(pure);
      await tester.tap(pure);
      await settleImageWidgets(tester);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      expect(inside(firstCard(), find.text('夜行电车')), findsNothing);
      expect(f.preferences.value.artworkDisplay.compactColumns, 3);
      expect(f.preferences.value.artworkDisplay.showTitle, isTrue);
      expect(
        f.artworks.queries.whereType<RecommendedFeedQuery>(),
        hasLength(1),
      );
    },
  );

  testWidgets(
    'mode and width changes keep pagination data and the visible artwork',
    (tester) async {
      final f = await mountDisplay(
        tester,
        const ArtworkDisplayPreferences(),
        pageSize: 12,
      );
      final controller = f.container.read(
        artworkFeedProvider(const FeedQuery.recommended()).notifier,
      );
      await controller.loadMore();
      await settleImageWidgets(tester);
      final before = f.container.read(
        artworkFeedProvider(const FeedQuery.recommended()),
      );
      await tester.drag(
        find.byKey(const PageStorageKey('home-scroll-recommended')),
        const Offset(0, -600),
      );
      await settleImageWidgets(tester);
      final visible =
          find.byType(ArtworkCard).evaluate().where((e) {
            final rect = tester.getRect(find.byWidget(e.widget));
            return rect.bottom > 44 && rect.top < 700;
          }).toList()..sort(
            (a, b) => (a.widget as ArtworkCard).artwork.id.compareTo(
              (b.widget as ArtworkCard).artwork.id,
            ),
          );
      final id = (visible.first.widget as ArtworkCard).artwork.id;
      await updateDisplay(tester, f, homeDisplayModes['A9']!);
      expect(tester.getRect(find.byKey(ValueKey(id))).bottom, greaterThan(0));
      expect(tester.getRect(find.byKey(ValueKey(id))).top, lessThan(740));
      tester.view.physicalSize = const Size(1024, 844);
      await settleImageWidgets(tester);
      await updateDisplay(tester, f, homeDisplayModes['A10']!);
      final after = f.container.read(
        artworkFeedProvider(const FeedQuery.recommended()),
      );
      expect(after.items, before.items);
      expect(after.nextCursor, before.nextCursor);
      expect(
        f.artworks.queries.whereType<RecommendedFeedQuery>(),
        hasLength(2),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('narrow title-less cards do not reserve an empty title row', (
    tester,
  ) async {
    final f = await mountDisplay(tester, homeDisplayModes['A6']!);
    final oldHeight = tester.getSize(firstCard()).height;
    await updateDisplay(
      tester,
      f,
      homeDisplayModes['A6']!.copyWith(showTitle: false),
    );
    expect(inside(firstCard(), find.text('插画')), findsOneWidget);
    expect(inside(firstCard(), find.text('夜行电车')), findsNothing);
    expect(oldHeight - tester.getSize(firstCard()).height, closeTo(23, .05));
  });

  for (final mode in ['A7', 'A9']) {
    testWidgets(
      '$mode preserves sensitive confirmation without opening detail',
      (tester) async {
        final f = await mountDisplay(
          tester,
          homeDisplayModes[mode]!,
          sensitive: true,
        );
        final reveal = find.byKey(
          const ValueKey('content-reveal-synthetic-display-0'),
        );
        expect(reveal, findsOneWidget);
        expect(inside(firstCard(), find.byType(Image)), findsNothing);
        await tester.tap(reveal);
        await settleImageWidgets(tester);
        await tester.tap(find.byKey(const ValueKey('sensitive-continue')));
        await settleImageWidgets(tester);
        expect(reveal, findsNothing);
        expect(inside(firstCard(), find.byType(Image)), findsWidgets);
        expect(f.container.read(appRouterProvider).canPop(), isFalse);
      },
    );
  }

  testWidgets('pure image error remains retryable without opening detail', (
    tester,
  ) async {
    final f = await mountDisplay(tester, homeDisplayModes['A7']!, broken: true);
    expect(inside(firstCard(), find.byTooltip('重试图片')), findsOneWidget);
    await tester.tap(inside(firstCard(), find.byTooltip('重试图片')));
    await settleImageWidgets(tester);
    expect(f.container.read(appRouterProvider).canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1024.0]) {
    testWidgets(
      'inside information supports dark double text at width $width',
      (tester) async {
        final f = await mountDisplay(
          tester,
          homeDisplayModes['A9']!.copyWith(
            compactColumns: 3,
            expandedColumns: 5,
          ),
          width: width,
          scale: 2,
          dark: true,
        );
        expect(f.preferences.value.artworkDisplay.expandedColumns, 5);
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byKey(const PageStorageKey('home-scroll-recommended')),
          const Offset(0, -300),
        );
        await settleImageWidgets(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Finder firstCard() => find.byKey(const ValueKey('synthetic-display-0'));
Finder inside(Finder parent, Finder child) =>
    find.descendant(of: parent, matching: child);

Future<MainDiscoveryFixture> mountDisplay(
  WidgetTester tester,
  ArtworkDisplayPreferences p, {
  double width = 390,
  double scale = 1,
  bool dark = false,
  int pageSize = 20,
  bool broken = false,
  bool sensitive = false,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final f = MainDiscoveryFixture(
    pageSize: pageSize,
    details: homeDisplayDetails(broken: broken, sensitive: sensitive),
  );
  f.preferences.value = AppPreferences(
    artworkDisplay: p,
    appearance: dark ? AppAppearance.dark : AppAppearance.light,
  );
  addTearDown(f.dispose);
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  return f;
}

Future<void> updateDisplay(
  WidgetTester tester,
  MainDiscoveryFixture f,
  ArtworkDisplayPreferences p,
) async {
  await f.container
      .read(appPreferencesProvider.notifier)
      .update(
        f.container
            .read(appPreferencesProvider)
            .value
            .copyWith(artworkDisplay: p),
      );
  await settleImageWidgets(tester);
}

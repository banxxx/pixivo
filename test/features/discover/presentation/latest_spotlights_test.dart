import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/discover/application/latest_browse_provider.dart';
import 'package:pixivo/features/discover/domain/latest_filters.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../../support/latest_spotlights_fakes.dart';
import '../../../support/image_loading.dart';

Finder key(String value) => find.byKey(ValueKey(value));
Future<LatestSpotlightsFixture> mount(
  WidgetTester tester, {
  LatestSpotlightsFixture? fixture,
  String route = '/latest',
  bool large = false,
}) async {
  tester.view.physicalSize = large
      ? const Size(320, 568)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final f = fixture ?? LatestSpotlightsFixture();
  if (large) {
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
  }
  addTearDown(f.dispose);
  f.go(route);
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  return f;
}

Future<void> openFilters(WidgetTester tester) async {
  await tester.tap(key('latest-open-filter'));
  await settleImageWidgets(tester);
}

void main() {
  testWidgets(
    'filter draft cancels, resets and applies without extra source requests',
    (tester) async {
      final f = await mount(tester);
      final calls = f.artworks.calls.length;
      await openFilters(tester);
      await tester.tap(key('latest-filter-ai-LatestAi.generated'));
      await tester.tap(find.text('取消'));
      await settleImageWidgets(tester);
      expect(f.container.read(latestFiltersProvider).ai, LatestAi.all);
      await openFilters(tester);
      await tester.tap(key('latest-filter-period-LatestPeriod.day'));
      await tester.tap(key('latest-filter-ai-LatestAi.nonAi'));
      await tester.tap(key('latest-filter-apply'));
      await settleImageWidgets(tester);
      expect(f.container.read(latestFiltersProvider).period, LatestPeriod.day);
      expect(f.container.read(latestFiltersProvider).ai, LatestAi.nonAi);
      expect(tester.widget<AppSwitch>(key('latest-hide-ai')).value, isTrue);
      expect(find.text('AI生成'), findsNothing);
      await tester.tap(key('latest-hide-ai'));
      await settleImageWidgets(tester);
      expect(f.container.read(latestFiltersProvider).ai, LatestAi.all);
      await tester.tap(key('latest-kind-manga'));
      await settleImageWidgets(tester);
      await openFilters(tester);
      await tester.tap(key('latest-filter-reset'));
      await tester.tap(key('latest-filter-apply'));
      await settleImageWidgets(tester);
      expect(f.container.read(latestFiltersProvider).kind, LatestKind.manga);
      expect(f.container.read(latestFiltersProvider).period, LatestPeriod.all);
      expect(f.artworks.calls.length, calls);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sheet closes on scope replacement and cannot apply the old draft',
    (tester) async {
      final f = await mount(tester);
      await openFilters(tester);
      await tester.tap(key('latest-filter-ai-LatestAi.generated'));
      f.container.read(syntheticLatestScopeProvider.notifier).change();
      await settleImageWidgets(tester);
      expect(key('latest-filter-sheet'), findsNothing);
      expect(f.container.read(latestFiltersProvider).ai, LatestAi.all);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('source retry is independent and retains the successful source', (
    tester,
  ) async {
    final f = LatestSpotlightsFixture()
      ..artworks.failInitial.add(ArtworkContentType.manga);
    await mount(tester, fixture: f);
    expect(key('synthetic-latest-0'), findsOneWidget);
    expect(key('latest-retry-manga'), findsOneWidget);
    final calls = f.artworks.calls.length;
    f.artworks.failInitial.clear();
    await tester.tap(key('latest-retry-manga'));
    await settleImageWidgets(tester);
    expect(f.artworks.calls.length, calls + 1);
    expect(key('latest-retry-manga'), findsNothing);
    expect(key('synthetic-latest-2'), findsOneWidget);
  });

  testWidgets(
    'empty local filter offers explicit continuation without automatic paging',
    (tester) async {
      final f = await mount(
        tester,
        fixture: LatestSpotlightsFixture(pageSize: 1),
      );
      await openFilters(tester);
      await tester.tap(key('latest-filter-ai-LatestAi.generated'));
      await tester.tap(key('latest-filter-apply'));
      await settleImageWidgets(tester);
      expect(f.container.read(latestBrowseProvider).items, isEmpty);
      final before = f.artworks.calls
          .where((c) => c.$1 is LatestFeedQuery)
          .length;
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -300),
      );
      await settleImageWidgets(tester);
      expect(
        f.artworks.calls.where((c) => c.$1 is LatestFeedQuery).length,
        before,
      );
      await tester.tap(key('latest-load-more'));
      await settleImageWidgets(tester);
      expect(find.text('AI生成'), findsOneWidget);
    },
  );

  testWidgets(
    'latest bookmark, author and detail actions remain independent with current statistics',
    (tester) async {
      final f = await mount(tester);
      await tester.tap(key('bookmark-synthetic-latest-0'));
      await settleImageWidgets(tester);
      expect(
        f.container.read(bookmarkProvider('synthetic-latest-0')).isBookmarked,
        isTrue,
      );
      expect(
        find.descendant(
          of: key('synthetic-latest-0'),
          matching: find.text('329'),
        ),
        findsOneWidget,
      );
      expect(f.container.read(appRouterProvider).canPop(), isFalse);
      await tester.tap(key('artwork-artist-synthetic-latest-0'));
      await settleImageWidgets(tester);
      expect(f.container.read(appRouterProvider).canPop(), isTrue);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      final before = f.artworks.calls
          .where((c) => c.$1 is LatestFeedQuery)
          .length;
      await tester.tap(key('artwork-open-synthetic-latest-0'));
      await settleImageWidgets(tester);
      expect(find.byTooltip('看图设置'), findsOneWidget);
      f.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      expect(
        f.artworks.calls.where((c) => c.$1 is LatestFeedQuery).length,
        before,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('pure mode removes AI, motion, stats and bookmark decorations', (
    tester,
  ) async {
    final f = LatestSpotlightsFixture();
    f.preferences.value = const AppPreferences(
      artworkDisplay: ArtworkDisplayPreferences(pureImages: true),
    );
    await mount(tester, fixture: f);
    expect(find.text('AI生成'), findsNothing);
    expect(key('bookmark-synthetic-latest-0'), findsNothing);
    expect(find.text('328'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_outlined), findsNothing);
    expect(key('artwork-open-synthetic-latest-0'), findsOneWidget);
  });

  testWidgets(
    'local show restricted keeps image guard and saved hidden rules',
    (tester) async {
      final f = LatestSpotlightsFixture();
      f.controls.value = LocalContentControls(
        rules: [
          HiddenContentRule(
            kind: HiddenContentKind.artwork,
            value: 'synthetic-latest-0',
          ),
        ],
      );
      await mount(tester, fixture: f);
      await openFilters(tester);
      await tester.tap(key('latest-filter-restricted-true'));
      await tester.tap(key('latest-filter-apply'));
      await settleImageWidgets(tester);
      final image = find.descendant(
        of: key('artwork-open-synthetic-latest-0'),
        matching: find.byType(Image),
      );
      expect(image, findsNothing);
      expect(f.controls.value.rules, hasLength(1));
      expect(f.controls.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('barrier and back discard filter draft', (tester) async {
    final f = await mount(tester);
    await openFilters(tester);
    await tester.tap(key('latest-filter-ai-LatestAi.generated'));
    await tester.tapAt(const Offset(15, 15));
    await settleImageWidgets(tester);
    expect(key('latest-filter-sheet'), findsNothing);
    expect(f.container.read(latestFiltersProvider).ai, LatestAi.all);
    await openFilters(tester);
    await tester.tap(key('latest-filter-ai-LatestAi.generated'));
    await tester.binding.handlePopRoute();
    await settleImageWidgets(tester);
    expect(key('latest-filter-sheet'), findsNothing);
    expect(f.container.read(latestFiltersProvider).ai, LatestAi.all);
  });

  testWidgets(
    'empty spotlight page with cursor requires explicit continuation',
    (tester) async {
      final f = LatestSpotlightsFixture()..spotlights.emptyFirstPage = true;
      await mount(tester, fixture: f, route: '/spotlights');
      final calls = f.spotlights.calls.length;
      expect(key('spotlight-hero'), findsNothing);
      expect(key('spotlight-load-more'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await settleImageWidgets(tester);
      expect(f.spotlights.calls.length, calls);
      await tester.tap(key('spotlight-load-more'));
      await settleImageWidgets(tester);
      expect(key('spotlight-hero'), findsOneWidget);
      expect(f.spotlights.calls.length, calls + 1);
      expect(f.spotlights.calls.last.$2, isA<SyntheticSpotlightCursor>());
    },
  );

  testWidgets(
    'spotlight hero and row have working accessibility actions and category control',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final f = await mount(tester, route: '/spotlights');
        expect(find.text('Pixivision'), findsOneWidget);
        for (final article in f.spotlights.items.take(2)) {
          final node = tester.getSemantics(
            find.bySemanticsLabel(article.title),
          );
          expect(
            node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
            isTrue,
          );
          node.owner!.performAction(node.id, ui.SemanticsAction.tap);
          await settleImageWidgets(tester);
          expect(f.container.read(appRouterProvider).canPop(), isTrue);
          expect(find.text('原创合成文章正文，用于隔离验证。'), findsOneWidget);
          f.container.read(appRouterProvider).pop();
          await settleImageWidgets(tester);
        }
        await tester.tap(key('spotlight-category'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('漫画').last);
        await settleImageWidgets(tester);
        expect(f.spotlights.calls.last.$1, SpotlightCategory.manga);
        expect(find.text(f.spotlights.items.first.title), findsNothing);
        f.container.read(syntheticLatestScopeProvider.notifier).change();
        await settleImageWidgets(tester);
        expect(f.spotlights.calls.last.$1, SpotlightCategory.all);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'spotlight refresh and append failures keep content and retry actual cursor',
    (tester) async {
      final f = LatestSpotlightsFixture()..spotlights.pageSize = 2;
      await mount(tester, fixture: f, route: '/spotlights');
      final provider = spotlightFeedProvider(SpotlightCategory.all);
      final controller = f.container.read(provider.notifier);
      f.spotlights.fail = true;
      await controller.refresh();
      await settleImageWidgets(tester);
      expect(key('spotlight-hero'), findsOneWidget);
      expect(f.container.read(provider).refreshError, isNotNull);
      f.spotlights.fail = false;
      await controller.refresh();
      await settleImageWidgets(tester);
      final cursor = f.container.read(provider).nextCursor;
      f.spotlights.failMore = true;
      await tester.tap(key('spotlight-load-more'));
      await settleImageWidgets(tester);
      expect(f.container.read(provider).items, hasLength(2));
      expect(f.container.read(provider).loadMoreError, isNotNull);
      f.spotlights.failMore = false;
      await tester.tap(key('spotlight-load-more'));
      await settleImageWidgets(tester);
      expect(f.spotlights.calls.last.$2, same(cursor));
      expect(f.container.read(provider).items, hasLength(4));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'spotlight empty and absent thumbnail/date states do not invent metadata',
    (tester) async {
      final f = LatestSpotlightsFixture()..spotlights.items = [];
      await mount(tester, fixture: f, route: '/spotlights');
      expect(key('spotlight-hero'), findsNothing);
      f.spotlights.items = [
        SpotlightArticle(
          id: '930099',
          title: '合成无日期文章',
          url: Uri.https('www.pixivision.net', '/zh/a/930099'),
        ),
      ];
      await f.container
          .read(spotlightFeedProvider(SpotlightCategory.all).notifier)
          .refresh();
      await settleImageWidgets(tester);
      expect(find.text('合成无日期文章'), findsOneWidget);
      expect(find.textContaining('2026.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final route in ['/latest', '/spotlights']) {
    testWidgets(
      '$route supports narrow double text, dark theme and scrolling',
      (tester) async {
        await mount(tester, route: route, large: true);
        if (route == '/latest') {
          await openFilters(tester);
          expect(
            tester.getSize(key('latest-filter-apply')).height,
            greaterThanOrEqualTo(48),
          );
          await tester.drag(key('latest-filter-body'), const Offset(0, -600));
          await settleImageWidgets(tester);
          await tester.ensureVisible(key('latest-filter-multiple'));
          await tester.tap(key('latest-filter-multiple'));
          await tester.tap(key('latest-filter-apply'));
          await settleImageWidgets(tester);
        } else {
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await settleImageWidgets(tester);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}

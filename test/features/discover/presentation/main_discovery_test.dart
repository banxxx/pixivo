import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artists/application/artist_list_controller.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/presentation/artist_row.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/discover/application/discovery_following_provider.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../../../support/main_discovery_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  testWidgets('home tabs retain query-specific streams and ranking entry', (
    tester,
  ) async {
    final f = await mount(tester);
    expect(find.byKey(const ValueKey('home-header')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-category-manga')));
    await settleImageWidgets(tester);
    expect(
      f.artworks.queries.whereType<RecommendedFeedQuery>().last.contentType,
      ArtworkContentType.manga,
    );
    await tester.tap(find.byKey(const ValueKey('home-category-recommended')));
    await settleImageWidgets(tester);
    expect(find.text('夜行电车'), findsOneWidget);
    await tester.tap(find.byTooltip('排行与日期'));
    await settleImageWidgets(tester);
    expect(f.artworks.queries.last, isA<RankingFeedQuery>());
  });

  testWidgets('home trend opens exact tag search using raw name', (
    tester,
  ) async {
    final f = await mount(tester);
    await tester.tap(find.text('#夜景'));
    await settleImageWidgets(tester);
    final query = f.artworks.queries.whereType<SearchFeedQuery>().last;
    expect(query.word, '夜景');
    expect(query.target, SearchTarget.exactMatchForTags);
  });

  testWidgets('failed home trends leave feed and retry without feed fetch', (
    tester,
  ) async {
    final f = MainDiscoveryFixture()..tags.fail = true;
    await mount(tester, fixture: f);
    expect(find.text('夜行电车'), findsOneWidget);
    final calls = f.artworks.queries.length;
    f.tags.fail = false;
    await tester.tap(find.text('趋势加载失败，重试'));
    await settleImageWidgets(tester);
    expect(find.text('#夜景'), findsOneWidget);
    expect(f.artworks.queries.length, calls);
  });

  testWidgets('dedicated tags use actual count and never fabricated totals', (
    tester,
  ) async {
    await mount(tester, route: '/trending-tags');
    expect(find.text('已显示 8 个热门标签'), findsOneWidget);
    expect(find.textContaining('每小时'), findsNothing);
    expect(find.textContaining('12.4万'), findsNothing);
    expect(find.text('Night view'), findsOneWidget);
  });

  testWidgets('tags refresh failure retains data and retry recovers', (
    tester,
  ) async {
    final f = await mount(tester, route: '/trending-tags');
    f.tags.fail = true;
    await tester.tap(find.text('刷新'));
    await tester.pumpAndSettle();
    expect(find.text('#夜景'), findsOneWidget);
    expect(find.text('刷新失败，保留上次的热门标签'), findsOneWidget);
    f.tags.fail = false;
    await tester.tap(find.text('刷新'));
    await settleImageWidgets(tester);
    expect(find.text('刷新失败，保留上次的热门标签'), findsNothing);
  });

  testWidgets('tag rows retain Pen spacing without invented preview slots', (
    tester,
  ) async {
    await mount(tester, route: '/trending-tags');
    final row = find.byKey(const ValueKey('trending-tag-夜景'));
    expect(tester.getRect(row), const Rect.fromLTWH(16, 92, 358, 72));
    expect(
      tester.getTopLeft(find.text('#夜景')).dx -
          tester.getTopRight(find.text('01')).dx,
      10,
    );
    expect(tester.getSize(find.text('01')).height, 19);
    expect(tester.getSize(find.text('Night view')).height, 13);
    final image = find.descendant(of: row, matching: find.byType(ArtworkImage));
    expect(image, findsOneWidget);
    expect(tester.getSize(image), const Size.square(34));
    final chevron = find.descendant(
      of: row,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is AppGlyphIcon && widget.glyph == AppGlyph.chevronRight,
      ),
    );
    expect(tester.widget<AppGlyphIcon>(chevron).color, const Color(0xFFA7ADB7));
    expect(tester.getSize(find.text('已显示 8 个热门标签')).height, 13);
  });

  testWidgets('recommended cards match compact follow and preview geometry', (
    tester,
  ) async {
    await mount(tester, route: '/artists/recommended');
    final row = find.byType(ArtistRow).first;
    expect(tester.getRect(row), const Rect.fromLTWH(0, 96, 390, 160));
    final previews = find.descendant(
      of: row,
      matching: find.byType(ArtworkImage),
    );
    expect(previews, findsNWidgets(3));
    final firstImage = tester.getRect(previews.first);
    expect(firstImage.left, 16);
    expect(firstImage.top, 160);
    expect(firstImage.width, closeTo(346 / 3, .01));
    expect(firstImage.height, 84);
    final follow = find.byKey(
      const ValueKey('artist-follow-synthetic-author-0'),
    );
    final followButton = tester.widget<OutlinedButton>(follow);
    expect(followButton.style!.minimumSize!.resolve({}), const Size(79, 30));
    expect(tester.getSize(follow).height, 30);
    final icon = find.descendant(
      of: follow,
      matching: find.byType(AppGlyphIcon),
    );
    final label = find.descendant(of: follow, matching: find.text('已关注'));
    expect(tester.getTopLeft(label).dx - tester.getTopRight(icon).dx, 5);
    expect(
      tester.widget<OutlinedButton>(follow).style!.backgroundColor!.resolve({}),
      const Color(0xFFEDF0F5),
    );
  });

  testWidgets('empty and missing-cover tags remain usable', (tester) async {
    final f = MainDiscoveryFixture()
      ..tags.items = const [TrendingTag(name: 'a & b/#')];
    await mount(tester, fixture: f, route: '/trending-tags');
    await tester.tap(find.byKey(const ValueKey('trending-tag-a & b/#')));
    await settleImageWidgets(tester);
    expect(
      f.artworks.queries.whereType<SearchFeedQuery>().last.word,
      'a & b/#',
    );
  });

  testWidgets('original content language hides only tag translation', (
    tester,
  ) async {
    final f = MainDiscoveryFixture();
    f.preferences.value = const AppPreferences(
      contentLanguage: ContentLanguage.original,
    );
    await mount(tester, fixture: f, route: '/trending-tags');
    expect(find.text('#夜景'), findsOneWidget);
    expect(find.text('Night view'), findsNothing);
  });

  testWidgets(
    'tiny gated tag preview has an icon and never mounts image bytes',
    (tester) async {
      final f = MainDiscoveryFixture()
        ..tags.items = [
          TrendingTag(name: '合成受限标签', artwork: mainDiscoveryDetails[5].artwork),
        ];
      await mount(tester, fixture: f, route: '/trending-tags');
      final row = find.byKey(const ValueKey('trending-tag-合成受限标签'));
      expect(
        find.descendant(of: row, matching: find.byType(Image)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.visibility_off_outlined),
        ),
        findsOneWidget,
      );
      await tester.tap(row);
      await settleImageWidgets(tester);
      expect(
        f.artworks.queries.whereType<SearchFeedQuery>().last.word,
        '合成受限标签',
      );
    },
  );

  testWidgets('discovery exposes all four routed shortcuts', (tester) async {
    final f = await mount(tester, route: '/discover');
    for (final route in [
      '/trending-tags',
      '/artists/recommended',
      '/latest',
      '/rankings',
    ]) {
      await tester.tap(find.byKey(ValueKey('discover-entry-$route')));
      await settleImageWidgets(tester);
      expect(f.container.read(appRouterProvider).canPop(), isTrue);
      expect(find.byKey(const ValueKey('discover-header')), findsNothing);
      f.go('/discover');
      await settleImageWidgets(tester);
    }
  });

  testWidgets(
    'feature swipes and opens the selected article without network launch',
    (tester) async {
      final f = await mount(tester, route: '/discover');
      await tester.drag(find.byType(PageView), const Offset(-330, 0));
      await settleImageWidgets(tester);
      expect(find.text('合成特辑 2'), findsOneWidget);
      await tester.tap(find.text('合成特辑 2'));
      await settleImageWidgets(tester);
      expect(find.text('合成特辑 2'), findsWidgets);
      expect(f.container.read(appRouterProvider).canPop(), isTrue);
      expect(find.byType(PageView), findsNothing);
    },
  );

  testWidgets(
    'discovery shortcuts and feature expose working accessibility actions',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final f = await mount(tester, route: '/discover');
        final featureTitle = f.spotlights.items.first.title;
        for (final label in ['排行榜', '热门标签', '推荐作者', '新作广场', featureTitle]) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(
            node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
            isTrue,
            reason: label,
          );
        }
        final entry = tester.getSemantics(find.bySemanticsLabel('热门标签'));
        entry.owner!.performAction(entry.id, ui.SemanticsAction.tap);
        await settleImageWidgets(tester);
        expect(find.text('已显示 8 个热门标签'), findsOneWidget);
        f.go('/discover');
        await settleImageWidgets(tester);
        final feature = tester.getSemantics(
          find.bySemanticsLabel(featureTitle),
        );
        feature.owner!.performAction(feature.id, ui.SemanticsAction.tap);
        await settleImageWidgets(tester);
        expect(find.byType(PageView), findsNothing);
        expect(find.text(featureTitle), findsWidgets);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'local R18 filter keeps empty page cursor for explicit continuation',
    (tester) async {
      final f = MainDiscoveryFixture(pageSize: 2);
      await mount(tester, fixture: f, route: '/discover');
      final calls = f.artworks.queries.length;
      await tester.tap(find.byKey(const ValueKey('discover-filter-true')));
      await settleImageWidgets(tester);
      var filtered = f.container.read(discoveryFollowingProvider(true));
      expect(filtered.items, isEmpty);
      expect(filtered.canLoadMore, isTrue);
      expect(filtered.canAutoLoadMore, isFalse);
      expect(f.artworks.queries.length, calls);
      await f.container
          .read(artworkFeedProvider(const FeedQuery.following()).notifier)
          .loadMore();
      await f.container
          .read(artworkFeedProvider(const FeedQuery.following()).notifier)
          .loadMore();
      await settleImageWidgets(tester);
      filtered = f.container.read(discoveryFollowingProvider(true));
      expect(filtered.items.map((a) => a.id), ['synthetic-main-5']);
      await tester.tap(find.byKey(const ValueKey('discover-filter-false')));
      await settleImageWidgets(tester);
      expect(
        f.container.read(discoveryFollowingProvider(false)).items,
        hasLength(6),
      );
    },
  );

  testWidgets('recommended authors preserve private follow workflow', (
    tester,
  ) async {
    final f = await mount(tester, route: '/artists/recommended');
    expect(find.text('@synthetic_1'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('artist-follow-synthetic-author-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('私密关注'));
    await tester.pumpAndSettle();
    expect(find.text('已私密关注'), findsOneWidget);
    expect(f.artists.calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recommended authors refresh failure keeps cards and recovers', (
    tester,
  ) async {
    final f = await mount(tester, route: '/artists/recommended');
    f.artists.fail = true;
    await tester.tap(find.text('刷新'));
    await tester.pumpAndSettle();
    expect(find.text('@synthetic_0'), findsOneWidget);
    expect(
      f.container
          .read(artistListProvider(const ArtistQuery.recommended()))
          .refreshError,
      isNotNull,
    );
    f.artists.fail = false;
    await tester.tap(find.text('刷新'));
    await settleImageWidgets(tester);
    expect(
      f.container
          .read(artistListProvider(const ArtistQuery.recommended()))
          .refreshError,
      isNull,
    );
  });

  testWidgets(
    'recommended author pagination keeps query and appends unique cards',
    (tester) async {
      final f = MainDiscoveryFixture(artistPageSize: 1);
      await mount(tester, fixture: f, route: '/artists/recommended');
      await tester.tap(find.text('加载更多'));
      await settleImageWidgets(tester);
      expect(find.text('@synthetic_1'), findsOneWidget);
      expect(f.artists.calls, 2);
    },
  );

  for (final route in [
    '/home',
    '/discover',
    '/trending-tags',
    '/artists/recommended',
  ]) {
    testWidgets('$route supports 320px double text and dark appearance', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final f = MainDiscoveryFixture();
      f.preferences.value = const AppPreferences(
        appearance: AppAppearance.dark,
      );
      await mount(tester, fixture: f, route: route, keepViewport: true);
      expect(tester.takeException(), isNull);
      if (route == '/trending-tags') {
        expect(tester.getSize(find.text('01')).height, lessThan(60));
        expect(tester.getSize(find.text('01')).width, greaterThanOrEqualTo(40));
      }
      final scrolls = find.byType(Scrollable);
      await tester.drag(scrolls.last, const Offset(0, -280));
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<MainDiscoveryFixture> mount(
  WidgetTester tester, {
  MainDiscoveryFixture? fixture,
  String route = '/home',
  bool keepViewport = false,
}) async {
  final f = fixture ?? MainDiscoveryFixture();
  if (!keepViewport) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  addTearDown(f.dispose);
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  if (route != '/home') {
    f.go(route);
    await settleImageWidgets(tester);
  }
  return f;
}

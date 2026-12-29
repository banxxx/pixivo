import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../../../support/main_discovery_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  testWidgets('empty following explains new work and keeps the section link', (
    tester,
  ) async {
    await _mount(tester, MainDiscoveryFixture(details: const []));
    final empty = find.byKey(const ValueKey('discover-following-empty'));
    expect(find.text('暂无关注动态'), findsOneWidget);
    expect(find.text('你关注的作者发布的新作会显示在这里'), findsOneWidget);
    expect(find.text('已加载 0 个作品'), findsNothing);
    expect(find.text('继续加载'), findsNothing);
    expect(
      tester
          .widgetList<AppGlyphIcon>(
            find.descendant(of: empty, matching: find.byType(AppGlyphIcon)),
          )
          .map((icon) => icon.glyph),
      [AppGlyph.userRound, AppGlyph.sparklesFilled],
    );
    final link = find.byKey(const ValueKey('discover-following-all'));
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    await tester.tap(link);
    await settleImageWidgets(tester);
    expect(find.byKey(const ValueKey('following-header')), findsOneWidget);
  });

  testWidgets('a finished filtered feed can return to all works', (
    tester,
  ) async {
    final f = MainDiscoveryFixture(
      details: mainDiscoveryDetails.take(2).toList(),
    );
    await _mount(tester, f);
    final calls = f.artworks.queries.length;
    await tester.tap(find.byKey(const ValueKey('discover-filter-true')));
    await settleImageWidgets(tester);
    expect(find.text('暂无匹配的动态'), findsOneWidget);
    expect(find.text('已加载内容中没有可展示的 R18 作品'), findsOneWidget);
    expect(find.text('暂无关注动态'), findsNothing);
    expect(find.text('继续加载'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('discover-filter-false')));
    await settleImageWidgets(tester);
    expect(
      find.byKey(const ValueKey('discover-following-empty')),
      findsNothing,
    );
    expect(find.text('已加载 2 个作品'), findsOneWidget);
    expect(f.artworks.queries.length, calls);
  });

  testWidgets('A2 keeps long metadata separate from the five-dot track', (
    tester,
  ) async {
    final f = MainDiscoveryFixture();
    final first = f.spotlights.items.first;
    f.spotlights.items = [
      SpotlightArticle(
        id: first.id,
        title: first.title,
        url: first.url,
        thumbnail: first.thumbnail,
        category: '一段超出设计说明栏宽度的合成分类文字',
        publishedAt: DateTime(2026, 1, 1, 11),
      ),
      ...f.spotlights.items.skip(1),
    ];
    await _mount(tester, f);
    final feature = tester.getRect(
      find.byKey(const ValueKey('discover-feature')),
    );
    final dots = tester.getRect(
      find.byKey(const ValueKey('discover-feature-dots')),
    );
    final text = tester.getRect(find.textContaining('合成分类文字 · 11:00'));
    expect(dots.center.dx, 179.5);
    expect(dots.center.dy, closeTo(feature.top + 158, .6));
    expect(dots.left - text.right, greaterThanOrEqualTo(8));
    expect(
      tester.getSize(find.widgetWithText(TextButton, '特辑')).shortestSide,
      greaterThanOrEqualTo(48),
    );
    await tester.drag(find.byType(PageView), const Offset(-330, 0));
    await settleImageWidgets(tester);
    expect(find.text('合成特辑 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-feature-dots')), findsOneWidget);
  });

  testWidgets(
    'a single article without metadata has no empty caption or dots',
    (tester) async {
      final f = MainDiscoveryFixture();
      final article = f.spotlights.items.first;
      f.spotlights.items = [
        SpotlightArticle(
          id: article.id,
          title: article.title,
          url: article.url,
          thumbnail: article.thumbnail,
        ),
      ];
      await _mount(tester, f);
      final feature = tester.getRect(
        find.byKey(const ValueKey('discover-feature')),
      );
      expect(find.byKey(const ValueKey('discover-feature-dots')), findsNothing);
      expect(
        tester.getRect(find.text(article.title)).bottom,
        closeTo(feature.bottom - 14, .5),
      );
    },
  );

  testWidgets(
    'failed feature leaves following visible and retries only feature',
    (tester) async {
      final f = MainDiscoveryFixture()..spotlights.fail = true;
      await _mount(tester, f);
      expect(find.text('特辑加载失败'), findsOneWidget);
      expect(find.text('我关注的'), findsOneWidget);
      final feedCalls = f.artworks.queries.length;
      f.spotlights.fail = false;
      await tester.ensureVisible(find.text('重试特辑'));
      await tester.tap(find.text('重试特辑'));
      await tester.pump();
      await tester.pump();
      final state = f.container.read(
        spotlightFeedProvider(SpotlightCategory.all),
      );
      expect(state.isInitialLoading, isFalse);
      expect(state.isRefreshing, isFalse);
      expect(state.items, hasLength(3));
      await settleImageWidgets(tester);
      expect(find.text('相似却又截然不同'), findsOneWidget);
      expect(f.spotlights.calls, 2);
      expect(f.artworks.queries.length, feedCalls);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed following preserves feature and retries independently', (
    tester,
  ) async {
    final f = MainDiscoveryFixture()..artworks.fail = true;
    await _mount(tester, f);
    expect(find.text('相似却又截然不同'), findsOneWidget);
    expect(find.text('关注动态加载失败'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('discover-following-empty')),
      findsNothing,
    );
    final featureCalls = f.spotlights.calls;
    f.artworks.fail = false;
    await Scrollable.ensureVisible(
      tester.element(find.text('重试关注动态')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试关注动态'));
    await settleImageWidgets(tester);
    expect(find.text('夜行电车'), findsOneWidget);
    expect(f.spotlights.calls, featureCalls);
    expect(f.artworks.queries.last, isA<FollowingFeedQuery>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('discovery supports narrow screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(tester, MainDiscoveryFixture(), keepViewport: true);
    await tester.drag(
      find.byKey(const PageStorageKey('discover-scroll')),
      const Offset(0, -350),
    );
    await settleImageWidgets(tester);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(
  WidgetTester tester,
  MainDiscoveryFixture f, {
  bool keepViewport = false,
}) async {
  if (!keepViewport) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  addTearDown(f.dispose);
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  f.go('/discover');
  await settleImageWidgets(tester);
}

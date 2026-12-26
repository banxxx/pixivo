import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/image_loading.dart';
import '../../../support/main_discovery_fakes.dart';
import '../../../support/rankings_fakes.dart';

void main() {
  testWidgets('A1, A2, C1 and C2 preserve layout targets and touch bounds', (
    tester,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await tester.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
        'MaterialIcons': 'E:/Flutter/flutter_windows_3.50.1-stable/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final bytes = await File(font.value).readAsBytes();
        await (FontLoader(
          font.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);

    final geometry = <String, Object>{};
    final outputDirectory = Directory(
      '../artifacts/ui-implementation/home-discovery-ranking-refinements-app',
    );
    await tester.runAsync(() => outputDirectory.create(recursive: true));
    GlobalKey boundary = GlobalKey();
    MainDiscoveryFixture? main;

    Future<void> unmount() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      main?.container.dispose();
      main = null;
    }

    addTearDown(unmount);

    Future<void> mountMain(String route) async {
      await unmount();
      main = MainDiscoveryFixture();
      boundary = GlobalKey();
      await tester.pumpWidget(main!.app(captureKey: boundary));
      await settleImageWidgets(tester);
      main!.go(route);
      await settleImageWidgets(tester);
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/textures/frost-noise.png'),
          boundary.currentContext!,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name, Map<String, (Finder, Rect)> specs) async {
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull, reason: name);
      final measured = <String, Object>{};
      for (final entry in specs.entries) {
        final actual = tester.getRect(entry.value.$1);
        final expected = entry.value.$2;
        measured[entry.key] = {
          'actual': [actual.left, actual.top, actual.width, actual.height],
          'regressionTarget': [
            expected.left,
            expected.top,
            expected.width,
            expected.height,
          ],
        };
        expect(
          actual.left,
          closeTo(expected.left, .55),
          reason: '$name ${entry.key}',
        );
        expect(
          actual.top,
          closeTo(expected.top, .55),
          reason: '$name ${entry.key}',
        );
        expect(
          actual.width,
          closeTo(expected.width, .55),
          reason: '$name ${entry.key}',
        );
        expect(
          actual.height,
          closeTo(expected.height, .55),
          reason: '$name ${entry.key}',
        );
      }
      geometry[name] = measured;
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${outputDirectory.path}/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await mountMain('/home');
    await capture('A1', {
      'header': (
        find.byKey(const ValueKey('home-header')),
        const Rect.fromLTWH(0, 44, 390, 48),
      ),
      'trends': (
        find.byKey(const ValueKey('home-trending')),
        const Rect.fromLTWH(0, 92, 390, 33),
      ),
      'first-image': (
        find.byType(ArtworkImage).first,
        const Rect.fromLTWH(16, 133, 173, 240),
      ),
    });

    await mountMain('/discover');
    await capture('A2', {
      'header': (
        find.byKey(const ValueKey('discover-header')),
        const Rect.fromLTWH(0, 44, 390, 94),
      ),
      'feature': (
        find.byKey(const ValueKey('discover-feature')),
        const Rect.fromLTWH(16, 146, 358, 180),
      ),
      'shortcuts': (
        find.byKey(const ValueKey('discover-shortcuts')),
        const Rect.fromLTWH(0, 342, 390, 80),
      ),
      'following-header': (
        find.byKey(const ValueKey('discover-following-header')),
        const Rect.fromLTWH(0, 422, 390, 60),
      ),
    });
    final feature = tester.getRect(
      find.byKey(const ValueKey('discover-feature')),
    );
    final dots = tester.getRect(
      find.byKey(const ValueKey('discover-feature-dots')),
    );
    expect(dots.center.dx, closeTo(179.5, 1));
    expect(dots.center.dy, closeTo(feature.top + 158, .6));
    geometry['A2-indicator'] = {
      'actual': [dots.left, dots.top, dots.width, dots.height],
      'targetCenter': [179.5, feature.top + 158],
    };
    await tester.drag(find.byType(PageView), const Offset(-330, 0));
    await settleImageWidgets(tester);
    expect(find.text('合成特辑 2'), findsOneWidget);

    await unmount();
    DateTime boardClock() => DateTime.utc(2026, 12, 3, 3);
    final rankings = RankingsFixture(clock: boardClock);
    addTearDown(rankings.dispose);
    // Use the board's image order and sample counts only in this layout test.
    const order = [0, 2, 1, 4, 3, 5];
    const counts = [24000, 19000, 16000, 12000, 9804, 8621];
    const tags = ['夜景', '奇幻', '少女', '日常', '肖像', '双胞胎'];
    final items = <Artwork>[];
    for (final (index, source) in order.indexed) {
      final sample = mainDiscoveryDetails[source].artwork;
      items.add(
        Artwork(
          id: sample.id,
          title: sample.title,
          artist: sample.artist,
          images: sample.images,
          kind: index == 5 ? ArtworkKind.manga : ArtworkKind.illustration,
          isBookmarked: false,
          bookmarkCount: counts[index],
          tags: [ArtworkTag(name: tags[index])],
        ),
      );
    }
    rankings.artworks.onRanking = (_, _, _) async => PageResult(items: items);
    boundary = GlobalKey();
    rankings.go('/home');
    await tester.pumpWidget(rankings.app(captureKey: boundary));
    await settleImageWidgets(tester);
    rankings.container.read(appRouterProvider).push('/rankings');
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('ranking-date')));
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('ranking-day-2026-12-02')));
    await tester.tap(find.byKey(const ValueKey('ranking-date-apply')));
    await settleImageWidgets(tester);
    await capture('C1', {
      'header': (
        find.byKey(const ValueKey('ranking-header')),
        const Rect.fromLTWH(0, 44, 390, 52),
      ),
      'tabs': (
        find.byKey(const ValueKey('ranking-tabs')),
        const Rect.fromLTWH(0, 87, 390, 48),
      ),
      'date-row': (
        find.byKey(const ValueKey('ranking-date-row')),
        const Rect.fromLTWH(0, 135, 390, 48),
      ),
      'underline': (
        find.byKey(const ValueKey('ranking-underline-0')),
        const Rect.fromLTWH(20.5, 128.5, 18, 2),
      ),
      'date-pill': (
        find.byKey(const ValueKey('ranking-date-pill')),
        const Rect.fromLTWH(16, 140, 147, 33),
      ),
      'second-thumb': (
        find.byKey(const ValueKey('ranking-thumb-synthetic-main-2')),
        const Rect.fromLTWH(55, 284, 64, 64),
      ),
      'featured': (
        find.byKey(const ValueKey('ranking-row-synthetic-main-0')),
        const Rect.fromLTWH(16, 183, 358, 88),
      ),
      'badge': (
        find.byKey(const ValueKey('ranking-first-synthetic-main-0')),
        const Rect.fromLTWH(28, 193, 44, 20),
      ),
      'second-row': (
        find.byKey(const ValueKey('ranking-row-synthetic-main-2')),
        const Rect.fromLTWH(16, 272, 358, 88),
      ),
    });
    expect(find.text('9,804'), findsOneWidget);
    expect(find.text('# 双胞胎 · 漫画'), findsOneWidget);
    expect(find.text('2026年12月2日'), findsOneWidget);
    expect(find.text('回到最新'), findsNothing);
    await tester.tap(find.text('数据来自 Pixiv'));
    await tester.pumpAndSettle();
    expect(find.textContaining('按返回顺序展示'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('ranking-date'))).shortestSide,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey('ranking-artist-synthetic-main-0')),
          )
          .height,
      48,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('bookmark-synthetic-main-0')))
          .shortestSide,
      48,
    );

    Future<void> captureCalendar(String name, {bool dark = false}) async {
      Finder control(String key) => find.byKey(ValueKey(key));
      await tester.tap(control('ranking-date'));
      await capture(name, {
        'sheet': (
          control('ranking-date-sheet'),
          const Rect.fromLTWH(0, 340, 390, 504),
        ),
        'close': (
          control('sheet-close-visual'),
          const Rect.fromLTWH(332, 368, 36, 36),
        ),
        'previous': (
          control('ranking-prev-month'),
          const Rect.fromLTWH(10, 410, 48, 48),
        ),
        'next': (
          control('ranking-next-month'),
          const Rect.fromLTWH(332, 410, 48, 48),
        ),
        'day-hit': (
          control('ranking-day-2026-12-02'),
          const Rect.fromLTWH(117, 486, 52, 48),
        ),
        'selected': (
          control('ranking-selected-day'),
          const Rect.fromLTWH(120, 488, 46, 44),
        ),
        'today': (
          control('ranking-today-dot'),
          const Rect.fromLTWH(193, 517, 4, 4),
        ),
        'note': (
          control('ranking-calendar-note'),
          const Rect.fromLTWH(16, 728, 358, 20),
        ),
        'cancel': (
          control('ranking-date-cancel'),
          const Rect.fromLTWH(16, 762, 92, 48),
        ),
        'apply': (
          control('ranking-date-apply'),
          const Rect.fromLTWH(118, 762, 256, 48),
        ),
      });
      final tile =
          tester
                  .widget<DecoratedBox>(control('ranking-selected-day'))
                  .decoration
              as BoxDecoration;
      expect(
        tile.color,
        dark ? const Color(0xFF2F68F5) : const Color(0xFF17181A),
      );
      expect(tile.borderRadius, BorderRadius.circular(10));
      expect(find.text('仅可选择今天及之前的日期'), findsOneWidget);
      expect(tester.getCenter(find.text('2026年12月')).dx, closeTo(195, .55));
      expect(
        tester.widget<InkWell>(control('ranking-day-2026-12-04')).onTap,
        isNull,
      );
    }

    await captureCalendar('C2');
    for (final dark in [false, true]) {
      await unmount();
      final demo = RankingsFixture(useDemoCatalogue: true, clock: boardClock);
      addTearDown(demo.dispose);
      if (dark) {
        demo.preferences.value = const AppPreferences(
          appearance: AppAppearance.dark,
        );
      }
      boundary = GlobalKey();
      demo.go('/discover');
      await tester.pumpWidget(demo.app(captureKey: boundary));
      await settleImageWidgets(tester);
      await tester.tap(find.text('排行榜'));
      await settleImageWidgets(tester);
      expect(find.text('2026年12月2日'), findsOneWidget);
      // The sample catalogue starts with the first artwork bookmarked.
      expect(find.text('1,981'), findsOneWidget);
      final badge = tester.widget<Container>(
        find.byKey(const ValueKey('ranking-first-night')),
      );
      expect(
        (badge.decoration! as BoxDecoration).color,
        dark ? const Color(0xFF2F68F5) : const Color(0xFF2F6BFF),
      );
      expect(find.text('演示榜单 · 名次和日期均为示例'), findsOneWidget);
      await capture(dark ? 'C1-demo-dark' : 'C1-demo', {
        'first': (
          find.byKey(const ValueKey('ranking-row-night')),
          const Rect.fromLTWH(16, 183, 358, 88),
        ),
        'second': (
          find.byKey(const ValueKey('ranking-row-lace')),
          const Rect.fromLTWH(16, 272, 358, 88),
        ),
      });
      await captureCalendar(dark ? 'C2-demo-dark' : 'C2-demo', dark: dark);
    }
    await unmount();
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/home-discovery-ranking-refinements-geometry.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(geometry)),
    );
  });
}

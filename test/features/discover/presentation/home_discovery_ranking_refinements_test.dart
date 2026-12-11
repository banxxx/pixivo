import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';

import '../../../support/image_loading.dart';
import '../../../support/main_discovery_fakes.dart';

void main() {
  testWidgets('A1, A2 and C1 preserve layout targets and touch bounds', (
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

    await mountMain('/home');
    main!.container.read(appRouterProvider).push('/rankings');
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
        const Rect.fromLTWH(0, 96, 390, 48),
      ),
      'date-row': (
        find.byKey(const ValueKey('ranking-date-row')),
        const Rect.fromLTWH(0, 144, 390, 48),
      ),
      'featured': (
        find.byKey(const ValueKey('ranking-row-synthetic-main-0')),
        const Rect.fromLTWH(16, 192, 358, 97),
      ),
      'badge': (
        find.byKey(const ValueKey('ranking-first-synthetic-main-0')),
        const Rect.fromLTWH(28, 192, 44, 20),
      ),
      'second-row': (
        find.byKey(const ValueKey('ranking-row-synthetic-main-1')),
        const Rect.fromLTWH(16, 290, 358, 88),
      ),
    });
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

    await unmount();
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/home-discovery-ranking-refinements-geometry.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(geometry)),
    );
  });
}

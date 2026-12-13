import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../../support/download_management_fakes.dart';

void main() {
  testWidgets('capture selected failure summary at standard and large sizes', (
    tester,
  ) async {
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

    final boundaryKey = GlobalKey();
    final captures = <String>[];

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/download-failure-summary-app-$name.png',
          ).writeAsBytes(data!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
      captures.add(name);
    }

    Future<void> reveal(Finder target) async {
      final scrollable = find.byType(CustomScrollView).last;
      for (var i = 0; i < 12 && target.evaluate().isNotEmpty; i++) {
        final rect = tester.getRect(target);
        if (rect.top >= 0 && rect.bottom <= tester.view.physicalSize.height) {
          return;
        }
        final delta = rect.bottom > tester.view.physicalSize.height
            ? const Offset(0, -120)
            : const Offset(0, 120);
        await tester.drag(scrollable, delta);
        await tester.pumpAndSettle();
      }
      expect(target, findsOneWidget);
      final rect = tester.getRect(target);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(tester.view.physicalSize.height));
    }

    Future<ManagementFixture> mount({required bool large}) async {
      tester.view.physicalSize = large
          ? const Size(320, 640)
          : const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
      final fixture = ManagementFixture()
        ..seed([
          managementJob(
            'render-summary',
            DownloadPageStatus.failed,
            pages: 8,
            title: '合成失败详情预览',
          ),
        ]);
      await fixture.mount(tester, dark: large, captureKey: boundaryKey);
      await tester.ensureVisible(
        find.byKey(const ValueKey('downloads-tab-failed')),
      );
      await tester.tap(find.byKey(const ValueKey('downloads-tab-failed')));
      await tester.pumpAndSettle();
      final selectedJob = find.byKey(
        const ValueKey('download-failures-render-summary'),
      );
      await reveal(selectedJob);
      expect(selectedJob, findsOneWidget);
      await tester.tap(selectedJob);
      await tester.pumpAndSettle();
      final summaryCard = find.byKey(
        const ValueKey('download-failure-detail-card-render-summary'),
      );
      expect(summaryCard, findsOneWidget);
      await reveal(summaryCard);
      expect(summaryCard, findsOneWidget);
      return fixture;
    }

    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    var fixture = await mount(large: false);
    await capture('390x844-light');
    await fixture.dispose(tester);

    fixture = await mount(large: true);
    await capture('320x640-dark-large');
    await fixture.dispose(tester);

    await tester.runAsync(() async {
      await File(
        '../artifacts/ui-implementation/download-failure-summary-render-states.json',
      ).writeAsString('[${captures.map((name) => '"$name"').join(',')}]');
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../../support/download_confirmation_harness.dart';
import '../../../support/download_management_fakes.dart';
import '../../../support/image_loading.dart';

Future<void> loadFonts(WidgetTester t) async {
  final shadows = debugDisableShadows;
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = shadows);
  await t.runAsync(() async {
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
}

class Capture {
  Capture(this.h, this.t);
  final DownloadConfirmationHarness h;
  final WidgetTester t;
  final states = <Map<String, Object?>>[];
  Future<void> save(String name) async {
    await settleImageWidgets(t);
    expect(t.takeException(), isNull, reason: name);
    final rectangles = <String, List<double>>{};
    for (final key in [
      'downloads-edit-actions',
      'downloads-export-selected',
      'downloads-delete-selected',
      'download-dialog-confirm',
      'download-dialog-cancel',
      'downloads-export-result',
      'downloads-retry-cache',
      'downloads-empty-discover',
      'downloads-empty-settings',
    ]) {
      final f = h.key(key);
      if (f.evaluate().isEmpty) continue;
      final r = t.getRect(f);
      rectangles[key] = [r.left, r.top, r.width, r.height];
    }
    final surface = find.byType(AppFrostedModalSurface);
    if (surface.evaluate().isNotEmpty) {
      final r = t.getRect(surface.last);
      rectangles['modal-surface'] = [r.left, r.top, r.width, r.height];
    }
    states.add({
      'name': name,
      'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
      'rectangles': rectangles,
    });
    await t.runAsync(() async {
      final img =
          await (h.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      try {
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../artifacts/ui-implementation/download-confirmation-isolation-$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
      } finally {
        img.dispose();
      }
    });
  }

  Future<void> finish(String variant) => t.runAsync(
    () => File(
      '../artifacts/ui-implementation/download-confirmation-isolation-render-$variant.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
  );
}

void main() {
  testWidgets(
    'capture empty download actions after final deletion and rotation',
    (t) async {
      await loadFonts(t);
      final h = DownloadConfirmationHarness();
      await h.start(
        t,
        large: true,
        jobs: [managementJob('a', DownloadPageStatus.completed, pages: 1)],
      );
      await h.select(t);
      t.view.physicalSize = const Size(844, 390);
      await t.pumpAndSettle();
      await h.tap(t, h.key('downloads-delete-selected'));
      await h.accept(t);
      expect(h.store.jobs, isEmpty);
      final c = Capture(h, t);
      for (final viewport in [const Size(844, 390), const Size(320, 568)]) {
        t.view.physicalSize = viewport;
        await t.pumpAndSettle();
        for (final key in [
          'downloads-empty-discover',
          'downloads-empty-settings',
        ]) {
          await t.ensureVisible(h.key(key));
          await settleImageWidgets(t);
          expect(h.key(key).hitTestable(), findsOneWidget);
          expect(t.takeException(), isNull);
        }
        await c.save(
          viewport.width > viewport.height
              ? 'empty-landscape-large'
              : 'empty-dark-large',
        );
      }
      await h.tap(t, h.key('downloads-empty-settings'));
      expect(h.key('downloads-settings-sheet'), findsOneWidget);
      await c.finish('empty-recovery');
    },
  );
  testWidgets('capture standard selection confirmations and partial outcomes', (
    t,
  ) async {
    await loadFonts(t);
    final h = DownloadConfirmationHarness();
    await h.start(
      t,
      jobs: [
        managementJob(
          'a',
          DownloadPageStatus.completed,
          pages: 1,
          title: '蓝调肖像',
        ),
        managementJob(
          'b',
          DownloadPageStatus.completed,
          pages: 1,
          title: '窗边的午后',
          image: 1,
        ),
        managementJob(
          'c',
          DownloadPageStatus.completed,
          pages: 1,
          title: '夜行电车',
          image: 2,
        ),
        managementJob('failed', DownloadPageStatus.failed, pages: 1),
      ],
    );
    await t.runAsync(
      () => precacheImage(
        const AssetImage('assets/textures/frost-noise.png'),
        h.boundary.currentContext!,
      ),
    );
    final c = Capture(h, t);
    await h.select(t);
    await h.tap(t, find.text('全选'));
    await c.save('edit');
    await h.tap(t, h.key('downloads-delete-selected'));
    await c.save('delete-confirm');
    await h.tap(t, h.key('download-dialog-cancel'));
    await h.tap(t, h.key('downloads-export-selected'));
    await c.save('export-confirm');
    h.media.failures.add('b');
    await h.accept(t);
    await c.save('export-partial');
    h.media.failures.clear();
    await h.tap(t, h.key('downloads-export-selected'));
    await h.accept(t);
    await c.save('export-success');
    await h.tap(t, find.text('清理'));
    await h.tap(t, h.key('cleanup-images'));
    await h.tap(t, h.key('cleanup-confirm'));
    await c.save('cleanup-confirm');
    await h.accept(t);
    expect(h.store.jobs.keys, containsAll(['a', 'b', 'c']));
    expect(h.cache.clears, 1);
    await c.finish('standard');
  });
  testWidgets('capture narrow dark confirmations and export feedback', (
    t,
  ) async {
    await loadFonts(t);
    final h = DownloadConfirmationHarness();
    await h.start(t, large: true);
    await t.runAsync(
      () => precacheImage(
        const AssetImage('assets/textures/frost-noise.png'),
        h.boundary.currentContext!,
      ),
    );
    final c = Capture(h, t);
    await h.select(t);
    await h.tap(t, h.key('downloads-export-selected'));
    await t.ensureVisible(h.key('download-dialog-confirm'));
    await t.pumpAndSettle();
    expect(h.key('download-dialog-confirm').hitTestable(), findsOneWidget);
    await c.save('export-dark-large');
    h.media.failures.add('a');
    await h.accept(t);
    await t.ensureVisible(h.key('downloads-export-result'));
    await c.save('result-dark-large');
    await h.tap(t, h.key('downloads-delete-selected'));
    await t.ensureVisible(h.key('download-dialog-confirm'));
    await t.pumpAndSettle();
    expect(h.key('download-dialog-confirm').hitTestable(), findsOneWidget);
    await c.save('delete-dark-large');
    await c.finish('dark-large');
  });
}

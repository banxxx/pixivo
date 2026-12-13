import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../support/image_loading.dart';
import '../../support/storage_download_harness.dart';

void main() {
  testWidgets(
    'capture storage categories stage failures and narrow dark feedback',
    (t) async {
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
      final h = StorageDownloadHarness();
      await h.mount(t);
      h.viewport(t, tall: true);
      await t.pumpAndSettle();
      await t.runAsync(
        () => precacheImage(
          const AssetImage('assets/textures/frost-noise.png'),
          h.boundary.currentContext!,
        ),
      );
      final states = <Map<String, Object?>>[];
      Future<void> capture(String name) async {
        const selected = String.fromEnvironment('PIXIVO_RENDER_STATES');
        await settleImageWidgets(t);
        expect(t.takeException(), isNull, reason: name);
        final rectangles = <String, List<double>>{};
        for (final key in [
          'storage-quality',
          'storage-clean-downloads',
          'downloads-cleanup-sheet',
          'cleanup-completed',
          'cleanup-failed',
          'cleanup-images',
          'cleanup-confirm',
          'storage-download-confirmation',
          'storage-download-confirm',
          'storage-download-failure',
          'storage-cache-failure',
          'storage-save-error',
        ]) {
          final f = h.key(key);
          if (f.evaluate().isEmpty) continue;
          final r = t.getRect(f);
          rectangles[key] = [r.left, r.top, r.width, r.height];
        }
        states.add({
          'name': name,
          'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
          'rectangles': rectangles,
        });
        if (selected.isNotEmpty && !selected.split(',').contains(name)) return;
        await t.runAsync(() async {
          final img =
              await (h.boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1);
          try {
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '../artifacts/ui-implementation/storage-download-flow-$name.png',
            ).writeAsBytes(data!.buffer.asUint8List());
          } finally {
            img.dispose();
          }
        });
      }

      await capture('original');
      h.quality(t)(DownloadQuality.large);
      await settleImageWidgets(t);
      await capture('large-quality');
      h.viewport(t);
      await t.pumpAndSettle();
      await h.open(t);
      await capture('categories');
      h.initial.files.failures.add('failed');
      h.cache.fail = true;
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      await capture('confirm');
      await h.confirm(t);
      await t.ensureVisible(h.key('storage-cache-failure'));
      await capture('two-failures');
      h.initial.files.failures.clear();
      await h.retry(t, 'storage-download-failure');
      await h.confirm(t);
      await t.ensureVisible(h.key('storage-cache-failure'));
      await capture('cache-retry');
      await h.retry(t, 'storage-cache-failure');
      await h.confirm(t);
      h.dark.value = true;
      h.viewport(t, large: true);
      await t.pumpAndSettle();
      await h.open(t);
      await h.tap(t, h.key('cleanup-completed'));
      await t.ensureVisible(h.key('cleanup-confirm'));
      await capture('categories-dark-large');
      expect(h.key('cleanup-confirm').hitTestable(), findsOneWidget);
      await h.select(t);
      await t.ensureVisible(h.key('storage-download-confirm'));
      await capture('confirm-dark-large');
      expect(h.key('storage-download-confirm').hitTestable(), findsOneWidget);
      await h.tap(t, find.text('取消'));
      h.initial.store.failWrite = true;
      h.quality(t)(DownloadQuality.medium);
      await settleImageWidgets(t);
      final last = find.widgetWithText(TextButton, '清除离线快照');
      await t.ensureVisible(last);
      await t.pumpAndSettle();
      expect(
        t.getRect(last).bottom,
        lessThan(t.getRect(h.key('storage-save-error')).top),
      );
      await capture('save-error-dark-large');
      await t.runAsync(
        () => File(
          '../artifacts/ui-implementation/storage-download-flow-render-states.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
      );
    },
  );
}

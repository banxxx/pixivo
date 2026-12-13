import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/cache_flow_harness.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets(
    'capture cache stages metadata confirmation and narrow dark states',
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
      final h = CacheFlowHarness();
      await h.mount(t, storagePage: true);
      await t.runAsync(
        () => precacheImage(
          const AssetImage('assets/textures/frost-noise.png'),
          h.boundary.currentContext!,
        ),
      );
      final states = <Map<String, Object?>>[];
      Future<void> capture(String name) async {
        await settleImageWidgets(t);
        expect(t.takeException(), isNull, reason: name);
        final rects = <String, List<double>>{};
        for (final key in [
          'storage-cache',
          'cache-dialog',
          'cache-icon',
          'cache-body',
          'cache-history-option',
          'cache-status',
          'cache-actions',
          'cache-confirm',
          'cache-cancel',
          'clear-snapshots',
          'snapshot-confirm',
        ]) {
          final f = find.byKey(ValueKey(key));
          if (f.evaluate().isEmpty) continue;
          final r = t.getRect(f);
          rects[key] = [r.left, r.top, r.width, r.height];
        }
        states.add({
          'name': name,
          'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
          'rectangles': rects,
        });
        await t.runAsync(() async {
          final image =
              await (h.boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1);
          try {
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '../artifacts/ui-implementation/cache-flow-isolation-$name.png',
            ).writeAsBytes(data!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }

      await t.ensureVisible(find.byKey(const ValueKey('storage-cache')));
      await capture('storage-entry');
      await h.tap(t, find.byKey(const ValueKey('storage-cache')));
      await capture('cache-default');
      await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
      h.history.fail = true;
      await h.tap(t, find.byKey(const ValueKey('cache-confirm')));
      await capture('cache-partial');
      h.history.fail = false;
      await h.tap(t, find.byKey(const ValueKey('cache-confirm')));
      await capture('cache-success');
      await h.tap(t, find.byKey(const ValueKey('cache-cancel')));
      await h.tap(t, find.byKey(const ValueKey('storage-cache')));
      h.replaceCache();
      await t.pumpAndSettle();
      await capture('cache-expired');
      await h.tap(t, find.byKey(const ValueKey('cache-cancel')));
      await h.tap(t, find.widgetWithText(TextButton, '清除离线快照'));
      await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
      await capture('metadata-confirm');
      h.history.snapshotFail = true;
      await h.tap(t, find.byKey(const ValueKey('snapshot-confirm')));
      await capture('metadata-failed');
      h.navigator.currentState!.pop();
      await t.pumpAndSettle();
      h.dark.value = true;
      h.viewport(t, large: true);
      await t.pumpAndSettle();
      await h.tap(t, find.byKey(const ValueKey('storage-cache')));
      await t.ensureVisible(find.byKey(const ValueKey('cache-confirm')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cache-confirm')).hitTestable(),
        findsOneWidget,
      );
      await capture('cache-dark-large');
      await h.tap(t, find.byKey(const ValueKey('cache-cancel')));
      await h.tap(t, find.widgetWithText(TextButton, '清除离线快照'));
      await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
      await t.ensureVisible(find.byKey(const ValueKey('snapshot-confirm')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('snapshot-confirm')).hitTestable(),
        findsOneWidget,
      );
      await capture('metadata-dark-large');
      await t.runAsync(
        () => File(
          '../artifacts/ui-implementation/cache-flow-isolation-render-states.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
      );
    },
  );
}

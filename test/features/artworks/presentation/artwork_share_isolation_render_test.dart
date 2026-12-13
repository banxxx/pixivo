import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';
import 'artwork_share_preview_test.dart' show capture;

void main() {
  for (final narrow in [false, true]) {
    final label = narrow ? 'dark-large' : 'standard';
    testWidgets('share isolation representative $label sheet and previews', (
      t,
    ) async {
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
      final f = DetailFixture();
      f.preferences.value = AppPreferences(
        appearance: narrow ? AppAppearance.dark : AppAppearance.light,
      );
      final screen = GlobalKey();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = narrow
          ? const Size(320, 568)
          : const Size(390, 844);
      t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
      t.platformDispatcher.textScaleFactorTestValue = narrow ? 2 : 1;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      const output = '../artifacts/ui-implementation';
      final geometry = <String, List<double>>{};
      void measure(String name) {
        final r = t.getRect(detailKey(name));
        geometry[name] = [r.left, r.top, r.width, r.height];
      }

      Future<void> shot(String name) => capture(
        t,
        screen,
        '$output/artwork-share-isolation-$label-$name.png',
      );
      await f.mount(t, captureKey: screen);
      if (detailKey('share-artwork-100000001').evaluate().isEmpty) {
        await t.scrollUntilVisible(
          detailKey('share-artwork-100000001'),
          350,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await detailTap(t, 'share-artwork-100000001');
      measure('artwork-share-sheet');
      await shot('sheet');
      await t.ensureVisible(detailKey('artwork-share-cancel'));
      await settleViewer(t);
      measure('artwork-share-cancel');
      expect(detailKey('artwork-share-cancel').hitTestable(), findsOneWidget);
      if (narrow) await shot('sheet-actions');
      for (final kind in ['poster', 'qr']) {
        await detailTap(t, 'artwork-share-$kind');
        measure('artwork-share-image-$kind');
        await shot(kind);
        await t.ensureVisible(detailKey('artwork-share-image-send'));
        await settleViewer(t);
        measure('artwork-share-image-send');
        measure('artwork-share-image-copy');
        expect(
          detailKey('artwork-share-image-send').hitTestable(),
          findsOneWidget,
        );
        expect(
          detailKey('artwork-share-image-copy').hitTestable(),
          findsOneWidget,
        );
        expect(
          t
              .widget<FilledButton>(detailKey('artwork-share-image-send'))
              .onPressed,
          isNotNull,
        );
        if (narrow) await shot('$kind-actions');
        await t.ensureVisible(find.byTooltip('关闭').last);
        await settleViewer(t);
        await t.tap(find.byTooltip('关闭').hitTestable().last);
        await settleViewer(t);
        expect(detailKey('artwork-share-sheet'), findsOneWidget);
      }
      await detailTap(t, 'artwork-share-cancel');
      expect(t.takeException(), isNull);
      await t.runAsync(
        () => File('$output/artwork-share-isolation-$label-geometry.json')
            .writeAsString(
              jsonEncode({
                'viewport': narrow ? [320, 568] : [390, 844],
                'textScale': narrow ? 2 : 1,
                'rectangles': geometry,
              }),
            ),
      );
    });
  }
}

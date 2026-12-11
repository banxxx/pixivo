import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/domain/artwork_share_image_actions.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  Future<DetailFixture> mount(
    WidgetTester t, {
    bool broken = false,
    bool narrow = false,
    GlobalKey? captureKey,
  }) async {
    final f = DetailFixture(detail: detailWork(broken: broken));
    f.preferences.value = AppPreferences(
      appearance: narrow ? AppAppearance.dark : AppAppearance.light,
    );
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = narrow ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = narrow ? 2 : 1;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(t, captureKey: captureKey);
    await detailTap(t, 'share-artwork-100000001');
    return f;
  }

  Future<void> send(WidgetTester t, DetailFixture f, int count) async {
    await t.ensureVisible(detailKey('artwork-share-image-send'));
    await settleViewer(t);
    await t.tap(detailKey('artwork-share-image-send'));
    await t.pump();
    final reached = await t.runAsync(() async {
      for (var i = 0; i < 100; i++) {
        if (f.imageShares.requests.length >= count) return true;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      return false;
    });
    expect(reached, isTrue);
    await settleViewer(t);
  }

  testWidgets(
    'image share failure and copy failure stay visible and retryable',
    (t) async {
      final f = await mount(t);
      await detailTap(t, 'artwork-share-qr');
      f.imageShares.result = ArtworkImageShareResult.unavailable;
      await send(t, f, 1);
      expect(find.text('操作未完成，请重试'), findsOneWidget);
      expect(
        t.widget<FilledButton>(detailKey('artwork-share-image-send')).onPressed,
        isNotNull,
      );
      f.imageShares.result = ArtworkImageShareResult.dismissed;
      await send(t, f, 2);
      expect(detailKey('artwork-share-image-feedback'), findsNothing);
      f.links.fails = true;
      await detailTap(t, 'artwork-share-image-copy');
      expect(find.text('操作未完成，请重试'), findsOneWidget);
      f.links.fails = false;
      await detailTap(t, 'artwork-share-image-copy');
      expect(detailKey('artwork-share-image-qr'), findsNothing);
      expect(f.links.copied, ['100000001', '100000001']);
      expect(find.text('已复制作品链接'), findsOneWidget);
    },
  );

  testWidgets(
    'missing cover keeps poster share disabled while QR remains usable',
    (t) async {
      final f = await mount(t, broken: true);
      await detailTap(t, 'artwork-share-poster');
      expect(
        t.widget<FilledButton>(detailKey('artwork-share-image-send')).onPressed,
        isNull,
      );
      expect(f.imageShares.requests, isEmpty);
      await t.tap(find.byTooltip('关闭').hitTestable().last);
      await settleViewer(t);
      await detailTap(t, 'artwork-share-qr');
      await send(t, f, 1);
      expect(f.imageShares.requests.single.bytes.take(8), [
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
      ]);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'image cache replacement dismisses preview and ignores pending share',
    (t) async {
      final f = await mount(t);
      await detailTap(t, 'artwork-share-qr');
      f.imageShares.pending = Completer<ArtworkImageShareResult>();
      await send(t, f, 1);
      expect(
        t.widget<FilledButton>(detailKey('artwork-share-image-send')).onPressed,
        isNull,
      );
      f.activeImages = ViewerImages();
      f.container.invalidate(imageCacheServiceProvider);
      await settleViewer(t);
      expect(detailKey('artwork-share-image-qr'), findsNothing);
      f.imageShares.pending!.complete(ArtworkImageShareResult.unavailable);
      await settleViewer(t);
      expect(find.text('操作未完成，请重试'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('share group representative layouts with real bundled fonts', (
    t,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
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
    final output = Directory(
      '../artifacts/ui-implementation/artwork-share-representative-20261210',
    );
    await t.runAsync(() => output.create(recursive: true));
    final screen = GlobalKey();
    final f = await mount(t, captureKey: screen);
    final rect = t.getRect(detailKey('artwork-share-sheet'));
    await t.runAsync(
      () => File('${output.path}/layout.json').writeAsString(
        jsonEncode({
          'I4': [rect.left, rect.top, rect.width, rect.height],
        }),
      ),
    );
    await capture(t, screen, '${output.path}/I4-share.png');
    await detailTap(t, 'artwork-share-poster');
    await capture(t, screen, '${output.path}/poster-preview.png');
    await send(t, f, 1);
    await t.runAsync(
      () =>
          File('${output.path}/poster.png')
              .writeAsBytes(f.imageShares.requests.last.bytes),
    );
    await t.tap(find.byTooltip('关闭').hitTestable().last);
    await settleViewer(t);
    await detailTap(t, 'artwork-share-qr');
    await capture(t, screen, '${output.path}/qr-preview.png');
    await send(t, f, 2);
    await t.runAsync(
      () =>
          File('${output.path}/qr.png')
              .writeAsBytes(f.imageShares.requests.last.bytes),
    );
    await t.tap(find.byTooltip('关闭').hitTestable().last);
    await settleViewer(t);
    await detailTap(t, 'artwork-share-cancel');
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
    await f.container
        .read(appPreferencesProvider.notifier)
        .update(f.preferences.value);
    await settleViewer(t);
    await detailTap(t, 'share-artwork-100000001');
    await detailTap(t, 'artwork-share-qr');
    await capture(t, screen, '${output.path}/qr-narrow-dark-top.png');
    await t.ensureVisible(detailKey('artwork-share-image-send'));
    await settleViewer(t);
    expect(detailKey('artwork-share-image-send').hitTestable(), findsOneWidget);
    expect(detailKey('artwork-share-image-copy').hitTestable(), findsOneWidget);
    await capture(t, screen, '${output.path}/qr-narrow-dark-actions.png');
    final copyLabel = find.descendant(
      of: detailKey('artwork-share-image-copy'),
      matching: find.text('复制链接'),
    );
    expect(t.getRect(copyLabel).height, lessThanOrEqualTo(48));
    final copyRect = t.getRect(detailKey('artwork-share-image-copy'));
    final shareRect = t.getRect(detailKey('artwork-share-image-send'));
    expect(copyRect.bottom, lessThan(shareRect.top));
    await send(t, f, 3);
    expect(t.takeException(), isNull);
  });
}

Future<void> capture(WidgetTester t, GlobalKey key, String path) async {
  await settleViewer(t);
  expect(t.takeException(), isNull);
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

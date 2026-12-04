import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../support/image_loading.dart';

void main() {
  testWidgets('missing resources retain their layout without a useless retry', (
    tester,
  ) async {
    await _mount(tester, uri: null);
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(find.byTooltip('重试图片'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unsupported resources never construct an image loader', (
    tester,
  ) async {
    for (final uri in [
      Uri.parse('file:///private/synthetic.png'),
      Uri.parse('http://images.example.invalid/synthetic.png'),
      Uri.parse('asset://other/assets/demo/synthetic.png'),
    ]) {
      await _mount(tester, uri: uri);
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('asset decode width uses the viewport and device pixel ratio', (
    tester,
  ) async {
    final bundle = _SyntheticBundle();
    await _mount(
      tester,
      uri: Uri.parse('asset:///assets/demo/synthetic.png'),
      sourceWidth: 800,
      pixelRatio: 2,
      bundle: bundle,
    );
    final provider =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(provider.width, 320);
    expect(provider.allowUpscaling, isFalse);
    expect(tester.widget<Image>(find.byType(Image)).gaplessPlayback, isFalse);
    await waitForRenderedImages(tester);
    await tester.pumpAndSettle();
    expect(find.byTooltip('重试图片'), findsNothing);
    expect(bundle.imageReads, 1);
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
  });

  testWidgets('small source dimensions cap requested decode width', (
    tester,
  ) async {
    final bundle = _SyntheticBundle();
    await _mount(
      tester,
      uri: Uri.parse('asset:///assets/demo/small.png'),
      sourceWidth: 100,
      pixelRatio: 3,
      bundle: bundle,
    );
    final provider =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(provider.width, 100);
    await waitForRenderedImages(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed asset can retry locally without replacing its layout', (
    tester,
  ) async {
    final bundle = _SyntheticBundle()..fail = true;
    await _mount(
      tester,
      uri: Uri.parse('asset:///assets/demo/retry.png'),
      bundle: bundle,
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('重试图片'), findsOneWidget);
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
    bundle.fail = false;
    await tester.tap(find.byTooltip('重试图片'));
    await waitForRenderedImages(tester);
    await tester.pumpAndSettle();
    expect(bundle.imageReads, 2);
    expect(find.byTooltip('重试图片'), findsNothing);
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(
  WidgetTester tester, {
  required Uri? uri,
  int? sourceWidth,
  double pixelRatio = 1,
  AssetBundle? bundle,
}) => tester.pumpWidget(
  ProviderScope(
    child: MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            devicePixelRatio: pixelRatio,
          ),
          child: DefaultAssetBundle(
            bundle: bundle ?? _SyntheticBundle(),
            child: Center(
              child: SizedBox(
                width: 160,
                height: 90,
                child: AppImage(uri: uri, sourceWidth: sourceWidth),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

final class _SyntheticBundle extends CachingAssetBundle {
  bool fail = false;
  int imageReads = 0;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object>{})!;
    }
    imageReads++;
    if (fail) throw StateError('Synthetic image load failure.');
    return ByteData.sublistView(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      ),
    );
  }
}

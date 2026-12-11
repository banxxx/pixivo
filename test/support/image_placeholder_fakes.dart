import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Only in-memory synthetic bytes. No file/network/credential fallback.
class ControlledImageBundle extends CachingAssetBundle {
  final requests = <String, List<Completer<ByteData>>>{};

  @override
  Future<ByteData> load(String key) {
    if (key == 'AssetManifest.bin') {
      return Future.value(
        const StandardMessageCodec().encodeMessage(<String, Object>{})!,
      );
    }
    final request = Completer<ByteData>();
    requests.putIfAbsent(key, () => []).add(request);
    return request.future;
  }

  void succeed(String key) => requests[key]!.last.complete(
    ByteData.sublistView(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      ),
    ),
  );

  void fail(String key) =>
      requests[key]!.last.completeError(StateError('Synthetic decode failure'));
}

Widget imagePlaceholderHost({
  required Widget child,
  AssetBundle? bundle,
  bool reduced = false,
  bool dark = false,
  Size size = const Size(240, 300),
  GlobalKey<NavigatorState>? navigatorKey,
}) => ProviderScope(
  child: MaterialApp(
    navigatorKey: navigatorKey,
    theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
    themeAnimationDuration: Duration.zero,
    builder: (context, home) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: bundle == null
          ? home!
          : DefaultAssetBundle(bundle: bundle, child: home!),
    ),
    home: Scaffold(
      body: Center(
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  ),
);

Future<void> pumpImageCondition(
  WidgetTester tester,
  bool Function() complete,
) async {
  for (var i = 0; i < 120 && !complete(); i++) {
    await tester.pump(const Duration(milliseconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  expect(
    complete(),
    isTrue,
    reason: 'Synthetic operation must finish within the bounded pump',
  );
}

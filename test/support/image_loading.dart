import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settleImageWidgets(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester, allowErrors: true);
  await tester.pumpAndSettle();
}

/// Native image codecs need a real event-loop turn, while WidgetTester's clock
/// normally advances in FakeAsync. Wait for an actual frame before settling UI.
Future<void> waitForRenderedImages(
  WidgetTester tester, {
  bool allowErrors = false,
}) async {
  await tester.pump();
  // Sliver cache areas can contain mounted image placeholders with active
  // tickers even when the finder considers their children offstage.
  final images = find.byType(Image, skipOffstage: false).evaluate().toList();
  await tester.runAsync(() async {
    await Future.wait([
      for (final element in images)
        _waitForImage(
          (element.widget as Image).image,
          createLocalImageConfiguration(element),
          allowErrors: allowErrors,
        ),
    ]);
  });
  await tester.pump();
}

Future<void> waitForImageProvider(
  WidgetTester tester,
  ImageProvider provider,
  BuildContext context, {
  bool allowErrors = false,
}) async {
  final configuration = createLocalImageConfiguration(context);
  var finished = false;
  Object? failure;
  StackTrace? failureTrace;
  final stream = provider.resolve(configuration);
  final listener = ImageStreamListener(
    (image, _) {
      image.dispose();
      finished = true;
    },
    onError: (Object error, StackTrace? trace) {
      failure = error;
      failureTrace = trace;
      finished = true;
    },
  );
  stream.addListener(listener);
  try {
    // A FileImage may already be waiting on a file Future created in FakeAsync.
    // Advance both clocks until its existing stream has produced a frame.
    for (var attempt = 0; attempt < 300 && !finished; attempt++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    if (!finished) throw TimeoutException('Image did not produce a frame.');
    if (failure != null && !allowErrors) {
      Error.throwWithStackTrace(failure!, failureTrace ?? StackTrace.current);
    }
  } finally {
    stream.removeListener(listener);
  }
  await tester.pump();
}

Future<void> _waitForImage(
  ImageProvider provider,
  ImageConfiguration configuration, {
  required bool allowErrors,
}) async {
  final loaded = Completer<void>();
  final stream = provider.resolve(configuration);
  final listener = ImageStreamListener(
    (image, synchronousCall) {
      image.dispose();
      if (!loaded.isCompleted) loaded.complete();
    },
    onError: (Object error, StackTrace? stackTrace) {
      if (loaded.isCompleted) return;
      if (allowErrors) {
        loaded.complete();
      } else {
        loaded.completeError(error, stackTrace);
      }
    },
  );
  stream.addListener(listener);
  try {
    await loaded.future.timeout(const Duration(seconds: 10));
  } finally {
    stream.removeListener(listener);
  }
}

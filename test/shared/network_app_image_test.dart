import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/shared/widgets/app_image.dart';
import 'package:pixivo/shared/widgets/app_image_placeholder.dart';

import '../support/memory_image_cache.dart';

void main() {
  final uri = Uri.parse('https://images.example.invalid/synthetic.png');

  testWidgets('a corrupt cached image retries into a decoded frame locally', (
    tester,
  ) async {
    final adapter = _SyntheticAdapter()..respond = () => _response([1, 2, 3]);
    final metadata = MemoryImageCacheRepository();
    late ImageCacheService service;
    await tester.runAsync(() async {
      service = _service(adapter, metadata, epoch: 1);
      await service.prefetch(uri).timeout(const Duration(seconds: 3));
    });
    final container = ProviderContainer(
      overrides: [imageCacheServiceProvider.overrideWithValue(service)],
    );
    addTearDown(() async {
      container.dispose();
      await _pumpFuture(tester, service.dispose());
      await tester.pump(const Duration(seconds: 11));
    });

    expect(adapter.requests, hasLength(1));
    expect(metadata.objects, hasLength(1));
    await _mount(tester, container, uri);
    await _pumpUntil(
      tester,
      () => find.byTooltip('重试图片').evaluate().isNotEmpty,
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('重试图片'), findsOneWidget);
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
    expect(adapter.requests, hasLength(1));

    adapter.respond = () => _response(_pngBytes());
    await tester.tap(find.byTooltip('重试图片'));
    await _pumpUntil(
      tester,
      () => tester
          .widgetList<RawImage>(find.byType(RawImage))
          .any((image) => image.image != null),
    );
    await tester.pumpAndSettle();

    final rendered = tester.widget<RawImage>(find.byType(RawImage));
    expect(rendered.image?.width, 1);
    expect(rendered.image?.height, 1);
    expect(find.byTooltip('重试图片'), findsNothing);
    expect(adapter.requests, hasLength(2));
    expect(metadata.objects, hasLength(1));
    expect(tester.getSize(find.byType(AppImage)), const Size(160, 90));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a new account image replaces pending work and rejects its late result',
    (tester) async {
      final oldResponse = Completer<ResponseBody>();
      final oldAdapter = _SyntheticAdapter()
        ..respond = () => oldResponse.future;
      final oldMetadata = MemoryImageCacheRepository();
      final oldService = _service(oldAdapter, oldMetadata, epoch: 1);
      final newAdapter = _SyntheticAdapter()
        ..respond = () => _response(_pngBytes());
      final newMetadata = MemoryImageCacheRepository();
      final newService = _service(newAdapter, newMetadata, epoch: 2);
      final container = ProviderContainer(
        overrides: [imageCacheServiceProvider.overrideWithValue(oldService)],
      );
      addTearDown(() async {
        container.dispose();
        await _pumpFuture(
          tester,
          Future.wait([oldService.dispose(), newService.dispose()]),
        );
        // CacheStore schedules a one-shot maintenance pass after its first read.
        await tester.pump(const Duration(seconds: 11));
      });

      await _mount(tester, container, uri);
      await _pumpUntil(tester, () => oldAdapter.requests.isNotEmpty);
      final oldImageKey = tester.widget<Image>(find.byType(Image)).key;
      expect(find.byType(AppImagePlaceholder), findsOneWidget);
      expect(oldAdapter.requests, hasLength(1));

      container.updateOverrides([
        imageCacheServiceProvider.overrideWithValue(newService),
      ]);
      await tester.pump();
      final newImageKey = tester.widget<Image>(find.byType(Image)).key;
      expect(newImageKey, isNot(oldImageKey));
      await _pumpFuture(tester, oldService.dispose());
      await _pumpUntil(
        tester,
        () => tester
            .widgetList<RawImage>(find.byType(RawImage))
            .any((image) => image.image != null),
      );
      await tester.pumpAndSettle();
      final currentImage = tester.widget<RawImage>(find.byType(RawImage)).image;
      expect(currentImage?.width, 1);
      expect(currentImage?.height, 1);
      expect(newAdapter.requests, hasLength(1));

      oldResponse.complete(_response([255, 0, 255]));
      await _pumpFuture(tester, oldResponse.future);
      await tester.pump();
      expect(tester.widget<Image>(find.byType(Image)).key, newImageKey);
      expect(
        tester.widget<RawImage>(find.byType(RawImage)).image,
        same(currentImage),
      );
      expect(find.byTooltip('重试图片'), findsNothing);
      expect(oldMetadata.objects, isEmpty);
      expect(newMetadata.objects, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _mount(
  WidgetTester tester,
  ProviderContainer container,
  Uri uri,
) => tester.pumpWidget(
  UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 160,
            height: 90,
            child: AppImage(uri: uri, sourceWidth: 800),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _pumpUntil(WidgetTester tester, bool Function() complete) async {
  for (var frame = 0; frame < 180 && !complete(); frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  expect(
    complete(),
    isTrue,
    reason: 'Synthetic image operation did not finish.',
  );
}

Future<void> _pumpFuture(WidgetTester tester, Future<Object?> future) async {
  var completed = false;
  Object? failure;
  future.then(
    (_) => completed = true,
    onError: (Object error) {
      failure = error;
      completed = true;
    },
  );
  await _pumpUntil(tester, () => completed);
  if (failure != null) throw failure!;
}

ImageCacheService _service(
  _SyntheticAdapter adapter,
  MemoryImageCacheRepository metadata, {
  required int epoch,
}) => ImageCacheService(
  accountScope: 'synthetic-account',
  accountEpoch: epoch,
  repository: metadata,
  fileSystem: MemoryImageFileSystem(),
  fileService: PixivImageFileService(
    allowedHosts: {'images.example.invalid'},
    adapter: adapter,
  ),
);

Uint8List _pngBytes() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

ResponseBody _response(List<int> bytes) => ResponseBody.fromBytes(
  bytes,
  200,
  headers: {
    'content-type': ['image/png'],
    'content-length': ['${bytes.length}'],
    'cache-control': ['max-age=3600'],
  },
);

final class _SyntheticAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final started = Completer<void>();
  late FutureOr<ResponseBody> Function() respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (!started.isCompleted) started.complete();
    return respond();
  }

  @override
  void close({bool force = false}) {}
}

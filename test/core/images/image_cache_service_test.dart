import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:file/file.dart' as file;
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/core/images/policy_image_cache_manager.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';

import '../../support/memory_image_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.parse('https://images.example.invalid/work-medium.webp');
  late _Adapter adapter;
  late MemoryImageCacheRepository repository;
  late MemoryImageFileSystem files;
  late ImageCacheService service;

  ImageCacheService createService({
    String account = 'synthetic-account',
    int epoch = 1,
    MemoryImageCacheRepository? metadata,
    MemoryImageFileSystem? fileSystem,
    _Adapter? transport,
  }) {
    final cache = ImageCacheService(
      accountScope: account,
      accountEpoch: epoch,
      repository: metadata ?? repository,
      fileSystem: fileSystem ?? files,
      fileService: PixivImageFileService(
        allowedHosts: {'images.example.invalid'},
        adapter: transport ?? adapter,
      ),
    );
    addTearDown(() => cache.dispose().timeout(const Duration(seconds: 3)));
    return cache;
  }

  setUp(() {
    adapter = _Adapter();
    repository = MemoryImageCacheRepository();
    files = MemoryImageFileSystem();
    service = createService();
  });

  test('cold prefetch stores a file and a warm request reuses it', () async {
    await service.prefetch(uri);
    expect(adapter.requests, hasLength(1));
    expect(repository.objects, hasLength(1));
    final stored = repository.objects.single;
    expect(stored.key, service.cacheKey(uri));
    expect(await (await files.createFile(stored.relativePath)).readAsBytes(), [
      1,
      2,
      3,
    ]);
    await service.prefetch(uri);
    expect(adapter.requests, hasLength(1));
    expect(repository.objects, hasLength(1));
  });

  test('usage counts current cache files and ignores missing indexed files', () async {
    expect(await service.diskUsageBytes(), 0);
    await service.prefetch(uri);
    expect(await service.diskUsageBytes(), 3);
    final stored = repository.objects.single;
    // Two metadata entries for the same file cannot double its measured bytes.
    await repository.insert(
      CacheObject(
        'https://images.example.invalid/copy',
        key: 'synthetic-copy',
        relativePath: stored.relativePath,
        validTill: DateTime.utc(2027),
        length: 9999,
      ),
    );
    expect(await service.diskUsageBytes(), 3);
    await (await files.createFile(stored.relativePath)).delete();
    expect(await service.diskUsageBytes(), 0);
    await service.dispose();
    expect(service.diskUsageBytes, throwsA(isA<RequestCancelled>()));
  });

  test('usage rejects paths outside the scoped cache', () async {
    await repository.insert(
      CacheObject(
        'https://images.example.invalid/invalid',
        relativePath: '../outside',
        validTill: DateTime.utc(2027),
      ),
    );
    await expectLater(service.diskUsageBytes(), throwsFormatException);
    // Disposal must not be asked to process the deliberately corrupt fixture.
    await repository.deleteDataFile();
  });

  test(
    'explicit image cleanup disposes the old cache and enables new loads',
    () async {
      var created = 0;
      final container = ProviderContainer(
        overrides: [
          imageCacheServiceProvider.overrideWith((ref) {
            created++;
            return created == 1
                ? service
                : createService(
                    metadata: MemoryImageCacheRepository(),
                    fileSystem: MemoryImageFileSystem(),
                  );
          }),
        ],
      );
      addTearDown(container.dispose);
      final original = container.read(imageCacheServiceProvider)!;
      await original.prefetch(uri);
      expect(repository.objects, isNotEmpty);
      await container.read(clearImageCacheProvider)();
      expect(original.isClosed, isTrue);
      expect(repository.objects, isEmpty);
      final replacement = container.read(imageCacheServiceProvider)!;
      expect(identical(replacement, original), isFalse);
      await replacement.prefetch(uri);
      expect(adapter.requests, hasLength(2));
    },
  );

  test('captured cleanup never disposes a replacement account cache', () async {
    final replacement = createService(
      account: 'synthetic-b',
      epoch: 2,
      metadata: MemoryImageCacheRepository(),
      fileSystem: MemoryImageFileSystem(),
    );
    final container = ProviderContainer(
      overrides: [imageCacheServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    final captured = container.read(clearImageCacheProvider);
    container.updateOverrides([
      imageCacheServiceProvider.overrideWithValue(replacement),
    ]);
    await container.pump();
    await captured();
    expect(service.isClosed, isTrue);
    expect(replacement.isClosed, isFalse);
  });

  test(
    'clearing cache with a live image stream enables fresh decoding',
    () async {
      adapter.respond = (_, _) => _pngResponse(cacheControl: 'max-age=600');
      var creations = 0;
      final container = ProviderContainer(
        overrides: [
          imageCacheServiceProvider.overrideWith((ref) {
            creations++;
            return creations == 1
                ? service
                : createService(
                    metadata: MemoryImageCacheRepository(),
                    fileSystem: MemoryImageFileSystem(),
                  );
          }),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(imageCacheServiceProvider, (_, _) {});
      addTearDown(sub.close);
      final original = container.read(imageCacheServiceProvider)!;
      final stream = original
          .imageProvider(uri)
          .resolve(ImageConfiguration.empty);
      final visible = Completer<ImageInfo>();
      final listener = ImageStreamListener((image, _) {
        if (!visible.isCompleted) {
          visible.complete(image);
        } else {
          image.dispose();
        }
      }, onError: visible.completeError);
      stream.addListener(listener);
      final first = await visible.future.timeout(const Duration(seconds: 3));
      try {
        await container
            .read(clearImageCacheProvider)()
            .timeout(const Duration(seconds: 3));
        final replacement = container.read(imageCacheServiceProvider)!;
        final next = await _decodeProvider(replacement.imageProvider(uri));
        try {
          expect(service.isClosed, true);
          expect(creations, 2);
          expect(adapter.requests, hasLength(2));
          expect(first.image.width, 1);
          expect(next.image.width, 1);
        } finally {
          next.dispose();
        }
      } finally {
        stream.removeListener(listener);
        first.dispose();
      }
    },
  );

  test('a cache file reclaimed by the OS is downloaded again', () async {
    await service.prefetch(uri);
    final stored = repository.objects.single;
    await (await files.createFile(stored.relativePath)).delete();
    await service.prefetch(uri);
    expect(adapter.requests, hasLength(2));
    expect(repository.objects, hasLength(1));
    expect(
      await (await files.createFile(repository.objects.single.relativePath))
          .exists(),
      isTrue,
    );
  });

  test('file creation failure cancels an unread response body', () async {
    final body = StreamController<Uint8List>();
    final transport = PixivImageFileService(
      allowedHosts: {'images.example.invalid'},
      adapter: adapter,
    );
    final failingFiles = _FailingImageFiles();
    final cache = ImageCacheService(
      accountScope: 'synthetic-failing',
      accountEpoch: 1,
      fileService: transport,
      repository: MemoryImageCacheRepository(),
      fileSystem: failingFiles,
    );
    addTearDown(cache.dispose);
    adapter.respond = (_, _) => ResponseBody(body.stream, 200);
    failingFiles.fail = true;
    await cache.prefetch(uri).timeout(const Duration(seconds: 2));
    await transport.idle.timeout(const Duration(seconds: 2));
    expect(body.hasListener, isFalse);
    await body.close();
  });

  test(
    'decoded eviction failure releases a no-store body before subscription',
    () async {
      final body = StreamController<Uint8List>();
      final transport = PixivImageFileService(
        allowedHosts: {'images.example.invalid'},
        adapter: adapter,
      );
      final cache = PolicyImageCacheManager(
        Config(
          'synthetic-policy-failure',
          repo: MemoryImageCacheRepository(),
          fileSystem: MemoryImageFileSystem(),
          fileService: transport,
        ),
        fileService: transport,
        onNonReusableResponse: (_) async =>
            throw StateError('synthetic eviction failure'),
      );
      addTearDown(() async {
        cache.stopRequests();
        transport.close();
        await cache.idle;
        await cache.dispose();
      });
      adapter.respond = (_, _) => ResponseBody(
        body.stream,
        200,
        headers: {
          'cache-control': ['no-store'],
        },
      );
      await expectLater(
        cache.getFileStream(uri.toString()).drain<void>(),
        throwsA(isA<AppFailure>()),
      );
      await transport.idle.timeout(const Duration(seconds: 2));
      expect(body.hasListener, isFalse);
      await body.close();
    },
  );

  test(
    'no-store leaves no file or metadata and a later load requests again',
    () async {
      adapter.respond = (_, _) => _pngResponse(cacheControl: 'no-store');
      await service.prefetch(uri);
      expect(repository.objects, isEmpty);
      expect(files.storage.directory('/cache').listSync(), isEmpty);
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(2));
      expect(repository.objects, isEmpty);
    },
  );

  test(
    'a no-store image decodes without retaining a decoded or disk cache',
    () async {
      adapter.respond = (_, _) => _pngResponse(cacheControl: 'no-store');
      final provider = service.imageProvider(uri, decodeWidth: 200);
      final first = await _decodeProvider(provider);
      first.dispose();
      final key = await provider.obtainKey(ImageConfiguration.empty);
      expect(
        PaintingBinding.instance.imageCache.statusForKey(key).keepAlive,
        isFalse,
      );
      final second = await _decodeProvider(
        service.imageProvider(uri, decodeWidth: 200),
      );
      second.dispose();
      expect(adapter.requests, hasLength(2));
      expect(repository.objects, isEmpty);
      expect(files.storage.directory('/cache').listSync(), isEmpty);
      final source =
          (provider as ResizeImage).imageProvider as CachedNetworkImageProvider;
      expect(source.cacheManager, isNot(isA<ImageCacheManager>()));
    },
  );

  test(
    'no-cache validates before reuse and 304 keeps its existing file',
    () async {
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [1, 2, 3],
        200,
        headers: {
          'cache-control': ['no-cache'],
          'etag': ['synthetic-etag'],
        },
      );
      await service.prefetch(uri);
      final path = repository.objects.single.relativePath;
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [],
        304,
        headers: {
          'cache-control': ['no-cache'],
        },
      );
      await service.prefetch(uri);
      expect(adapter.requests.last.headers['If-None-Match'], 'synthetic-etag');
      expect(repository.objects.single.relativePath, path);
      expect(repository.objects.single.eTag, 'synthetic-etag');
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(3));
    },
  );

  test(
    '304 without cache directives cannot make a revalidation-only file fresh',
    () async {
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [1],
        200,
        headers: {
          'cache-control': ['no-cache'],
          'etag': ['synthetic-etag'],
        },
      );
      await service.prefetch(uri);
      final originalExpiry = repository.objects.single.validTill;
      adapter.respond = (_, _) => ResponseBody.fromBytes([], 304);
      await service.prefetch(uri);
      expect(repository.objects.single.validTill, originalExpiry);
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(3));
    },
  );

  test(
    '304 Expires renews an expired normal cache while preserving its ETag',
    () async {
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [1],
        200,
        headers: {
          'cache-control': ['max-age=0'],
          'etag': ['synthetic-etag'],
        },
      );
      await service.prefetch(uri);
      final path = repository.objects.single.relativePath;
      final expires = DateTime.now().toUtc().add(const Duration(hours: 1));
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [],
        304,
        headers: {
          'expires': [HttpDate.format(expires)],
        },
      );
      await service.prefetch(uri);
      expect(repository.objects.single.relativePath, path);
      expect(repository.objects.single.eTag, 'synthetic-etag');
      expect(
        repository.objects.single.validTill.isAfter(DateTime.now()),
        isTrue,
      );
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(2));
    },
  );

  test(
    '304 Expires alone does not remove a stored no-cache requirement',
    () async {
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [1],
        200,
        headers: {
          'cache-control': ['no-cache'],
          'etag': ['synthetic-etag'],
        },
      );
      await service.prefetch(uri);
      final expiry = repository.objects.single.validTill;
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [],
        304,
        headers: {
          'expires': [
            HttpDate.format(
              DateTime.now().toUtc().add(const Duration(hours: 1)),
            ),
          ],
        },
      );
      await service.prefetch(uri);
      expect(repository.objects.single.validTill, expiry);
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(3));
    },
  );

  test('a no-store replacement removes a previously stored resource', () async {
    adapter.respond = (_, _) => _pngResponse(cacheControl: 'no-cache');
    await service.prefetch(uri);
    expect(repository.objects, hasLength(1));
    adapter.respond = (_, _) => _pngResponse(cacheControl: 'no-store');
    final decoded = await _decodeProvider(service.imageProvider(uri));
    decoded.dispose();
    expect(repository.objects, isEmpty);
    expect(files.storage.directory('/cache').listSync(), isEmpty);
  });

  test(
    '304 no-store displays the validated bytes and removes the old disk entry',
    () async {
      adapter.respond = (_, _) => _pngResponse(cacheControl: 'no-cache');
      await service.prefetch(uri);
      adapter.respond = (_, _) => ResponseBody.fromBytes(
        [],
        304,
        headers: {
          'cache-control': ['no-store'],
        },
      );
      final decoded = await _decodeProvider(service.imageProvider(uri));
      expect(decoded.image.width, 1);
      decoded.dispose();
      expect(repository.objects, isEmpty);
      expect(files.storage.directory('/cache').listSync(), isEmpty);
    },
  );

  test('an interrupted body leaves no partial persistent image', () async {
    final body = StreamController<Uint8List>();
    adapter.respond = (_, _) => ResponseBody(body.stream, 200);
    final download = service.prefetch(uri);
    await adapter.started.future;
    body.add(Uint8List.fromList([1, 2]));
    body.addError(const AppFailure(AppFailureKind.network));
    await body.close();
    await download;
    expect(repository.objects, isEmpty);
    expect(files.storage.directory('/cache').listSync(), isEmpty);
  });

  test(
    'distinct visible loads keep the four-transfer concurrency limit',
    () async {
      final responses = <Completer<ResponseBody>>[];
      final fourStarted = Completer<void>();
      final fifthStarted = Completer<void>();
      adapter.respond = (_, _) {
        final response = Completer<ResponseBody>();
        responses.add(response);
        if (responses.length == 4) fourStarted.complete();
        if (responses.length == 5) fifthStarted.complete();
        return response.future;
      };
      final source = service.imageProvider(uri) as CachedNetworkImageProvider;
      final downloads = [
        for (var index = 0; index < 5; index++)
          source.cacheManager!
              .getFileStream(
                uri.resolve('$index.webp').toString(),
                key: service.cacheKey(uri.resolve('$index.webp')),
              )
              .drain<void>(),
      ];
      await fourStarted.future.timeout(const Duration(seconds: 2));
      expect(adapter.requests, hasLength(4));
      responses.first.complete(_response());
      await fifthStarted.future.timeout(const Duration(seconds: 2));
      for (final response in responses.skip(1)) {
        response.complete(_response());
      }
      await Future.wait(downloads);
      expect(repository.objects, hasLength(5));
    },
  );

  test(
    'real decoding caps width and reuses disk data across requested sizes',
    () async {
      adapter.respond = (_, _) => _pngResponse();
      final small = service.imageProvider(uri, decodeWidth: 200) as ResizeImage;
      final large = service.imageProvider(uri, decodeWidth: 800) as ResizeImage;
      expect(small.allowUpscaling, isFalse);
      expect(large.allowUpscaling, isFalse);

      final smallImage = await _decodeProvider(small);
      try {
        expect(smallImage.image.width, 1);
        expect(smallImage.image.height, 1);
      } finally {
        smallImage.dispose();
      }
      final largeImage = await _decodeProvider(large);
      try {
        expect(largeImage.image.width, 1);
        expect(largeImage.image.height, 1);
      } finally {
        largeImage.dispose();
      }
      expect(adapter.requests, hasLength(1));
      expect(repository.objects, hasLength(1));
    },
  );

  test(
    'a real codec failure recovers after eviction and a valid replacement',
    () async {
      final provider = service.imageProvider(uri, decodeWidth: 200);
      await expectLater(
        _decodeProvider(provider),
        throwsA(allOf(isA<Exception>(), isNot(isA<TimeoutException>()))),
      );
      expect(adapter.requests, hasLength(1));
      expect(repository.objects, hasLength(1));
      await service.evict(uri);
      expect(repository.objects, isEmpty);
      adapter.respond = (_, _) => _pngResponse();

      final recovered = await _decodeProvider(
        service.imageProvider(uri, decodeWidth: 200),
      );
      try {
        expect(recovered.image.width, 1);
        expect(recovered.image.height, 1);
      } finally {
        recovered.dispose();
      }
      expect(adapter.requests, hasLength(2));
      expect(repository.objects, hasLength(1));
    },
  );

  test('concurrent prefetches of one resource issue one transfer', () async {
    final response = Completer<ResponseBody>();
    adapter.respond = (_, _) => response.future;
    final first = service.prefetch(uri);
    final second = service.prefetch(uri);
    await adapter.started.future;
    expect(adapter.requests, hasLength(1));
    response.complete(_response());
    await Future.wait([first, second]);
    await service.prefetch(uri);
    expect(adapter.requests, hasLength(1));
  });

  test(
    'decode sizes share one disk identity and keep distinct decoded providers',
    () async {
      final small = service.imageProvider(uri, decodeWidth: 200) as ResizeImage;
      final repeated = service.imageProvider(uri, decodeWidth: 200);
      final large = service.imageProvider(uri, decodeWidth: 800) as ResizeImage;
      final smallSource = small.imageProvider as CachedNetworkImageProvider;
      final largeSource = large.imageProvider as CachedNetworkImageProvider;
      expect(small, repeated);
      expect(small, isNot(large));
      expect(smallSource.cacheKey, largeSource.cacheKey);
      expect(smallSource.cacheManager, same(largeSource.cacheManager));
      expect(small.allowUpscaling, isFalse);
      await service.prefetch(uri);
      expect(repository.objects, hasLength(1));
    },
  );

  test('different resources and account generations have different cache identities', () async {
    final nextMetadata = MemoryImageCacheRepository();
    final nextAdapter = _Adapter();
    final next = createService(
      epoch: 2,
      metadata: nextMetadata,
      fileSystem: files,
      transport: nextAdapter,
    );
    final other = createService(
      account: 'synthetic-other-account',
      metadata: MemoryImageCacheRepository(),
      fileSystem: files,
      transport: _Adapter(),
    );
    final largerUri = Uri.parse(
      'https://images.example.invalid/work-large.webp',
    );
    expect({
      service.cacheKey(uri),
      service.cacheKey(largerUri),
      next.cacheKey(uri),
      other.cacheKey(uri),
    }, hasLength(4));
    expect(service.imageProvider(uri), isNot(next.imageProvider(uri)));
    expect(service.cacheKey(uri), isNot(contains('synthetic-account')));
    expect(service.cacheKey(uri), isNot(contains('work-medium')));
    await service.prefetch(uri);
    await next.prefetch(uri);
    expect(adapter.requests, hasLength(1));
    expect(nextAdapter.requests, hasLength(1));
    await service.dispose();
    expect(repository.objects, isEmpty);
    expect(nextMetadata.objects, hasLength(1));
    final nextFile = await files.createFile(
      nextMetadata.objects.single.relativePath,
    );
    expect(await nextFile.exists(), isTrue);
  });

  test(
    'eviction removes a damaged file and the next request downloads again',
    () async {
      service.imageProvider(uri, decodeWidth: 200);
      await service.prefetch(uri);
      final oldFile = await files.createFile(
        repository.objects.single.relativePath,
      );
      await oldFile.writeAsBytes([255, 0]);
      await service.evict(uri);
      expect(repository.objects, isEmpty);
      expect(await oldFile.exists(), isFalse);
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(2));
      final restored = await files.createFile(
        repository.objects.single.relativePath,
      );
      expect(await restored.readAsBytes(), [1, 2, 3]);
    },
  );

  test('prefetch is limited to two distinct resources at a time', () async {
    final responses = <Completer<ResponseBody>>[];
    final bothStarted = Completer<void>();
    adapter.respond = (_, _) {
      final response = Completer<ResponseBody>();
      responses.add(response);
      if (responses.length == 2) bothStarted.complete();
      return response.future;
    };
    final first = service.prefetch(uri);
    final second = service.prefetch(uri.resolve('second.webp'));
    await bothStarted.future.timeout(const Duration(seconds: 2));
    await service.prefetch(uri.resolve('third.webp'));
    expect(adapter.requests, hasLength(2));
    for (final response in responses) {
      response.complete(_response());
    }
    await Future.wait([first, second]);
    expect(repository.objects, hasLength(2));
  });

  test(
    'disposing cancels an active request and rejects new providers',
    () async {
      final pending = Completer<ResponseBody>();
      final cancelled = Completer<void>();
      adapter.respond = (_, cancelFuture) {
        cancelFuture!.then((_) {
          if (!cancelled.isCompleted) cancelled.complete();
        });
        return pending.future;
      };
      final prefetch = service.prefetch(uri);
      await adapter.started.future;
      final closing = service.dispose();
      expect(service.isClosed, isTrue);
      expect(service.dispose(), same(closing));
      expect(
        () => service.imageProvider(uri),
        throwsA(isA<RequestCancelled>()),
      );
      await cancelled.future.timeout(const Duration(seconds: 2));
      await closing.timeout(const Duration(seconds: 2));
      await prefetch;
      expect(adapter.closed, isTrue);
      expect(repository.isClosed, isTrue);
      expect(repository.objects, isEmpty);
      pending.complete(_response());
      await Future<void>.delayed(Duration.zero);
      expect(repository.objects, isEmpty);
      await service.prefetch(uri);
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'disposal waits for an outstanding cache write before emptying the scope',
    () async {
      final blockedMetadata = _BlockedRepository();
      final blockedFiles = MemoryImageFileSystem();
      final blocked = createService(
        metadata: blockedMetadata,
        fileSystem: blockedFiles,
        transport: _Adapter(),
      );
      final prefetch = blocked.prefetch(uri);
      await blockedMetadata.writeStarted.future;
      var disposed = false;
      final closing = blocked.dispose().then((_) => disposed = true);
      await Future<void>.delayed(Duration.zero);
      expect(disposed, isFalse);
      expect(blockedMetadata.isClosed, isFalse);
      blockedMetadata.allowWrite.complete();
      await closing.timeout(const Duration(seconds: 2));
      await prefetch;
      expect(blockedMetadata.objects, isEmpty);
      expect(blockedMetadata.isClosed, isTrue);
      expect(blockedFiles.storage.directory('/cache').listSync(), isEmpty);
    },
  );
}

Future<ImageInfo> _decodeProvider(ImageProvider provider) async {
  final stream = provider.resolve(ImageConfiguration.empty);
  final completed = Completer<ImageInfo>();
  var listening = true;
  final listener = ImageStreamListener(
    (image, _) {
      if (listening && !completed.isCompleted) {
        completed.complete(image);
      } else {
        image.dispose();
      }
    },
    onError: (Object error, StackTrace? stackTrace) {
      if (!completed.isCompleted) completed.completeError(error, stackTrace);
    },
  );
  stream.addListener(listener);
  try {
    return await completed.future.timeout(const Duration(seconds: 3));
  } finally {
    listening = false;
    stream.removeListener(listener);
  }
}

ResponseBody _pngResponse({String cacheControl = 'max-age=3600'}) {
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );
  return ResponseBody.fromBytes(
    bytes,
    200,
    headers: {
      'content-type': ['image/png'],
      'content-length': ['${bytes.length}'],
      'cache-control': [cacheControl],
    },
  );
}

ResponseBody _response() => ResponseBody.fromBytes(
  [1, 2, 3],
  200,
  headers: {
    'content-type': ['image/webp'],
    'content-length': ['3'],
    'cache-control': ['max-age=3600'],
  },
);

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final started = Completer<void>();
  bool closed = false;
  FutureOr<ResponseBody> Function(RequestOptions, Future<void>?) respond = (
    _,
    _,
  ) => _response();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (!started.isCompleted) started.complete();
    return respond(options, cancelFuture);
  }

  @override
  void close({bool force = false}) => closed = true;
}

final class _BlockedRepository extends MemoryImageCacheRepository {
  final writeStarted = Completer<void>();
  final allowWrite = Completer<void>();

  @override
  Future<CacheObject> updateOrInsert(CacheObject object) async {
    if (!writeStarted.isCompleted) writeStarted.complete();
    await allowWrite.future;
    return super.updateOrInsert(object);
  }
}

final class _FailingImageFiles extends MemoryImageFileSystem {
  bool fail = false;

  @override
  Future<file.File> createFile(String name) async {
    if (fail) throw StateError('synthetic file creation failure');
    return super.createFile(name);
  }
}

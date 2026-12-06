import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/ugoira/data/remote_ugoira_repository.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';

import '../../support/synthetic_metadata.dart';
import '../../support/ugoira_fakes.dart';

void main() {
  Object metadata({
    Object? frames = const [
      {'file': '0.png', 'delay': 70},
    ],
    String zip = 'https://i.pximg.net/img-zip-ugoira/synthetic.zip',
  }) => {
    'ugoira_metadata': {
      'zip_urls': {'medium': zip},
      'frames': frames,
    },
  };

  test('requests registered metadata endpoint and maps milliseconds without fallback guesses', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    api.respond = (_) => syntheticJson(metadata());
    final repository = RemoteUgoiraRepository(api.client);
    addTearDown(repository.close);
    final value = await repository.fetchMetadata('123456');
    expect(api.requests.single.uri.path, '/v1/ugoira/metadata');
    expect(api.requests.single.uri.queryParameters, {'illust_id': '123456'});
    expect(value.frames.single.delayMs, 70);
  });
  for (final invalid in [
    null,
    {},
    {'ugoira_metadata': {}},
    metadata(
      frames: [
        {'file': '0.png', 'delay': 12.5},
      ],
    ),
    metadata(
      frames: [
        {'file': '0.png'},
      ],
    ),
    metadata(frames: []),
    metadata(zip: 'https://other.invalid/file.zip'),
    metadata(zip: 'http://i.pximg.net/file.zip'),
    metadata(zip: 'https://i.pximg.net/file.png'),
    metadata(zip: 'https://i.pximg.net/file.zip?token=placeholder'),
  ]) {
    test('rejects malformed or untrusted metadata $invalid', () {
      expect(() => mapUgoiraMetadata(invalid), throwsA(isA<UgoiraFailure>()));
    });
  }
  test(
    'CDN fetch stays separate from API auth and observes a streamed byte cap',
    () async {
      final archive = syntheticUgoiraZip();
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      final adapter = _Cdn(
        (_) async => ResponseBody.fromBytes(
          archive,
          200,
          headers: {
            'content-length': [archive.length.toString()],
          },
        ),
      );
      final repository = RemoteUgoiraRepository(
        api.client,
        createTransport: () => PixivImageFileService(adapter: adapter),
      );
      addTearDown(repository.close);
      final events = <UgoiraProgress>[];
      final bytes = await repository.fetchArchive(
        syntheticUgoiraMetadata().archive,
        cancellation: CancellationSignal(),
        onProgress: events.add,
      );
      expect(bytes, archive);
      expect(
        adapter.requests.single.headers.keys.map((h) => h.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(
        adapter.requests.single.headers['Referer'],
        'https://www.pixiv.net/',
      );
      expect(api.requests, isEmpty);
      expect(events.last.completed, bytes.length);
      expect(adapter.closed, isTrue);
    },
  );
  test(
    'oversized Content-Length is refused without reporting download progress',
    () async {
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      var progress = false;
      final adapter = _Cdn(
        (_) async => ResponseBody(
          Stream<Uint8List>.multi((controller) {
            controller.close();
          }),
          200,
          headers: {
            'content-length': ['${UgoiraLimits.maxArchiveBytes + 1}'],
          },
        ),
      );
      final repository = RemoteUgoiraRepository(
        api.client,
        createTransport: () => PixivImageFileService(adapter: adapter),
      );
      addTearDown(repository.close);
      await expectLater(
        repository.fetchArchive(
          syntheticUgoiraMetadata().archive,
          cancellation: CancellationSignal(),
          onProgress: (_) => progress = true,
        ),
        throwsA(isA<UgoiraFailure>()),
      );
      expect(progress, isFalse);
      expect(adapter.closed, isTrue);
    },
  );
  test(
    'missing Content-Length still enforces byte budget and closes transfer',
    () async {
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      final adapter = _Cdn(
        (_) async => ResponseBody(
          Stream.fromIterable([
            Uint8List(UgoiraLimits.maxArchiveBytes),
            Uint8List(1),
          ]),
          200,
        ),
      );
      final repository = RemoteUgoiraRepository(
        api.client,
        createTransport: () => PixivImageFileService(adapter: adapter),
      );
      addTearDown(repository.close);
      await expectLater(
        repository.fetchArchive(
          syntheticUgoiraMetadata().archive,
          cancellation: CancellationSignal(),
          onProgress: (_) {},
        ),
        throwsA(isA<UgoiraFailure>()),
      );
      expect(adapter.closed, isTrue);
    },
  );
  test('rejects size mismatch and external redirects', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    for (final response in [
      ResponseBody.fromBytes(
        [1],
        200,
        headers: {
          'content-length': ['2'],
        },
      ),
      ResponseBody.fromBytes(
        [],
        302,
        headers: {
          'location': ['https://other.invalid/file.zip'],
        },
      ),
    ]) {
      final adapter = _Cdn((_) async => response);
      final repository = RemoteUgoiraRepository(
        api.client,
        createTransport: () => PixivImageFileService(adapter: adapter),
      );
      addTearDown(repository.close);
      await expectLater(
        repository.fetchArchive(
          syntheticUgoiraMetadata().archive,
          cancellation: CancellationSignal(),
          onProgress: (_) {},
        ),
        throwsA(anything),
      );
      expect(adapter.requests.length, 1);
    }
  });
  test(
    'cancel aborts a pending CDN request and a retry uses a fresh transport',
    () async {
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      final started = Completer<void>();
      var attempts = 0;
      final adapters = <_Cdn>[];
      final repository = RemoteUgoiraRepository(
        api.client,
        createTransport: () {
          final adapter = _Cdn((options) async {
            attempts++;
            if (attempts == 1) {
              started.complete();
              return Completer<ResponseBody>().future;
            }
            return ResponseBody.fromBytes([1, 2, 3], 200);
          });
          adapters.add(adapter);
          return PixivImageFileService(adapter: adapter);
        },
      );
      addTearDown(repository.close);
      final cancellation = CancellationSignal();
      final pending = repository.fetchArchive(
        syntheticUgoiraMetadata().archive,
        cancellation: cancellation,
        onProgress: (_) {},
      );
      final expectation = expectLater(
        pending,
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      cancellation.cancel();
      await expectation;
      expect(adapters.first.closed, isTrue);
      expect(
        await repository.fetchArchive(
          syntheticUgoiraMetadata().archive,
          cancellation: CancellationSignal(),
          onProgress: (_) {},
        ),
        [1, 2, 3],
      );
    },
  );
}

final class _Cdn implements HttpClientAdapter {
  _Cdn(this.respond);
  final Future<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  bool closed = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return Future.any([
      respond(options),
      if (cancelFuture != null)
        cancelFuture.then<ResponseBody>(
          (_) => throw DioException(
            requestOptions: options,
            type: DioExceptionType.cancel,
          ),
        ),
    ]);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

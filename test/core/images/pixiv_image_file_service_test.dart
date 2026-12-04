import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';

const _imageUrl = 'https://images.example.invalid/work.webp';

void main() {
  late _Adapter adapter;
  late PixivImageFileService service;

  setUp(() {
    adapter = _Adapter();
    service = PixivImageFileService(
      adapter: adapter,
      allowedHosts: {'images.example.invalid'},
    );
    addTearDown(service.close);
  });

  test(
    'uses independent request headers and preserves conditional caching',
    () async {
      final result = await service.get(
        _imageUrl,
        headers: {'if-none-match': 'synthetic-etag'},
      );
      expect(await result.content.toList(), [
        Uint8List.fromList([1, 2, 3]),
      ]);
      await service.idle;
      final request = adapter.requests.single;
      expect(service.concurrentFetches, 4);
      expect(request.method, 'GET');
      expect(request.followRedirects, isFalse);
      expect(request.maxRedirects, 0);
      expect(request.headers, {
        'Referer': 'https://www.pixiv.net/',
        'If-None-Match': 'synthetic-etag',
      });
      expect(request.connectTimeout, const Duration(seconds: 15));
      expect(request.receiveTimeout, const Duration(seconds: 30));
    },
  );

  for (final header in ['Authorization', 'Cookie', 'X-Account', 'Referer']) {
    test('rejects request header $header before any transport call', () async {
      await expectLater(
        service.get(_imageUrl, headers: {header: 'synthetic'}),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(adapter.requests, isEmpty);
    });
  }

  test('limits configured compatibility headers to Referer and User-Agent', () {
    for (final headers in [
      {'Authorization': 'synthetic'},
      {'Cookie': 'synthetic'},
      {'User-Agent': 'synthetic\r\nInjected: value'},
    ]) {
      expect(
        () => PixivImageFileService(adapter: adapter, headers: headers),
        throwsArgumentError,
      );
    }
  });

  test('rejects line breaks in conditional caching headers', () async {
    await expectLater(
      service.get(_imageUrl, headers: {'If-None-Match': 'a\r\nb'}),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(adapter.requests, isEmpty);
  });

  for (final url in [
    'http://images.example.invalid/work.webp',
    'https://images.example.invalid.attacker.invalid/work.webp',
    'https://other.example.invalid/work.webp',
    'https://images.example.invalid:8443/work.webp',
    'https://user@images.example.invalid/work.webp',
    'https://images.example.invalid/work.webp#fragment',
    'not an image url',
  ]) {
    test('validates image origin ${Uri.tryParse(url)?.host}', () async {
      await expectLater(
        service.get(url),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(adapter.requests, isEmpty);
    });
  }

  test('follows at most two redirects to allowed image origins', () async {
    adapter.respond = (_, _) => adapter.requests.length < 3
        ? _response(
            302,
            headers: {
              'location': ['/redirect-${adapter.requests.length}.webp'],
            },
          )
        : _response(200);
    final response = await service.get(_imageUrl);
    await response.content.drain<void>();
    await service.idle;
    expect(adapter.requests, hasLength(3));
    expect(adapter.requests.last.uri.path, '/redirect-2.webp');
    expect(
      adapter.requests.every((request) => !request.followRedirects),
      isTrue,
    );
  });

  test('rejects redirect loops and cross-origin locations', () async {
    adapter.respond = (_, _) => _response(
      302,
      headers: {
        'location': [_imageUrl],
      },
    );
    await expectLater(
      service.get(_imageUrl),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(adapter.requests, hasLength(3));
    await service.idle;

    adapter.respond = (_, _) => _response(
      307,
      headers: {
        'location': ['https://other.invalid/image.webp'],
      },
    );
    await expectLater(
      service.get(_imageUrl),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(adapter.requests, hasLength(4));
    await service.idle;
  });

  test('rejects absent and ambiguous redirect locations', () async {
    for (final locations in <List<String>>[
      [],
      [''],
      ['/a', '/b'],
    ]) {
      adapter.respond = (_, _) =>
          _response(302, headers: {'location': locations});
      await expectLater(
        service.get(_imageUrl),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      await service.idle;
    }
    expect(adapter.requests, hasLength(3));
  });

  final statusCases = {
    401: AppFailureKind.authenticationRequired,
    403: AppFailureKind.permissionDenied,
    404: AppFailureKind.notFound,
    429: AppFailureKind.rateLimited,
    503: AppFailureKind.serviceUnavailable,
    206: AppFailureKind.invalidData,
  };
  for (final entry in statusCases.entries) {
    test('maps HTTP ${entry.key} without exposing the resource URI', () async {
      adapter.respond = (_, _) => _response(entry.key);
      await expectLater(
        service.get(_imageUrl),
        throwsA(
          _failure(entry.value).having(
            (error) => error.toString(),
            'safe error',
            isNot(contains('images.example.invalid')),
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
      await service.idle;
    });
  }

  test('maps transport and response-stream errors to safe failures', () async {
    adapter.respond = (options, _) => throw DioException(
      requestOptions: options,
      type: DioExceptionType.receiveTimeout,
      message: 'synthetic response description',
    );
    await expectLater(
      service.get(_imageUrl),
      throwsA(_failure(AppFailureKind.timeout)),
    );
    await service.idle;
    adapter.respond = (_, _) => ResponseBody(
      Stream<Uint8List>.error(
        const SocketException('synthetic stream failure'),
      ),
      200,
    );
    final response = await service.get(_imageUrl);
    await expectLater(
      response.content.drain<void>(),
      throwsA(_failure(AppFailureKind.network)),
    );
    await service.idle;
  });

  test('returns bounded cache metadata and image extensions', () async {
    adapter.respond = (_, _) => _response(
      200,
      headers: {
        'content-length': ['3'],
        'content-type': ['image/png; charset=binary'],
        'cache-control': ['public, max-age=60'],
        'age': ['10'],
        'etag': ['synthetic-etag'],
      },
    );
    final before = DateTime.now().toUtc();
    final response = await service.get(_imageUrl);
    expect(response.contentLength, 3);
    expect(response.fileExtension, '.png');
    expect(response.eTag, 'synthetic-etag');
    expect(
      response.validTill.difference(before).inSeconds,
      inInclusiveRange(49, 51),
    );
    await response.content.drain<void>();
  });

  test('handles absent or malformed length and cache fields', () async {
    adapter.respond = (_, _) => _response(
      200,
      headers: {
        'content-length': ['invalid'],
        'cache-control': ['max-age=invalid'],
      },
    );
    final response = await service.get(_imageUrl);
    expect(response.contentLength, isNull);
    expect(response.fileExtension, '.webp');
    expect(
      response.validTill.difference(DateTime.now().toUtc()).abs(),
      lessThan(const Duration(seconds: 1)),
    );
    await response.content.drain<void>();
  });

  test('no-cache overrides max-age regardless of directive order', () async {
    for (final cacheControl in [
      'no-cache, max-age=60',
      'max-age=60, no-cache',
      'no-store',
    ]) {
      adapter.respond = (_, _) => _response(
        200,
        headers: {
          'cache-control': [cacheControl],
        },
      );
      final response = await service.get(_imageUrl);
      expect(
        response.validTill.difference(DateTime.now().toUtc()).abs(),
        lessThan(const Duration(seconds: 1)),
      );
      await response.content.drain<void>();
    }
  });

  test('multiple cache-control fields preserve no-store policy', () async {
    adapter.respond = (_, _) => _response(
      200,
      headers: {
        'cache-control': ['public, max-age=3600', 'No-Store'],
      },
    );
    final response = await service.get(_imageUrl);
    expect(response.cachePolicy, ImageCachePolicy.noStore);
    expect(response.hasExplicitLifetime, isTrue);
    expect(response.validTill.isAfter(DateTime.now().toUtc()), isFalse);
    await response.content.drain<void>();
  });

  test('field-qualified no-cache responses require validation', () async {
    adapter.respond = (_, _) => _response(
      200,
      headers: {
        'cache-control': ['max-age=3600', 'no-cache="Set-Cookie"'],
      },
    );
    final response = await service.get(_imageUrl);
    expect(response.cachePolicy, ImageCachePolicy.revalidate);
    await response.content.drain<void>();
  });

  test('ambiguous Expires values remain expired', () async {
    adapter.respond = (_, _) => _response(
      304,
      headers: {
        'expires': [
          'Wed, 31 Dec 2031 00:00:00 GMT',
          'Wed, 31 Dec 2031 00:00:00 GMT',
        ],
      },
    );
    final response = await service.get(_imageUrl);
    expect(response.hasExplicitLifetime, isTrue);
    expect(response.validTill.isAfter(DateTime.now().toUtc()), isFalse);
    await response.content.drain<void>();
  });

  test(
    'explicit cancellation releases a response without consuming its body',
    () async {
      final bytes = StreamController<Uint8List>();
      adapter.respond = (_, _) => ResponseBody(bytes.stream, 200);
      final response = await service.get(_imageUrl);
      await response.cancel();
      await service.idle.timeout(const Duration(seconds: 2));
      expect(bytes.hasListener, isFalse);
      await bytes.close();
    },
  );

  test(
    '304 completes without requiring a cache-manager body subscription',
    () async {
      adapter.respond = (_, _) => _response(
        304,
        headers: {
          'etag': ['synthetic-etag'],
        },
      );
      final response = await service.get(_imageUrl);
      expect(response.statusCode, 304);
      await service.idle;
      expect(await response.content.toList(), isEmpty);
    },
  );

  test('idle tracks bytes until the response body completes', () async {
    final bytes = StreamController<Uint8List>();
    adapter.respond = (_, _) => ResponseBody(bytes.stream, 200);
    final response = await service.get(_imageUrl);
    final consumed = response.content.toList();
    var ended = false;
    final idle = service.idle.then((_) => ended = true);
    await Future<void>.delayed(Duration.zero);
    expect(ended, isFalse);
    bytes.add(Uint8List.fromList([1]));
    await bytes.close();
    await idle;
    expect(await consumed, [
      Uint8List.fromList([1]),
    ]);
  });

  test(
    'closing cancels an in-flight header request and blocks new requests',
    () async {
      final started = Completer<void>();
      final pending = Completer<ResponseBody>();
      final cancelled = Completer<void>();
      adapter.respond = (_, cancelFuture) {
        started.complete();
        cancelFuture!.then((_) => cancelled.complete());
        return pending.future;
      };
      final request = expectLater(
        service.get(_imageUrl),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      service.close();
      await request;
      await cancelled.future;
      await service.idle;
      pending.complete(_response(200));
      expect(adapter.closed, isTrue);
      await expectLater(
        service.get(_imageUrl),
        throwsA(isA<RequestCancelled>()),
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'closing cancels active response streams and releases idle waiters',
    () async {
      final bytes = StreamController<Uint8List>();
      adapter.respond = (_, _) => ResponseBody(bytes.stream, 200);
      final response = await service.get(_imageUrl);
      final assertion = expectLater(
        response.content.drain<void>(),
        throwsA(isA<RequestCancelled>()),
      );
      service.close();
      await assertion;
      await service.idle;
      await bytes.close();
    },
  );

  test('cancelling a body subscription releases its own transport', () async {
    final bytes = StreamController<Uint8List>();
    final cancelled = Completer<void>();
    adapter.respond = (_, cancelFuture) {
      cancelFuture!.then((_) => cancelled.complete());
      return ResponseBody(bytes.stream, 200);
    };
    final response = await service.get(_imageUrl);
    final subscription = response.content.listen((_) {});
    await subscription.cancel();
    await cancelled.future;
    await service.idle;
    await bytes.close();
  });
}

TypeMatcher<AppFailure> _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((error) => error.kind, 'kind', kind);

ResponseBody _response(
  int status, {
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromBytes([1, 2, 3], status, headers: headers);

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  bool closed = false;
  FutureOr<ResponseBody> Function(RequestOptions, Future<void>?) respond = (
    _,
    _,
  ) => _response(200);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options, cancelFuture);
  }

  @override
  void close({bool force = false}) => closed = true;
}

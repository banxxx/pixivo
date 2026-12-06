import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/features/settings/data/public_custom_image_test_transport.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';

import '../../support/editor_fakes.dart';
import '../../support/source_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SyntheticSourceAdapter adapter;
  late PublicCustomImageTestTransport transport;
  late Uint8List image;
  ImageSource source({ImageSourceMapping? mapping, bool protected = false}) =>
      ImageSource(
        id: 'draft',
        label: 'Synthetic',
        kind: ImageSourceKind.custom,
        mapping:
            mapping ??
            BaseImageMapping('https://images.example.invalid/prefix'),
        revision: '1',
        verifiedRevision: '1',
        requestId: protected ? 'opaque-test' : null,
      );
  setUp(() {
    image = img.encodePng(
      img.Image(width: 2, height: 2)..clear(img.ColorRgb8(20, 80, 130)),
    );
    adapter = SyntheticSourceAdapter()
      ..respond = (_) => ResponseBody.fromBytes(
        image,
        200,
        headers: {
          'content-type': ['image/png'],
        },
      );
    transport = PublicCustomImageTestTransport(adapterFactory: () => adapter);
  });
  Future<CustomImageTestResult> run({ImageSourceMapping? mapping}) =>
      transport.test(
        source(mapping: mapping),
        syntheticCustomFixtures(),
        ImageProbeCancellation(),
      );
  test('four fixtures use real preview mapping, public headers, no fallback or caches', () async {
    expect((await run()).status, CustomImageTestStatus.passed);
    expect(adapter.requests, hasLength(4));
    for (final request in adapter.requests) {
      expect(request.uri.host, 'images.example.invalid');
      expect(request.uri.path, startsWith('/prefix/synthetic/'));
      expect(request.headers, {'Referer': 'https://www.pixiv.net/'});
      expect(request.method, 'GET');
      expect(request.followRedirects, isFalse);
    }
    expect(adapter.closed, isTrue);
  });
  test(
    'dedicated config reaches all fixtures through shared image routing',
    () async {
      final value = source(protected: true);
      final request = ImageRequestDraft(
        mode: ImageAuthentication.apiKey,
        location: ImageApiKeyLocation.query,
        apiName: 'key',
        apiValue: 'synthetic+/&',
        boundOrigin: value.mapping.origin!.origin,
        headers: const [ImageRequestHeader('X-Fixture', 'synthetic')],
      ).compile(value.mapping);
      expect(
        (await transport.test(
          value,
          syntheticCustomFixtures(),
          ImageProbeCancellation(),
          request: request,
        )).status,
        CustomImageTestStatus.passed,
      );
      expect(adapter.requests, hasLength(4));
      for (final sent in adapter.requests) {
        expect(sent.uri.queryParametersAll['key'], ['synthetic+/&']);
        expect(sent.headers['x-fixture'], 'synthetic');
      }
    },
  );
  test(
    'authentication response preserves 401 and 403 without response text',
    () async {
      for (final status in [401, 403]) {
        final single = SyntheticSourceAdapter()
          ..respond = (_) =>
              ResponseBody.fromString('synthetic-response', status);
        final client = PublicCustomImageTestTransport(
          adapterFactory: () => single,
        );
        final result = await client.test(
          source(),
          syntheticCustomFixtures(),
          ImageProbeCancellation(),
        );
        expect(result.status, CustomImageTestStatus.authentication);
        expect(result.httpStatus, status);
        expect(single.requests, hasLength(1));
      }
    },
  );
  test(
    'dedicated credentials reject cross-origin redirect as redirect failure',
    () async {
      final value = source(protected: true);
      final request = ImageRequestDraft(
        mode: ImageAuthentication.bearer,
        bearer: 'synthetic',
        boundOrigin: value.mapping.origin!.origin,
      ).compile(value.mapping);
      adapter.respond = (_) => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://other.example.invalid/image.png'],
        },
      );
      final result = await transport.test(
        value,
        syntheticCustomFixtures(),
        ImageProbeCancellation(),
        request: request,
      );
      expect(result.status, CustomImageTestStatus.redirect);
      expect(adapter.requests, hasLength(1));
    },
  );
  test('encoded URL template and same-origin redirect use the shared routing rules', () async {
    adapter.respond = (request) => request.uri.path != '/final.png'
        ? ResponseBody.fromBytes(
            const [],
            302,
            headers: {
              'location': ['/final.png'],
            },
          )
        : ResponseBody.fromBytes(
            image,
            200,
            headers: {
              'content-type': ['image/png'],
            },
          );
    expect(
      (await run(
        mapping: TemplateImageMapping(
          'https://images.example.invalid/?url={url_encoded}',
        ),
      )).status,
      CustomImageTestStatus.passed,
    );
    expect(adapter.requests, hasLength(8));
    expect(
      adapter.requests.first.uri.queryParameters['url'],
      'https://i.pximg.net/synthetic/thumbnail.png',
    );
  });
  for (final status in [401, 403, 408, 500]) {
    test('HTTP $status is distinct without response echo', () async {
      adapter.respond = (_) =>
          ResponseBody.fromString('synthetic response', status);
      expect(
        (await run()).status,
        status == 401 || status == 403
            ? CustomImageTestStatus.authentication
            : status == 408
            ? CustomImageTestStatus.timeout
            : CustomImageTestStatus.unavailable,
      );
      expect(adapter.requests, hasLength(1));
    });
  }
  test(
    'cross-origin, plaintext and too-many redirects fail explicitly',
    () async {
      for (final target in [
        'https://other.example.invalid/a.png',
        'http://images.example.invalid/a.png',
        '/loop.png',
      ]) {
        adapter.requests.clear();
        adapter.respond = (_) => ResponseBody.fromBytes(
          const [],
          302,
          headers: {
            'location': [target],
          },
        );
        expect((await run()).status, CustomImageTestStatus.redirect);
        expect(adapter.requests.length, lessThanOrEqualTo(3));
      }
    },
  );
  test(
    'nonimage, empty and mismatched lengths cannot produce a pass',
    () async {
      for (final response in [
        ResponseBody.fromString(
          '<html>synthetic</html>',
          200,
          headers: {
            'content-type': ['image/png'],
          },
        ),
        ResponseBody.fromBytes(
          image,
          200,
          headers: {
            'content-type': ['text/html'],
          },
        ),
        ResponseBody.fromBytes(
          const [],
          200,
          headers: {
            'content-type': ['image/png'],
          },
        ),
        ResponseBody.fromBytes(
          image,
          200,
          headers: {
            'content-type': ['image/png'],
            'content-length': ['999'],
          },
        ),
      ]) {
        adapter.respond = (_) => response;
        expect((await run()).status, CustomImageTestStatus.invalidImage);
      }
    },
  );
  test('oversized content length cancels raw stream before reading', () async {
    var consumed = 0;
    Stream<Uint8List> body() async* {
      consumed++;
      yield image;
    }

    adapter.respond = (_) => ResponseBody(
      body(),
      200,
      headers: {
        'content-type': ['image/png'],
        'content-length': ['4194305'],
      },
    );
    expect((await run()).status, CustomImageTestStatus.invalidImage);
    expect(consumed, 0);
  });
  test('chunked budget stops before unbounded eager buffering', () async {
    var emitted = 0, cancelled = false;
    Stream<Uint8List> body() async* {
      try {
        for (var i = 0; i < 10; i++) {
          emitted++;
          yield Uint8List(1024 * 1024);
        }
      } finally {
        cancelled = true;
      }
    }

    adapter.respond = (_) => ResponseBody(
      body(),
      200,
      headers: {
        'content-type': ['image/png'],
      },
    );
    expect((await run()).status, CustomImageTestStatus.invalidImage);
    expect(emitted, 5);
    expect(cancelled, isTrue);
  });
  test('incomplete catalog and pre-cancellation never connect', () async {
    expect(
      (await transport.test(
        source(),
        CustomImageFixtures(revision: 'none'),
        ImageProbeCancellation(),
      )).status,
      CustomImageTestStatus.unconfigured,
    );
    expect(
      (await transport.test(
        source(),
        syntheticCustomFixtures(),
        ImageProbeCancellation()..cancel(),
      )).status,
      CustomImageTestStatus.cancelled,
    );
    expect(adapter.requests, isEmpty);
  });
  testWidgets('ten second wall deadline closes a silent adapter', (
    tester,
  ) async {
    final gate = Completer<ResponseBody>();
    adapter.respond = (_) => gate.future;
    final result = run();
    await tester.pump(const Duration(seconds: 10));
    expect((await result).status, CustomImageTestStatus.timeout);
    expect(adapter.closed, isTrue);
    gate.complete(ResponseBody.fromBytes(image, 200));
    await tester.pump(const Duration(milliseconds: 1));
  });
  testWidgets('cancellation before headers ignores a late success', (
    tester,
  ) async {
    final gate = Completer<ResponseBody>();
    adapter.respond = (_) => gate.future;
    final cancellation = ImageProbeCancellation();
    final result = transport.test(
      source(),
      syntheticCustomFixtures(),
      cancellation,
    );
    await tester.pump();
    cancellation.cancel();
    await tester.pump();
    expect((await result).status, CustomImageTestStatus.cancelled);
    expect(adapter.closed, isTrue);
    gate.complete(ResponseBody.fromBytes(image, 200));
    await tester.pump(const Duration(milliseconds: 1));
  });

  test('encoded images with excessive dimensions are rejected before frame allocation', () async {
    final wide = img.encodePng(img.Image(width: 8193, height: 1));
    adapter.respond = (_) => ResponseBody.fromBytes(
      wide,
      200,
      headers: {
        'content-type': ['image/png'],
      },
    );
    expect((await run()).status, CustomImageTestStatus.invalidImage);
    expect(adapter.requests, hasLength(1));
  });
}

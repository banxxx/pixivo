import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pixivo/features/settings/data/public_image_probe_transport.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  bool closed = false;
  Future<ResponseBody> Function(RequestOptions)? respond;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond!(options);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = BuiltInImageProbe(
    id: 'synthetic',
    label: 'Synthetic',
    uri: Uri.https('public.example.invalid', '/small.png'),
  );
  late _Adapter adapter;
  late PublicImageProbeTransport transport;
  late Uint8List image;
  setUp(() {
    image = img.encodePng(
      img.Image(width: 2, height: 2)..clear(img.ColorRgb8(25, 80, 150)),
    );
    adapter = _Adapter()
      ..respond = (_) async => ResponseBody.fromBytes(image, 200);
    transport = PublicImageProbeTransport(
      clientFactory: () => Dio()..httpClientAdapter = adapter,
    );
  });

  test(
    'GET validates real image decoding without account headers or redirects',
    () async {
      final result = await transport.probe(source, ImageProbeCancellation());
      expect(result.status, ImageProbeStatus.available);
      expect(result.elapsed, isNotNull);
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri, source.uri);
      expect(request.followRedirects, isFalse);
      expect(request.maxRedirects, 0);
      expect(request.headers, {'Referer': 'https://www.pixiv.net/'});
      expect(adapter.closed, isTrue);
    },
  );

  test('nonimage and empty responses never become available', () async {
    for (final bytes in [
      Uint8List.fromList('<html>synthetic</html>'.codeUnits),
      Uint8List(0),
    ]) {
      adapter.respond = (_) async => ResponseBody.fromBytes(bytes, 200);
      final result = await transport.probe(source, ImageProbeCancellation());
      expect(result.status, isNot(ImageProbeStatus.available));
    }
  });

  for (final status in [301, 302, 401, 403, 404, 500]) {
    test(
      'status $status does not follow a location or expose response details',
      () async {
        adapter.respond = (_) async => ResponseBody.fromString(
          'synthetic',
          status,
          headers: {
            'location': ['https://different.invalid/image.png'],
          },
        );
        final result = await transport.probe(source, ImageProbeCancellation());
        expect(result.status, ImageProbeStatus.failed);
        expect(adapter.requests, hasLength(1));
      },
    );
  }

  test('oversized content length is rejected before consuming body', () async {
    var consumed = 0;
    Stream<Uint8List> chunks() async* {
      consumed++;
      yield image;
    }

    adapter.respond = (_) async => ResponseBody(
      chunks(),
      200,
      headers: {
        'content-length': ['65537'],
      },
    );
    final result = await transport.probe(source, ImageProbeCancellation());
    expect(result.status, ImageProbeStatus.incomplete);
    expect(consumed, 0);
  });

  test('chunked bodies stop on budget and cancel the stream', () async {
    var emitted = 0, cancelled = false;
    Stream<Uint8List> chunks() async* {
      try {
        for (var i = 0; i < 10; i++) {
          emitted++;
          yield Uint8List(32768);
        }
      } finally {
        cancelled = true;
      }
    }

    adapter.respond = (_) async => ResponseBody(chunks(), 200);
    final result = await transport.probe(source, ImageProbeCancellation());
    expect(result.status, ImageProbeStatus.incomplete);
    expect(emitted, 3);
    expect(cancelled, isTrue);
    expect(adapter.closed, isTrue);
  });

  test('pre-cancelled requests never create a connection', () async {
    final cancellation = ImageProbeCancellation()..cancel();
    expect(
      (await transport.probe(source, cancellation)).status,
      ImageProbeStatus.incomplete,
    );
    expect(adapter.requests, isEmpty);
  });

  test(
    'exact 64 KiB image is accepted; oversized dimensions are not decoded',
    () async {
      final padded = Uint8List(ImageProbeTransport.maximumBytes)
        ..setRange(0, image.length, image);
      adapter.respond = (_) async => ResponseBody.fromBytes(padded, 200);
      expect(
        (await transport.probe(source, ImageProbeCancellation())).status,
        ImageProbeStatus.available,
      );
      final wide = img.encodePng(img.Image(width: 4097, height: 1));
      adapter.respond = (_) async => ResponseBody.fromBytes(wide, 200);
      expect(
        (await transport.probe(source, ImageProbeCancellation())).status,
        ImageProbeStatus.incomplete,
      );
    },
  );

  test(
    'midstream cancellation closes the subscription without a failed result',
    () async {
      final cancellation = ImageProbeCancellation();
      var closed = false;
      late StreamController<Uint8List> stream;
      stream = StreamController<Uint8List>(
        onListen: () {
          stream.add(Uint8List.fromList([1, 2]));
          scheduleMicrotask(cancellation.cancel);
        },
        onCancel: () {
          closed = true;
        },
      );
      adapter.respond = (_) async => ResponseBody(stream.stream, 200);
      expect(
        (await transport.probe(source, cancellation)).status,
        ImageProbeStatus.incomplete,
      );
      await Future<void>.delayed(Duration.zero);
      expect(closed, isTrue);
      expect(adapter.closed, isTrue);
      await stream.close();
    },
  );

  testWidgets(
    'cancellation before headers finishes immediately and discards late data',
    (tester) async {
      final response = Completer<ResponseBody>();
      adapter.respond = (_) => response.future;
      final cancellation = ImageProbeCancellation();
      final future = transport.probe(source, cancellation);
      await tester.pump();
      cancellation.cancel();
      await tester.pump();
      expect((await future).status, ImageProbeStatus.incomplete);
      expect(adapter.closed, isTrue);
      response.complete(ResponseBody.fromBytes(image, 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('five second wall deadline cancels a silent server', (
    tester,
  ) async {
    final response = Completer<ResponseBody>();
    adapter.respond = (_) => response.future;
    final future = transport.probe(source, ImageProbeCancellation());
    await tester.pump(const Duration(seconds: 5));
    expect((await future).status, ImageProbeStatus.timeout);
    expect(adapter.closed, isTrue);
    response.complete(ResponseBody.fromBytes(image, 200));
    await tester.pump();
  });
}

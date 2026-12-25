import 'dart:async';
import 'dart:io' show HandshakeException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_connection.dart';
import 'package:pixivo/features/settings/data/pixiv_service_connection_probe.dart';
import 'package:pixivo/features/settings/domain/service_probe.dart';

void main() {
  final adapters = <_Adapter>[];
  late FutureOr<ResponseBody> Function(RequestOptions) respond;
  PixivServiceConnectionProbe probe([
    PixivConnection connection = const PixivConnection.standard(),
  ]) => PixivServiceConnectionProbe(
    connection,
    adapterFactory: () {
      final adapter = _Adapter(respond);
      adapters.add(adapter);
      return adapter;
    },
  );

  setUp(() {
    adapters.clear();
    respond = (_) => ResponseBody.fromString('', 405);
  });

  test(
    'three isolated anonymous HEADs never follow redirects or send data',
    () async {
      final client = probe();
      respond = (_) => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://alternate.example.invalid/'],
        },
      );
      final results = await Future.wait([
        for (final service in PixivService.values)
          client.check(service, CancellationSignal()),
      ]);
      expect(adapters.map((a) => a.requests.single.uri.toString()), [
        'https://oauth.secure.pixiv.net/',
        'https://app-api.pixiv.net/',
        'https://i.pximg.net/',
      ]);
      for (final adapter in adapters) {
        final request = adapter.requests.single;
        expect(request.method, 'HEAD');
        expect(request.followRedirects, isFalse);
        expect(request.maxRedirects, 0);
        expect(request.headers, isEmpty);
        expect(request.data, isNull);
        expect(adapter.sentBody, isFalse);
        expect(request.connectTimeout, const Duration(seconds: 5));
        expect(request.sendTimeout, request.connectTimeout);
        expect(request.receiveTimeout, request.connectTimeout);
        expect(adapter.closedForcibly, isTrue);
      }
      for (final result in results) {
        expect(result.status, ServiceProbeStatus.responded);
        expect(result.httpStatus, 302);
        expect(result.elapsed, isNotNull);
      }
    },
  );

  test('HTTP responses indicate reachability, with explicit proxy and service errors', () async {
    for (final entry in {
      200: ServiceProbeStatus.responded,
      403: ServiceProbeStatus.responded,
      405: ServiceProbeStatus.responded,
      407: ServiceProbeStatus.proxyAuthentication,
      503: ServiceProbeStatus.serverUnavailable,
    }.entries) {
      respond = (_) => ResponseBody.fromString('', entry.key);
      final result = await probe().check(
        PixivService.oauth,
        CancellationSignal(),
      );
      expect(result.status, entry.value);
      expect(result.httpStatus, entry.key);
    }
  });

  test(
    'transport failures are classified without exposing exception details',
    () async {
      for (final entry in {
        DioExceptionType.connectionError: ServiceProbeStatus.networkFailure,
        DioExceptionType.connectionTimeout: ServiceProbeStatus.timeout,
        DioExceptionType.receiveTimeout: ServiceProbeStatus.timeout,
        DioExceptionType.sendTimeout: ServiceProbeStatus.timeout,
        DioExceptionType.badCertificate: ServiceProbeStatus.certificateFailure,
        DioExceptionType.unknown: ServiceProbeStatus.certificateFailure,
        DioExceptionType.cancel: ServiceProbeStatus.incomplete,
      }.entries) {
        respond = (request) => throw DioException(
          requestOptions: request,
          type: entry.key,
          error: entry.key == DioExceptionType.unknown
              ? HandshakeException('synthetic')
              : null,
          message: 'synthetic error',
        );
        final result = await probe().check(
          PixivService.api,
          CancellationSignal(),
        );
        expect(result.status, entry.value, reason: entry.key.name);
        expect(result.httpStatus, isNull);
        expect(adapters.last.closedForcibly, isTrue);
      }
    },
  );

  test('invalid configuration and pre-cancellation open no adapters', () async {
    final invalid = probe(
      PixivConnection.forBuild(androidDebug: true, emulatorProxyPort: '0'),
    );
    final first = await invalid.check(PixivService.api, CancellationSignal());
    final second = await probe().check(
      PixivService.images,
      CancellationSignal()..cancel(),
    );
    expect(first.status, ServiceProbeStatus.incomplete);
    expect(second.status, ServiceProbeStatus.incomplete);
    expect(adapters, isEmpty);
  });

  for (final cancel in [true, false]) {
    testWidgets(
      'uncooperative request ends on ${cancel ? 'dismissal' : 'five-second budget'}',
      (tester) async {
        final gate = Completer<ResponseBody>();
        respond = (_) => gate.future;
        final cancellation = CancellationSignal();
        final result = probe().check(PixivService.oauth, cancellation);
        // Dio schedules its interceptor chain on the event queue, not just microtasks.
        await tester.pump(Duration.zero);
        expect(adapters.single.requests, hasLength(1));
        if (cancel) {
          cancellation.cancel();
        } else {
          await tester.pump(const Duration(milliseconds: 4999));
          expect(adapters.single.closedForcibly, isFalse);
          await tester.pump(const Duration(milliseconds: 1));
        }
        await tester.pump(Duration.zero);
        expect(
          (await result).status,
          cancel ? ServiceProbeStatus.incomplete : ServiceProbeStatus.timeout,
        );
        expect(adapters.single.closedForcibly, isTrue);
        expect(adapters.single.cancelled, isTrue);
        gate.completeError(StateError('late synthetic error'));
        await tester.pump(Duration.zero);
        expect(adapters.single.requests, hasLength(1));
      },
    );
  }
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final FutureOr<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  bool sentBody = false, closedForcibly = false, cancelled = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    sentBody = requestStream != null;
    cancelFuture?.then((_) => cancelled = true);
    return respond(options);
  }

  @override
  void close({bool force = false}) => closedForcibly = force;
}

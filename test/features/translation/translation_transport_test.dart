import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/translation/data/chat_completions_gateway.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';

class _Adapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions) respond = (_) =>
      ResponseBody.fromString('{"data":[]}', 200);
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  for (final entry in {
    401: TranslationFailure.authentication,
    403: TranslationFailure.permission,
    404: TranslationFailure.modelMissing,
    429: TranslationFailure.rateLimited,
    302: TranslationFailure.network,
    500: TranslationFailure.network,
  }.entries) {
    test(
      'HTTP ${entry.key} gives safe reason without redirects or retry',
      () async {
        final adapter = _Adapter()
          ..respond = (_) =>
              ResponseBody.fromString('synthetic secret echo', entry.key);
        final transport = TranslationDioTransport(
          dio: Dio()..httpClientAdapter = adapter,
        );
        addTearDown(transport.close);
        await expectLater(
          transport.send(
            Uri.parse('https://example.test/v1/models'),
            'GET',
            {},
            null,
            CancellationSignal(),
          ),
          throwsA(
            isA<TranslationException>().having(
              (e) => e.failure,
              'failure',
              entry.value,
            ),
          ),
        );
        expect(adapter.requests.length, 1);
        expect(adapter.requests.single.followRedirects, isFalse);
      },
    );
  }
  test('oversized responses rejected before JSON parsing', () async {
    final adapter = _Adapter()
      ..respond = (_) => ResponseBody.fromBytes(
        Uint8List(ChatCompletionsGateway.maxResponseBytes + 1),
        200,
      );
    final transport = TranslationDioTransport(
      dio: Dio()..httpClientAdapter = adapter,
    );
    addTearDown(transport.close);
    await expectLater(
      transport.send(
        Uri.parse('https://example.test/v1/models'),
        'GET',
        {},
        null,
        CancellationSignal(),
      ),
      throwsA(
        isA<TranslationException>().having(
          (e) => e.failure,
          'failure',
          TranslationFailure.malformed,
        ),
      ),
    );
  });
  test('malformed json normalized without raw body', () async {
    final adapter = _Adapter()
      ..respond = (_) => ResponseBody.fromString('synthetic-not-json', 200);
    final transport = TranslationDioTransport(
      dio: Dio()..httpClientAdapter = adapter,
    );
    addTearDown(transport.close);
    await expectLater(
      transport.send(
        Uri.parse('https://example.test/v1/models'),
        'GET',
        {},
        null,
        CancellationSignal(),
      ),
      throwsA(
        isA<TranslationException>().having(
          (e) => e.toString(),
          'safe',
          isNot(contains('synthetic-not-json')),
        ),
      ),
    );
  });
  test('valid streamed json decoded through bounded transport', () async {
    final adapter = _Adapter();
    final transport = TranslationDioTransport(
      dio: Dio()..httpClientAdapter = adapter,
    );
    addTearDown(transport.close);
    final data = await transport.send(
      Uri.parse('https://example.test/v1/models'),
      'GET',
      {},
      null,
      CancellationSignal(),
    );
    expect(data, {'data': []});
  });
}

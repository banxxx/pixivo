import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate, HttpException, SocketException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_diagnostic.dart';
import 'package:pixivo/core/network/api_retry_policy.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/core/network/pixiv_endpoint.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

TypeMatcher<AppFailure> _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

ResponseBody _response(
  int status, {
  String body = '{}',
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
    ...headers,
  },
);

final class _SessionSource implements ApiSessionSource {
  _SessionSource(this.current);

  @override
  ApiSession? current;
}

typedef _Handler = FutureOr<ResponseBody> Function(
  RequestOptions options,
  Future<void>? cancelFuture,
);

final class _Adapter implements HttpClientAdapter {
  _Handler handler = (_, _) => _response(200);
  final List<RequestOptions> requests = [];
  final List<String?> bodies = [];
  bool closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = requestStream == null
        ? null
        : utf8.decode(await requestStream.expand((chunk) => chunk).toList());
    requests.add(options);
    bodies.add(body);
    return handler(options, cancelFuture);
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

void main() {
  late ApiSession session;
  late _SessionSource sessions;
  late _Adapter adapter;

  setUp(() {
    session = ApiSession(
      accountScope: 'synthetic-account',
      accountEpoch: 4,
      accessToken: 'synthetic-access-placeholder',
    );
    sessions = _SessionSource(session);
    adapter = _Adapter();
  });

  PixivApiClient createClient({
    ApiRetryPolicy? retryPolicy,
    ApiRetryWait? wait,
    DateTime Function()? now,
    void Function(ApiDiagnostic)? diagnostics,
    Map<String, String> compatibilityHeaders = const {},
  }) {
    final client = PixivApiClient(
      sessions: sessions,
      adapter: adapter,
      baseUri: Uri.https('api.example.invalid'),
      retryPolicy: retryPolicy ?? ApiRetryPolicy(maxRetries: 0),
      wait: wait,
      now: now,
      diagnostics: diagnostics,
      compatibilityHeaders: compatibilityHeaders,
    );
    addTearDown(client.close);
    return client;
  }

  group('request encoding and session boundary', () {
    test(
      'original content does not send an empty or invented language header',
      () async {
        final client = createClient(
          compatibilityHeaders: {
            'Accept-Language': ?const AppPreferences(
              contentLanguage: ContentLanguage.original,
            ).acceptLanguage,
          },
        );
        await client.get(PixivEndpoint.search, session: session);
        expect(
          adapter.requests.single.headers.containsKey('Accept-Language'),
          isFalse,
        );
      },
    );
    test(
      'content language reaches API requests as the selected header',
      () async {
        final client = createClient(
          compatibilityHeaders: {'Accept-Language': 'ja'},
        );
        await client.get(PixivEndpoint.search, session: session);
        expect(adapter.requests.single.headers['Accept-Language'], 'ja');
      },
    );
    test('encodes zero and false and omits null query values', () async {
      final client = createClient();
      await client.get(
        PixivEndpoint.search,
        session: session,
        query: {
          'word': 'synthetic & illustration',
          'search_ai_type': 0,
          'enabled': false,
          'omitted': null,
        },
      );

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, PixivEndpoint.search.path);
      expect(request.uri.queryParameters, {
        'word': 'synthetic & illustration',
        'search_ai_type': '0',
        'enabled': 'false',
      });
      expect(request.followRedirects, isFalse);
      expect(request.maxRedirects, 0);
      expect(request.connectTimeout, const Duration(seconds: 15));
      expect(request.receiveTimeout, const Duration(seconds: 30));
    });

    test('preserves an accepted page URI and repeated query values', () async {
      final client = createClient();
      final page = Uri.parse(
        'https://api.example.invalid/v1/illust/recommended'
        '?offset=0&seed%5B%5D=1&seed%5B%5D=2&opaque=a%2Bb+z&flag=false',
      );
      await client.get(
        PixivEndpoint.recommended,
        session: session,
        pageUri: page,
      );

      expect(adapter.requests.single.uri, page);
      expect(adapter.requests.single.uri.query, page.query);
    });

    test(
      'sends scoped authorization and explicit compatibility headers',
      () async {
        final client = createClient(
          compatibilityHeaders: {'User-Agent': 'SyntheticClient/1.0'},
        );
        await client.get(PixivEndpoint.detail, session: session);

        final headers = adapter.requests.single.headers;
        expect(headers['Authorization'], 'Bearer synthetic-access-placeholder');
        expect(headers['User-Agent'], 'SyntheticClient/1.0');
        expect(headers['Accept'], 'application/json');
      },
    );

    test('sends a form body for bookmark writes', () async {
      final client = createClient();
      await client.post(
        PixivEndpoint.addBookmark,
        session: session,
        form: {
          'illust_id': '100000001',
          'restrict': 'private',
          'tags[]': 'night sky',
        },
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.contentType, Headers.formUrlEncodedContentType);
      expect(Uri.splitQueryString(adapter.bodies.single!), {
        'illust_id': '100000001',
        'restrict': 'private',
        'tags[]': 'night sky',
      });
    });

    test('requires a current noninvalidated session', () {
      final client = createClient();
      expect(client.requireSession(), same(session));
      sessions.current = null;
      expect(
        client.requireSession,
        throwsA(_failure(AppFailureKind.authenticationRequired)),
      );
      sessions.current = session;
      session.invalidate();
      expect(
        client.requireSession,
        throwsA(_failure(AppFailureKind.authenticationRequired)),
      );
      expect(adapter.requests, isEmpty);
    });

    test(
      'rejects mixed pagination and query parameters and wrong methods',
      () async {
        final client = createClient();
        expect(
          () => client.get(
            PixivEndpoint.recommended,
            session: session,
            query: {'offset': 0},
            pageUri: Uri.https(
              'api.example.invalid',
              PixivEndpoint.recommended.path,
            ),
          ),
          throwsA(_failure(AppFailureKind.invalidData)),
        );
        expect(
          () => client.get(PixivEndpoint.addBookmark, session: session),
          throwsA(_failure(AppFailureKind.invalidData)),
        );
        await expectLater(
          client.post(PixivEndpoint.detail, session: session),
          throwsA(_failure(AppFailureKind.invalidData)),
        );
        expect(adapter.requests, isEmpty);
      },
    );
  });

  group('protocol failures', () {
    const statuses = {
      400: AppFailureKind.unknown,
      401: AppFailureKind.authenticationRequired,
      403: AppFailureKind.permissionDenied,
      404: AppFailureKind.notFound,
      408: AppFailureKind.timeout,
      429: AppFailureKind.rateLimited,
      500: AppFailureKind.serviceUnavailable,
      503: AppFailureKind.serviceUnavailable,
      304: AppFailureKind.invalidData,
    };
    for (final entry in statuses.entries) {
      test('maps HTTP ${entry.key} without exposing its response', () async {
        final client = createClient();
        adapter.handler = (_, _) => _response(
          entry.key,
          body: 'synthetic-response-that-must-not-escape',
        );

        await expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(
            _failure(entry.value)
                .having((failure) => failure.endpoint, 'endpoint', 'detail')
                .having(
                  (failure) => failure.toString(),
                  'safe representation',
                  isNot(contains('synthetic-response')),
                ),
          ),
        );
        expect(adapter.requests, hasLength(1));
      });
    }

    test('recognizes a business error in an HTTP success', () async {
      final client = createClient(retryPolicy: ApiRetryPolicy());
      adapter.handler = (_, _) => _response(
        200,
        body: '{"error":{"code":"unverified","message":"synthetic"}}',
      );
      await expectLater(
        client.get(PixivEndpoint.recommended, session: session),
        throwsA(_failure(AppFailureKind.unknown)),
      );
      expect(adapter.requests, hasLength(1));
    });

    for (final body in ['', '{invalid', '[]', 'null', 'false']) {
      test(
        'rejects an invalid successful response ${jsonEncode(body)}',
        () async {
          final client = createClient(retryPolicy: ApiRetryPolicy());
          adapter.handler = (_, _) => _response(200, body: body);
          await expectLater(
            client.get(PixivEndpoint.detail, session: session),
            throwsA(_failure(AppFailureKind.invalidData)),
          );
          expect(adapter.requests, hasLength(1));
        },
      );
    }

    test('accepts explicit false or null business error fields', () async {
      final client = createClient();
      for (final body in ['{"error":false}', '{"error":null}']) {
        adapter.handler = (_, _) => _response(200, body: body);
        expect(
          await client.get(PixivEndpoint.detail, session: session),
          jsonDecode(body),
        );
      }
    });

    test(
      'accepts empty successful writes but rejects their business errors',
      () async {
        final client = createClient();
        for (final status in [200, 201, 204]) {
          adapter.handler = (_, _) => _response(status, body: '');
          await client.post(PixivEndpoint.removeBookmark, session: session);
        }
        adapter.handler = (_, _) => _response(200, body: '{"error":true}');
        await expectLater(
          client.post(PixivEndpoint.removeBookmark, session: session),
          throwsA(_failure(AppFailureKind.unknown)),
        );
        expect(adapter.requests, hasLength(4));
      },
    );

    const transportErrors = {
      DioExceptionType.connectionTimeout: AppFailureKind.timeout,
      DioExceptionType.sendTimeout: AppFailureKind.timeout,
      DioExceptionType.receiveTimeout: AppFailureKind.timeout,
      DioExceptionType.transformTimeout: AppFailureKind.invalidData,
      DioExceptionType.connectionError: AppFailureKind.network,
      DioExceptionType.badCertificate: AppFailureKind.unknown,
    };
    for (final entry in transportErrors.entries) {
      test('maps ${entry.key.name} transport failures', () async {
        final client = createClient();
        adapter.handler = (options, _) => throw DioException(
          requestOptions: options,
          type: entry.key,
          message: 'synthetic transport description',
        );
        await expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(_failure(entry.value)),
        );
      });
    }
  });

  group('read retries and rate limits', () {
    test(
      'preserves large server waits and never schedules overflowed values',
      () async {
        for (final status in [429, 503]) {
          final client = createClient(
            retryPolicy: ApiRetryPolicy(maxDelay: unboundedRetryAfter),
            wait: (_, _) async =>
                fail('An unbounded wait cannot be scheduled.'),
          );
          adapter.handler = (_, _) => _response(
            status,
            headers: {
              'retry-after': ['999999999999999999999999999'],
            },
          );
          await expectLater(
            client.get(PixivEndpoint.detail, session: session),
            throwsA(
              isA<AppFailure>().having(
                (failure) => failure.retryAfter,
                'retryAfter',
                unboundedRetryAfter,
              ),
            ),
          );
        }
        expect(adapter.requests, hasLength(2));

        final limitedClient = createClient(retryPolicy: ApiRetryPolicy());
        adapter.handler = (_, _) => _response(
          429,
          headers: {
            'retry-after': ['400000000'],
          },
        );
        await expectLater(
          limitedClient.get(PixivEndpoint.detail, session: session),
          throwsA(
            _failure(AppFailureKind.rateLimited).having(
              (failure) => failure.retryAfter,
              'retryAfter',
              const Duration(seconds: 400000000),
            ),
          ),
        );
      },
    );

    test(
      'maps wrapped stream and decoding failures without exposing details',
      () async {
        final client = createClient();
        final failures = <(Exception, AppFailureKind)>[
          (
            const SocketException('synthetic disconnection'),
            AppFailureKind.network,
          ),
          (
            const HttpException('synthetic truncated body'),
            AppFailureKind.network,
          ),
          (
            const FormatException('synthetic decoding failure'),
            AppFailureKind.invalidData,
          ),
        ];
        for (final (error, kind) in failures) {
          adapter.handler = (options, _) =>
              throw DioException(requestOptions: options, error: error);
          await expectLater(
            client.get(PixivEndpoint.detail, session: session),
            throwsA(_failure(kind)),
          );
        }
      },
    );

    test(
      'limits transient failures to the initial request plus two retries',
      () async {
        final waits = <Duration>[];
        final client = createClient(
          retryPolicy: ApiRetryPolicy(random: () => 1),
          wait: (duration, cancellation) async {
            cancellation.throwIfCancelled();
            waits.add(duration);
          },
        );
        adapter.handler = (_, _) => _response(503);
        await expectLater(
          client.get(PixivEndpoint.recommended, session: session),
          throwsA(_failure(AppFailureKind.serviceUnavailable)),
        );

        expect(adapter.requests, hasLength(3));
        expect(waits, [
          const Duration(milliseconds: 500),
          const Duration(seconds: 1),
        ]);
      },
    );

    test('recovers after a transient network failure', () async {
      final client = createClient(
        retryPolicy: ApiRetryPolicy(),
        wait: (_, cancellation) async => cancellation.throwIfCancelled(),
      );
      adapter.handler = (options, _) {
        if (adapter.requests.length == 1) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return _response(200, body: '{"illusts":[]}');
      };
      expect(await client.get(PixivEndpoint.recommended, session: session), {
        'illusts': [],
      });
      expect(adapter.requests, hasLength(2));
    });

    test('honors seconds and HTTP-date Retry-After values', () async {
      final fixedNow = DateTime.utc(2026, 12, 4, 8);
      for (final (retryAfter, seconds) in [
        ('5', 5),
        (HttpDate.format(fixedNow.add(const Duration(seconds: 8))), 8),
      ]) {
        var now = fixedNow;
        final client = createClient(
          retryPolicy: ApiRetryPolicy(),
          now: () => now,
          wait: (_, _) async => fail('429 must require a manual retry.'),
        );
        var calls = 0;
        adapter.handler = (_, _) {
          calls++;
          return calls == 1
              ? _response(
                  429,
                  headers: {
                    'retry-after': [retryAfter],
                  },
                )
              : _response(200);
        };
        await expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(
            _failure(AppFailureKind.rateLimited).having(
              (e) => e.retryNotBefore,
              'deadline',
              fixedNow.add(Duration(seconds: seconds)),
            ),
          ),
        );
        await expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(_failure(AppFailureKind.rateLimited)),
        );
        expect(calls, 1);
        now = now.add(Duration(seconds: seconds));
        await client.get(PixivEndpoint.detail, session: session);
        expect(calls, 2);
      }
    });

    test('Z2 blocks same endpoint query and page bypass but permits other endpoints', () async {
      final client = createClient(retryPolicy: ApiRetryPolicy());
      adapter.handler = (_, _) => _response(
        429,
        headers: {
          'retry-after': ['42'],
        },
      );
      await expectLater(
        client.get(PixivEndpoint.recommended, session: session),
        throwsA(_failure(AppFailureKind.rateLimited)),
      );
      adapter.handler = (_, _) => _response(200);
      await expectLater(
        client.get(
          PixivEndpoint.recommended,
          session: session,
          query: {'content_type': 'manga'},
        ),
        throwsA(_failure(AppFailureKind.rateLimited)),
      );
      await expectLater(
        client.get(
          PixivEndpoint.recommended,
          session: session,
          pageUri: Uri.parse(
            'https://api.example.invalid/v1/illust/recommended?offset=30',
          ),
        ),
        throwsA(_failure(AppFailureKind.rateLimited)),
      );
      expect(adapter.requests, hasLength(1));
      await client.get(PixivEndpoint.ranking, session: session);
      expect(adapter.requests, hasLength(2));
    });

    test('Z2 replacement session cannot inherit an old session wait', () async {
      final client = createClient();
      adapter.handler = (_, _) => _response(
        429,
        headers: {
          'retry-after': ['42'],
        },
      );
      await expectLater(
        client.get(PixivEndpoint.recommended, session: session),
        throwsA(_failure(AppFailureKind.rateLimited)),
      );
      final replacement = ApiSession(
        accountScope: 'synthetic-other',
        accountEpoch: 5,
        accessToken: 'synthetic-placeholder',
      );
      sessions.current = replacement;
      adapter.handler = (_, _) => _response(200);
      await client.get(PixivEndpoint.recommended, session: replacement);
      expect(adapter.requests, hasLength(2));
    });

    test(
      'Z2 past and zero waits remain manual without automatic transport replay',
      () async {
        final now = DateTime.utc(2026, 12, 9);
        for (final value in [
          '0',
          HttpDate.format(now.subtract(const Duration(seconds: 10))),
        ]) {
          final client = createClient(
            retryPolicy: ApiRetryPolicy(),
            now: () => now,
            wait: (_, _) async => fail('No automatic 429 retry.'),
          );
          adapter.handler = (_, _) => _response(
            429,
            headers: {
              'retry-after': [value],
            },
          );
          await expectLater(
            client.get(PixivEndpoint.detail, session: session),
            throwsA(
              _failure(AppFailureKind.rateLimited)
                  .having((e) => e.retryNotBefore, 'expired deadline', now),
            ),
          );
        }
        expect(adapter.requests, hasLength(2));
      },
    );

    test(
      'Z2 write waits block repeat submission without scheduling any replay',
      () async {
        final client = createClient(retryPolicy: ApiRetryPolicy());
        adapter.handler = (_, _) => _response(
          429,
          headers: {
            'retry-after': ['42'],
          },
        );
        for (var i = 0; i < 2; i++) {
          await expectLater(
            client.post(PixivEndpoint.addBookmark, session: session),
            throwsA(_failure(AppFailureKind.rateLimited)),
          );
        }
        expect(adapter.requests, hasLength(1));
      },
    );

    for (final value in <String?>[null, 'not-a-date', '-1', '1.5']) {
      test('does not retry 429 without a valid server wait $value', () async {
        final client = createClient(retryPolicy: ApiRetryPolicy());
        adapter.handler = (_, _) => _response(
          429,
          headers: value == null
              ? {}
              : {
                  'retry-after': [value],
                },
        );
        await expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(
            _failure(AppFailureKind.rateLimited)
                .having((failure) => failure.retryAfter, 'retryAfter', isNull),
          ),
        );
        expect(adapter.requests, hasLength(1));
      });
    }

    test('returns a long server wait instead of retrying earlier', () async {
      final client = createClient(retryPolicy: ApiRetryPolicy());
      adapter.handler = (_, _) => _response(
        429,
        headers: {
          'retry-after': ['120'],
        },
      );
      await expectLater(
        client.get(PixivEndpoint.detail, session: session),
        throwsA(
          _failure(AppFailureKind.rateLimited).having(
            (failure) => failure.retryAfter,
            'retryAfter',
            const Duration(seconds: 120),
          ),
        ),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('does not automatically repeat a failed write', () async {
      final client = createClient(
        retryPolicy: ApiRetryPolicy(),
        wait: (_, _) async => fail('A write must not enter retry wait.'),
      );
      adapter.handler = (_, _) => _response(503);
      await expectLater(
        client.post(PixivEndpoint.addBookmark, session: session),
        throwsA(_failure(AppFailureKind.serviceUnavailable)),
      );
      adapter.handler = (options, _) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
      await expectLater(
        client.post(PixivEndpoint.removeBookmark, session: session),
        throwsA(_failure(AppFailureKind.timeout)),
      );
      expect(adapter.requests, hasLength(2));
    });
  });

  group('origin and redirect validation', () {
    const invalidPages = [
      'http://api.example.invalid/v1/illust/recommended',
      'https://other.example.invalid/v1/illust/recommended',
      'https://api.example.invalid.attacker.invalid/v1/illust/recommended',
      'https://api.example.invalid:8443/v1/illust/recommended',
      'https://user@api.example.invalid/v1/illust/recommended',
      'https://api.example.invalid/v1/illust/recommended#fragment',
      'https://api.example.invalid/v1/illust/ranking',
    ];
    for (var index = 0; index < invalidPages.length; index++) {
      test(
        'rejects an untrusted page URI case $index before sending',
        () async {
          final client = createClient();
          await expectLater(
            client.get(
              PixivEndpoint.recommended,
              session: session,
              pageUri: Uri.parse(invalidPages[index]),
            ),
            throwsA(_failure(AppFailureKind.invalidData)),
          );
          expect(adapter.requests, isEmpty);
        },
      );
    }

    test(
      'follows a same-origin redirect to the registered read endpoint',
      () async {
        final client = createClient();
        adapter.handler = (_, _) => adapter.requests.length == 1
            ? _response(
                302,
                headers: {
                  'location': ['?offset=7&opaque=a%2Bb'],
                },
              )
            : _response(200, body: '{"illusts":[]}');

        expect(await client.get(PixivEndpoint.recommended, session: session), {
          'illusts': [],
        });
        expect(adapter.requests, hasLength(2));
        expect(adapter.requests.last.uri.query, 'offset=7&opaque=a%2Bb');
        expect(
          adapter.requests.last.headers['Authorization'],
          'Bearer synthetic-access-placeholder',
        );
      },
    );

    for (final destination in [
      'https://other.example.invalid/v1/illust/recommended',
      'http://api.example.invalid/v1/illust/recommended',
      '/v1/illust/ranking',
    ]) {
      test(
        'rejects redirect outside the accepted origin and endpoint $destination',
        () async {
          final client = createClient();
          adapter.handler = (_, _) => _response(
            307,
            headers: {
              'location': [destination],
            },
          );
          await expectLater(
            client.get(PixivEndpoint.recommended, session: session),
            throwsA(_failure(AppFailureKind.invalidData)),
          );
          expect(adapter.requests, hasLength(1));
        },
      );
    }

    test('bounds same-endpoint redirect loops', () async {
      final client = createClient(retryPolicy: ApiRetryPolicy());
      adapter.handler = (_, _) => _response(
        302,
        headers: {
          'location': [PixivEndpoint.recommended.path],
        },
      );
      await expectLater(
        client.get(PixivEndpoint.recommended, session: session),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(adapter.requests, hasLength(3));
    });

    test('rejects missing and ambiguous redirect locations', () async {
      final client = createClient();
      for (final locations in <List<String>>[
        [],
        [''],
        ['?a=1', '?a=2'],
      ]) {
        adapter.handler = (_, _) => _response(
          302,
          headers: locations.isEmpty ? {} : {'location': locations},
        );
        await expectLater(
          client.get(PixivEndpoint.recommended, session: session),
          throwsA(_failure(AppFailureKind.invalidData)),
        );
      }
      expect(adapter.requests, hasLength(3));
    });

    test('does not follow a write redirect', () async {
      final client = createClient();
      adapter.handler = (_, _) => _response(
        307,
        headers: {
          'location': [PixivEndpoint.addBookmark.path],
        },
      );
      await expectLater(
        client.post(PixivEndpoint.addBookmark, session: session),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('restricts origins and compatibility header configuration', () {
      for (final origin in [
        'http://api.example.invalid',
        'https://api.example.invalid/path',
        'https://api.example.invalid?query=1',
      ]) {
        expect(
          () => PixivApiClient(
            sessions: sessions,
            adapter: adapter,
            baseUri: Uri.parse(origin),
          ),
          throwsArgumentError,
        );
      }
      for (final headers in [
        {'Authorization': 'synthetic-header'},
        {'Referer': 'https://images.example.invalid'},
        {'User-Agent': 'synthetic\r\nInjected: header'},
      ]) {
        expect(
          () => createClient(compatibilityHeaders: headers),
          throwsArgumentError,
        );
      }
    });
  });

  group('cancellation and stale sessions', () {
    test('does not send an already-cancelled request', () async {
      final client = createClient();
      final cancellation = CancellationSignal()..cancel();
      await expectLater(
        client.get(
          PixivEndpoint.detail,
          session: session,
          cancellation: cancellation,
        ),
        throwsA(isA<RequestCancelled>()),
      );
      expect(adapter.requests, isEmpty);
    });

    test('cancels an in-flight adapter request without retrying', () async {
      final started = Completer<void>();
      final pending = Completer<ResponseBody>();
      final adapterCancelled = Completer<void>();
      adapter.handler = (_, cancelFuture) {
        cancelFuture!.then((_) => adapterCancelled.complete());
        started.complete();
        return pending.future;
      };
      final client = createClient(retryPolicy: ApiRetryPolicy());
      final cancellation = CancellationSignal();
      final assertion = expectLater(
        client.get(
          PixivEndpoint.detail,
          session: session,
          cancellation: cancellation,
        ),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      cancellation.cancel();
      await assertion;
      await adapterCancelled.future;
      pending.complete(_response(200));
      expect(adapter.requests, hasLength(1));
    });

    test('cancels the default retry wait promptly', () async {
      final failedAttempt = Completer<void>();
      final client = createClient(
        retryPolicy: ApiRetryPolicy(
          initialDelay: const Duration(seconds: 30),
          random: () => 1,
        ),
        diagnostics: (_) {
          if (!failedAttempt.isCompleted) failedAttempt.complete();
        },
      );
      adapter.handler = (_, _) => _response(503);
      final cancellation = CancellationSignal();
      final assertion = expectLater(
        client.get(
          PixivEndpoint.detail,
          session: session,
          cancellation: cancellation,
        ),
        throwsA(isA<RequestCancelled>()),
      );
      await failedAttempt.future;
      cancellation.cancel();
      await assertion;
      expect(adapter.requests, hasLength(1));
    });

    test('session invalidation cancels a pending response', () async {
      final started = Completer<void>();
      final pending = Completer<ResponseBody>();
      adapter.handler = (_, _) {
        started.complete();
        return pending.future;
      };
      final client = createClient();
      final assertion = expectLater(
        client.get(PixivEndpoint.detail, session: session),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      session.invalidate();
      await assertion;
      pending.complete(_response(200));
      expect(client.isCurrent(session), isFalse);
    });

    test('ignores a late response from a replaced session', () async {
      final started = Completer<void>();
      final pending = Completer<ResponseBody>();
      adapter.handler = (_, _) {
        started.complete();
        return pending.future;
      };
      final client = createClient();
      final assertion = expectLater(
        client.get(PixivEndpoint.detail, session: session),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      final replacement = ApiSession(
        accountScope: 'synthetic-replacement',
        accountEpoch: 5,
        accessToken: 'synthetic-replacement-placeholder',
      );
      sessions.current = replacement;
      pending.complete(_response(200));
      await assertion;
      expect(client.requireSession(), same(replacement));
      adapter.handler = (_, _) => _response(200);
      await client.get(PixivEndpoint.detail, session: replacement);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer synthetic-replacement-placeholder',
      );
    });

    test(
      'closing the client cancels pending work and future requests',
      () async {
        final started = Completer<void>();
        final pending = Completer<ResponseBody>();
        adapter.handler = (_, _) {
          started.complete();
          return pending.future;
        };
        final client = createClient();
        final assertion = expectLater(
          client.get(PixivEndpoint.detail, session: session),
          throwsA(isA<RequestCancelled>()),
        );
        await started.future;
        client.close();
        await assertion;
        pending.complete(_response(200));
        expect(adapter.closed, isTrue);
        expect(client.requireSession, throwsA(isA<RequestCancelled>()));
      },
    );
  });

  group('diagnostics', () {
    test('reports only endpoint and request outcome fields', () async {
      final diagnostics = <ApiDiagnostic>[];
      final client = createClient(diagnostics: diagnostics.add);
      adapter.handler = (_, _) =>
          _response(403, body: 'synthetic-private-body');
      await expectLater(
        client.get(
          PixivEndpoint.search,
          session: session,
          query: {'word': 'synthetic-private-search'},
        ),
        throwsA(_failure(AppFailureKind.permissionDenied)),
      );

      final event = diagnostics.single;
      expect(event.endpoint, PixivEndpoint.search);
      expect(event.attempt, 1);
      expect(event.statusCode, 403);
      expect(event.failureKind, AppFailureKind.permissionDenied);
      expect(event.cancelled, isFalse);
      expect(event.elapsed.isNegative, isFalse);
      expect(event.toString(), isNot(contains('synthetic')));
    });

    test('a failing diagnostic sink cannot repeat or fail a write', () async {
      var reported = 0;
      final client = createClient(
        retryPolicy: ApiRetryPolicy(),
        diagnostics: (_) {
          reported++;
          throw StateError('synthetic sink failure');
        },
      );
      await client.post(PixivEndpoint.addBookmark, session: session);
      adapter.handler = (_, _) => _response(403);
      await expectLater(
        client.post(PixivEndpoint.removeBookmark, session: session),
        throwsA(_failure(AppFailureKind.permissionDenied)),
      );
      expect(adapter.requests, hasLength(2));
      expect(reported, 2);
    });
  });
}

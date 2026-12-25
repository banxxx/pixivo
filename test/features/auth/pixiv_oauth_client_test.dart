import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';
import 'package:pixivo/features/auth/data/pixiv_oauth_client.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);
  final verifier = 'synthetic-${'v' * 40}';
  const configuration = PixivAuthConfiguration(
    clientId: 'synthetic-client',
    clientSecret: 'synthetic-secret',
    userAgent: 'SyntheticPixivo/1.0',
  );
  late _Adapter adapter;

  setUp(() => adapter = _Adapter());

  PixivOAuthClient client({
    PixivAuthConfiguration config = configuration,
    DateTime Function()? clock,
  }) {
    final result = PixivOAuthClient(
      configuration: config,
      adapter: adapter,
      now: clock ?? () => now,
    );
    addTearDown(result.close);
    return result;
  }

  Future<SessionRecord> exchange(
    PixivOAuthClient transport, {
    CancellationSignal? cancellation,
  }) => transport.exchangeCode(
    code: 'synthetic-code',
    codeVerifier: verifier,
    cancellation: cancellation,
  );

  test('configuration rejects empty, template and injected values', () {
    for (final value in [
      '',
      ' ',
      'REPLACE_LOCALLY',
      'YOUR_CLIENT_ID',
      '<client secret>',
      'placeholder',
      '...',
      'synthetic\r\ninjected',
      'synthetic\u0000invalid',
    ]) {
      expect(
        PixivAuthConfiguration(
          clientId: value,
          clientSecret: 'synthetic-secret',
        ).isConfigured,
        isFalse,
      );
      expect(
        PixivAuthConfiguration(
          clientId: 'synthetic-client',
          clientSecret: value,
        ).isConfigured,
        isFalse,
      );
    }
    expect(configuration.isConfigured, isTrue);
    expect(configuration.toString(), 'PixivAuthConfiguration');
  });

  test('missing configuration fails before starting transport', () async {
    final transport = client(
      config: const PixivAuthConfiguration(clientId: '', clientSecret: ''),
    );
    await expectLater(
      exchange(transport),
      _failure(AppFailureKind.permissionDenied),
    );
    expect(adapter.requests, isEmpty);
  });

  test('authorization code is exchanged as a single form POST', () async {
    final record = await exchange(client());
    final request = adapter.requests.single;
    expect(request.uri, Uri.https('oauth.secure.pixiv.net', '/auth/token'));
    expect(request.method, 'POST');
    expect(request.contentType, Headers.formUrlEncodedContentType);
    expect(request.followRedirects, isFalse);
    expect(request.maxRedirects, 0);
    expect(request.headers['Authorization'], isNull);
    expect(request.headers['User-Agent'], 'SyntheticPixivo/1.0');
    expect(_form(adapter.bodies.single), {
      'client_id': 'synthetic-client',
      'client_secret': 'synthetic-secret',
      'include_policy': 'true',
      'grant_type': 'authorization_code',
      'code': 'synthetic-code',
      'code_verifier': verifier,
      'redirect_uri': configuration.tokenRedirectUri.toString(),
    });
    expect(record.accountId, '200000001');
    expect(record.accessToken, 'synthetic-access');
    expect(record.refreshToken, 'synthetic-refresh');
    expect(record.expiresAt, now.add(const Duration(hours: 1)));
    expect(record.expiresAt.isUtc, isTrue);
  });

  test('special characters survive form encoding', () async {
    const config = PixivAuthConfiguration(
      clientId: 'synthetic+client&part',
      clientSecret: 'synthetic=secret/part+',
    );
    await client(
      config: config,
    ).exchangeCode(code: 'synthetic+code&part=value', codeVerifier: verifier);
    final form = _form(adapter.bodies.single);
    expect(form['client_id'], config.clientId);
    expect(form['client_secret'], config.clientSecret);
    expect(form['code'], 'synthetic+code&part=value');
  });

  test(
    'legacy response wrapper and integer account IDs are accepted',
    () async {
      adapter.respond = (_) => _response(200, {
        'response': {
          ..._payload(),
          'user': {'id': 200000001},
        },
      });
      final record = await exchange(client());
      expect(record.accountId, '200000001');
    },
  );

  test(
    'matching top-level and wrapped responses produce one validated session',
    () async {
      adapter.respond = (_) => _response(200, {
        ..._payload(),
        'response': {
          ..._payload(),
          'token_type': 'Bearer',
          'user': {'id': 200000001},
        },
      });
      final record = await exchange(client());
      expect(record.accountId, '200000001');
      expect(record.expiresAt, now.add(const Duration(hours: 1)));
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'conflicting duplicates never pick the preferred credential or identity',
    () async {
      final transport = client();
      for (final replacement in [
        {'access_token': 'synthetic-other-access'},
        {'refresh_token': 'synthetic-other-refresh'},
        {'token_type': 'mac'},
        {'expires_in': 3599},
        {'expires_in': 3600.0},
        {
          'user': {'id': '200000099'},
        },
        {'user': null},
      ]) {
        adapter.respond = (_) => _response(200, {
          ..._payload(),
          ...replacement,
          'response': _payload(),
        });
        await expectLater(
          exchange(transport),
          _diagnostic(AuthFailureReason.conflict, 200),
        );
      }
      expect(adapter.requests, hasLength(7));
    },
  );

  test(
    'never combine two incomplete responses or accept wrapped errors',
    () async {
      final transport = client();
      adapter.respond = (_) => _response(200, {
        ..._payload(),
        'response': _payload()..remove('user'),
      });
      await expectLater(
        exchange(transport),
        _diagnostic(AuthFailureReason.conflict, 200),
      );
      for (final flags in [
        {'has_error': true},
        {
          'errors': {'system': 'synthetic private detail'},
        },
        {
          'errors': ['synthetic private detail'],
        },
      ]) {
        adapter.respond = (_) => _response(200, {
          ..._payload(),
          'response': {..._payload(), ...flags},
        });
        await expectLater(
          exchange(transport),
          _diagnostic(AuthFailureReason.rejected, 200),
        );
      }
    },
  );

  test(
    'mirrored refresh keeps omitted fields and rejects an identity change',
    () async {
      final previous = _previous(now);
      final transport = client();
      final payload = _payload()
        ..remove('user')
        ..remove('refresh_token');
      adapter.respond = (_) =>
          _response(200, {...payload, 'response': payload});
      final record = await transport.refresh(previous);
      expect(record.accountId, previous.accountId);
      expect(record.refreshToken, previous.refreshToken);
      final rotated = {
        ..._payload(),
        'user': {'id': 200000099},
      };
      adapter.respond = (_) =>
          _response(200, {...rotated, 'response': rotated});
      await expectLater(
        transport.refresh(previous),
        _diagnostic(AuthFailureReason.account, 200),
      );
    },
  );

  test(
    'refresh sends the previous grant and returns a full rotation',
    () async {
      final previous = _previous(now);
      adapter.respond = (_) => _response(200, {
        ..._payload(),
        'access_token': 'synthetic-rotated-access',
        'refresh_token': 'synthetic-rotated-refresh',
      });
      final record = await client().refresh(previous);
      expect(_form(adapter.bodies.single), {
        'client_id': 'synthetic-client',
        'client_secret': 'synthetic-secret',
        'include_policy': 'true',
        'grant_type': 'refresh_token',
        'refresh_token': 'synthetic-old-refresh',
      });
      expect(record.accessToken, 'synthetic-rotated-access');
      expect(record.refreshToken, 'synthetic-rotated-refresh');
      expect(record.accountId, previous.accountId);
      expect(previous.refreshToken, 'synthetic-old-refresh');
    },
  );

  test(
    'refresh can retain omitted refresh credential and account metadata',
    () async {
      final payload = _payload()
        ..remove('refresh_token')
        ..remove('user');
      adapter.respond = (_) => _response(200, payload);
      final previous = _previous(now);
      final record = await client().refresh(previous);
      expect(record.refreshToken, previous.refreshToken);
      expect(record.accountId, previous.accountId);
    },
  );

  test(
    'refresh rejects account changes and explicitly malformed metadata',
    () async {
      final transport = client();
      for (final replacement in [
        {
          'user': {'id': '200000099'},
        },
        {'user': null},
        {'user': <String, Object?>{}},
        {'refresh_token': null},
        {'refresh_token': ''},
      ]) {
        adapter.respond = (_) =>
            _response(200, {..._payload(), ...replacement});
        await expectLater(
          transport.refresh(_previous(now)),
          _failure(AppFailureKind.invalidData),
        );
      }
    },
  );

  test('malformed successful responses never create a session', () async {
    final transport = client();
    final payloads = <Object?>[
      null,
      [],
      {},
      {'response': null},
      {'response': _payload(), 'access_token': 'synthetic-ambiguous'},
      {..._payload(), 'access_token': null},
      {..._payload(), 'access_token': ''},
      {..._payload(), 'access_token': 'synthetic\ninjected'},
      {..._payload(), 'refresh_token': false},
      {..._payload(), 'token_type': 'mac'},
      {..._payload(), 'token_type': null},
      {..._payload(), 'expires_in': 0},
      {..._payload(), 'expires_in': -1},
      {..._payload(), 'expires_in': 3600.0},
      {..._payload(), 'expires_in': '3600'},
      {..._payload(), 'expires_in': 9223372036854775807},
      {
        ..._payload(),
        'user': {'id': ''},
      },
      {
        ..._payload(),
        'user': {'id': 0},
      },
      {
        ..._payload(),
        'user': {'id': false},
      },
    ];
    for (final payload in payloads) {
      adapter.respond = (_) => _response(200, payload);
      await expectLater(
        exchange(transport),
        _failure(AppFailureKind.invalidData),
      );
    }
  });

  test(
    'an exchange requires both refresh credential and account identity',
    () async {
      final transport = client();
      for (final key in ['user', 'refresh_token']) {
        final payload = _payload()..remove(key);
        adapter.respond = (_) => _response(200, payload);
        await expectLater(
          exchange(transport),
          _failure(AppFailureKind.invalidData),
        );
      }
    },
  );

  test(
    'a delayed response cannot return already expired credentials',
    () async {
      var clock = now;
      adapter.respond = (_) {
        clock = now.add(const Duration(minutes: 2));
        return _response(200, {..._payload(), 'expires_in': 30});
      };
      await expectLater(
        exchange(client(clock: () => clock)),
        _failure(AppFailureKind.timeout, stage: TimeoutStage.expired),
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test('invalid PKCE input is rejected before any request', () async {
    final transport = client();
    for (final invalid in [
      '',
      'short',
      'x' * 129,
      'x' * 42 + '/',
      'x' * 42 + '\n',
    ]) {
      await expectLater(
        transport.exchangeCode(code: 'synthetic-code', codeVerifier: invalid),
        _failure(AppFailureKind.invalidData),
      );
    }
    for (final code in ['', ' ', 'synthetic\r\ninjected']) {
      await expectLater(
        transport.exchangeCode(code: code, codeVerifier: verifier),
        _failure(AppFailureKind.invalidData),
      );
    }
    expect(adapter.requests, isEmpty);
  });

  test('explicit invalid grant is the only grant-revocation signal', () async {
    final transport = client();
    for (final status in [200, 400, 401]) {
      adapter.respond = (_) => _response(status, {
        'error': 'invalid_grant',
        'error_description': 'synthetic detail stays internal',
      });
      await expectLater(
        transport.refresh(_previous(now)),
        _failure(AppFailureKind.authenticationRequired),
      );
    }
    expect(adapter.requests, hasLength(3));
  });

  test('client configuration errors do not revoke the user grant', () async {
    final transport = client();
    for (final error in [
      'invalid_client',
      'unauthorized_client',
      'invalid_scope',
    ]) {
      adapter.respond = (_) => _response(400, {'error': error});
      await expectLater(
        transport.refresh(_previous(now)),
        _failure(AppFailureKind.permissionDenied),
      );
    }
    adapter.respond = (_) => _response(401, null);
    await expectLater(
      transport.refresh(_previous(now)),
      _failure(AppFailureKind.permissionDenied),
    );
  });

  test(
    'unknown business errors remain safe without a session or retry',
    () async {
      final transport = client();
      for (final data in [
        {'error': 'synthetic-new-error'},
        {
          'error': {'message': 'synthetic private detail'},
        },
        {
          'has_error': true,
          'errors': {
            'system': {'code': 12345},
          },
        },
        {
          'response': {'error': 'synthetic-error'},
        },
      ]) {
        adapter.respond = (_) => _response(200, data);
        await expectLater(
          exchange(transport),
          _failure(AppFailureKind.unknown),
        );
      }
      expect(adapter.requests, hasLength(4));
    },
  );

  test(
    'HTTP failures keep their category and never retry an exchange',
    () async {
      final transport = client();
      for (final entry in {
        403: AppFailureKind.permissionDenied,
        404: AppFailureKind.notFound,
        408: AppFailureKind.timeout,
        429: AppFailureKind.rateLimited,
        503: AppFailureKind.serviceUnavailable,
      }.entries) {
        adapter.respond = (_) =>
            ResponseBody.fromString('synthetic non-JSON body', entry.key);
        final count = adapter.requests.length;
        await expectLater(
          exchange(transport),
          _failure(
            entry.value,
            stage: entry.key == 408 ? TimeoutStage.server : null,
          ),
        );
        expect(adapter.requests, hasLength(count + 1));
      }
    },
  );

  test('redirects never forward credentials to any destination', () async {
    final transport = client();
    for (final status in [301, 302, 303, 307, 308]) {
      adapter.respond = (_) => ResponseBody.fromString(
        '',
        status,
        headers: {
          'location': ['https://untrusted.example.invalid/token'],
        },
      );
      await expectLater(
        exchange(transport),
        _failure(AppFailureKind.invalidData),
      );
    }
    expect(adapter.requests, hasLength(5));
    expect(
      adapter.requests.every(
        (request) => request.uri == configuration.tokenEndpoint,
      ),
      isTrue,
    );
  });

  test(
    'OAuth errors expose only a predefined reason and response status',
    () async {
      final transport = client();
      for (final entry in [
        (400, {'error': 'invalid_request'}, AuthFailureReason.request),
        (400, {'error': 'invalid_client'}, AuthFailureReason.client),
        (400, {'error': 'invalid_grant'}, AuthFailureReason.grant),
        (400, {'error': 'synthetic-other'}, AuthFailureReason.http),
        (407, null, AuthFailureReason.proxy),
        (302, null, AuthFailureReason.redirect),
        (200, {'has_error': true}, AuthFailureReason.rejected),
        (
          200,
          {
            'error': {'message': 'synthetic private detail'},
          },
          AuthFailureReason.rejected,
        ),
        (200, <String, Object?>{}, AuthFailureReason.fields),
        (
          200,
          {..._payload(), 'expires_in': 'invalid'},
          AuthFailureReason.lifetime,
        ),
        (200, _payload()..remove('user'), AuthFailureReason.account),
      ]) {
        adapter.respond = (_) => _response(entry.$1, entry.$2);
        await expectLater(exchange(transport), _diagnostic(entry.$3, entry.$1));
      }
      adapter.respond = (_) =>
          ResponseBody.fromString('<html>synthetic</html>', 200);
      await expectLater(
        exchange(transport),
        _diagnostic(AuthFailureReason.json, 200),
      );
    },
  );

  test(
    'unrecognized error objects do not mask an HTTP failure or revoke a grant',
    () async {
      final transport = client();
      for (final entry in {
        401: AppFailureKind.permissionDenied,
        403: AppFailureKind.permissionDenied,
        408: AppFailureKind.timeout,
        429: AppFailureKind.rateLimited,
        503: AppFailureKind.serviceUnavailable,
      }.entries) {
        adapter.respond = (_) => _response(entry.key, {
          'error': {'message': 'synthetic private detail'},
        });
        await expectLater(
          transport.refresh(_previous(now)),
          _failure(
            entry.value,
            stage: entry.key == 408 ? TimeoutStage.server : null,
          ),
        );
      }
      expect(adapter.requests, hasLength(5));
    },
  );

  test(
    'TLS handshake and certificate errors are distinct from HTTP errors',
    () async {
      final transport = client();
      for (final type in [
        DioExceptionType.badCertificate,
        DioExceptionType.unknown,
        DioExceptionType.connectionError,
      ]) {
        adapter.respond = (request) => throw DioException(
          requestOptions: request,
          type: type,
          error: type == DioExceptionType.badCertificate
              ? null
              : HandshakeException('synthetic private detail'),
        );
        await expectLater(
          exchange(transport),
          _diagnostic(AuthFailureReason.tls, null),
        );
      }
      expect(adapter.requests, hasLength(3));
    },
  );

  test(
    'transport failures expose a safe category with a single attempt',
    () async {
      final transport = client();
      for (final entry in {
        DioExceptionType.connectionError: AppFailureKind.network,
        DioExceptionType.connectionTimeout: AppFailureKind.timeout,
        DioExceptionType.sendTimeout: AppFailureKind.timeout,
        DioExceptionType.receiveTimeout: AppFailureKind.timeout,
        DioExceptionType.badCertificate: AppFailureKind.unknown,
      }.entries) {
        adapter.respond = (request) => throw DioException(
          requestOptions: request,
          type: entry.key,
          message: 'synthetic detail must not escape',
        );
        final count = adapter.requests.length;
        final stage = switch (entry.key) {
          DioExceptionType.connectionTimeout => TimeoutStage.connect,
          DioExceptionType.sendTimeout => TimeoutStage.send,
          DioExceptionType.receiveTimeout => TimeoutStage.receive,
          _ => null,
        };
        await expectLater(
          exchange(transport),
          _failure(entry.value, stage: stage),
        );
        expect(adapter.requests, hasLength(count + 1));
      }
    },
  );

  test('decode failure retains only the HTTP status and category', () async {
    adapter.respond = (request) => throw DioException(
      requestOptions: request,
      response: Response<String>(
        requestOptions: request,
        statusCode: 200,
        data: 'synthetic response detail',
      ),
      error: const FormatException('synthetic decode error'),
    );
    await expectLater(
      exchange(client()),
      _diagnostic(AuthFailureReason.json, 200),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('cancellation before sending does not reach the adapter', () async {
    final cancellation = CancellationSignal()..cancel();
    await expectLater(
      exchange(client(), cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    expect(adapter.requests, isEmpty);
  });

  test('cancellation discards an uncooperative late token response', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (_) {
      started.complete();
      return response.future;
    };
    final cancellation = CancellationSignal();
    final result = expectLater(
      exchange(client(), cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    await started.future;
    cancellation.cancel();
    await result.timeout(const Duration(seconds: 1));
    response.complete(_response(200, _payload()));
    await Future<void>.delayed(Duration.zero);
    expect(adapter.requests, hasLength(1));
  });

  test(
    'closing cancels an active request and prevents subsequent work',
    () async {
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      adapter.respond = (_) {
        started.complete();
        return response.future;
      };
      final transport = client();
      final result = expectLater(
        exchange(transport),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      transport.close();
      await result.timeout(const Duration(seconds: 1));
      await expectLater(exchange(transport), throwsA(isA<RequestCancelled>()));
      response.completeError(StateError('synthetic late adapter failure'));
      await Future<void>.delayed(Duration.zero);
      expect(adapter.requests, hasLength(1));
    },
  );
}

SessionRecord _previous(DateTime now) => SessionRecord(
  accountId: '200000001',
  accessToken: 'synthetic-old-access',
  refreshToken: 'synthetic-old-refresh',
  expiresAt: now,
);

Map<String, Object?> _payload() => {
  'access_token': 'synthetic-access',
  'refresh_token': 'synthetic-refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': {'id': '200000001'},
};

Map<String, String> _form(String body) => Uri.splitQueryString(body);

ResponseBody _response(int status, Object? data) => ResponseBody.fromString(
  jsonEncode(data),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Matcher _diagnostic(AuthFailureReason reason, int? status) => throwsA(
  isA<AppFailure>()
      .having((failure) => failure.authReason, 'reason', reason)
      .having((failure) => failure.httpStatus, 'status', status)
      .having((failure) => failure.endpoint, 'no raw endpoint', isNull)
      .having(
        (failure) => failure.toString(),
        'safe error',
        isNot(contains('synthetic')),
      ),
);

Matcher _failure(AppFailureKind kind, {TimeoutStage? stage}) => throwsA(
  isA<AppFailure>()
      .having((failure) => failure.kind, 'kind', kind)
      .having((failure) => failure.timeoutStage, 'timeout stage', stage)
      .having(
        (failure) => failure.toString(),
        'safe message',
        isNot(contains('synthetic')),
      ),
);

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final bodies = <String>[];
  FutureOr<ResponseBody> Function(RequestOptions)? respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    bodies.add(
      requestStream == null
          ? ''
          : await utf8.decoder.bind(requestStream).join(),
    );
    return respond?.call(options) ?? _response(200, _payload());
  }

  @override
  void close({bool force = false}) {}
}

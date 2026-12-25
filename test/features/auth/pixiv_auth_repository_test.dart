import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_repository.dart';
import 'package:pixivo/features/auth/data/pixiv_oauth_client.dart';
import 'package:pixivo/features/auth/data/pkce_challenge.dart';
import 'package:pixivo/features/auth/domain/auth_browser.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

import '../../support/auth_fakes.dart';

void main() {
  const configuration = PixivAuthConfiguration(
    clientId: 'synthetic-client',
    clientSecret: 'synthetic-client-secret',
  );
  final now = DateTime.utc(2026, 12, 4);
  late _Browser browser;
  late _Adapter adapter;
  late PixivOAuthClient client;

  setUp(() {
    browser = _Browser();
    adapter = _Adapter();
    client = PixivOAuthClient(
      configuration: configuration,
      adapter: adapter,
      now: () => now,
    );
    addTearDown(client.close);
    addTearDown(browser.dispose);
  });

  PixivAuthRepository repository({
    PixivAuthConfiguration config = configuration,
    bool supported = true,
  }) {
    final result = PixivAuthRepository(
      configuration: config,
      browser: browser,
      client: client,
      authorizationSupported: supported,
      random: Random(17),
    );
    addTearDown(result.dispose);
    return result;
  }

  test('S256 matches the RFC 7636 Appendix B test vector', () {
    final pkce = PkceChallenge.fromVerifier(
      'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
    );
    expect(pkce.challenge, 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
    expect(pkce.toString(), 'PkceChallenge');
    expect(pkce.challenge, isNot(contains('=')));
  });

  test('PKCE accepts only the unreserved length-bounded verifier alphabet', () {
    for (final verifier in [
      '',
      'x' * 42,
      'x' * 129,
      '${'x' * 42}/',
      '${'x' * 42}\n',
    ]) {
      expect(() => PkceChallenge.fromVerifier(verifier), throwsArgumentError);
    }
    final generated = PkceChallenge.generate(random: Random(7));
    expect(generated.verifier, matches(r'^[A-Za-z0-9._~-]{43,128}$'));
    expect(generated.challenge, matches(r'^[A-Za-z0-9_-]{43}$'));
  });

  test('one valid browser callback performs one PKCE-bound exchange', () async {
    final auth = repository();
    final record = await auth.authorize(cancellation: CancellationSignal());
    expect(record!.accountId, '200000001');
    expect(browser.calls, hasLength(1));
    expect(adapter.requests, hasLength(1));
    final launched = browser.calls.single;
    expect(launched.callbackScheme, 'pixiv');
    expect(launched.uri.scheme, 'https');
    expect(launched.uri.host, 'app-api.pixiv.net');
    expect(launched.uri.path, '/web/v1/login');
    expect(launched.uri.queryParameters['client'], 'pixiv-android');
    expect(launched.uri.queryParameters['code_challenge_method'], 'S256');
    expect(launched.uri.queryParameters.keys.toSet(), {
      'client',
      'code_challenge',
      'code_challenge_method',
      'state',
    });
    final form = Uri.splitQueryString(adapter.bodies.single);
    expect(form['code'], 'synthetic-code');
    expect(
      PkceChallenge.fromVerifier(form['code_verifier']!).challenge,
      launched.uri.queryParameters['code_challenge'],
    );
    expect(
      launched.uri.toString(),
      isNot(contains(configuration.clientSecret)),
    );
    expect(launched.uri.toString(), isNot(contains(form['code_verifier'])));
    expect(
      launched.uri.queryParameters['state'],
      matches(r'^[A-Za-z0-9_-]{43}$'),
    );
  });

  test(
    'successive authorization attempts use new verifier and state values',
    () async {
      final auth = repository();
      await auth.authorize(cancellation: CancellationSignal());
      await auth.authorize(cancellation: CancellationSignal());
      final first = browser.calls[0].uri.queryParameters;
      final second = browser.calls[1].uri.queryParameters;
      expect(first['state'], isNot(second['state']));
      expect(first['code_challenge'], isNot(second['code_challenge']));
      final firstForm = Uri.splitQueryString(adapter.bodies[0]);
      final secondForm = Uri.splitQueryString(adapter.bodies[1]);
      expect(firstForm['code_verifier'], isNot(secondForm['code_verifier']));
      expect(adapter.requests, hasLength(2));
    },
  );

  test(
    'state-less callback still exchanges the attempt-specific PKCE proof',
    () async {
      browser.respond = (_) =>
          Uri.parse('pixiv://account/login?code=synthetic-code&via=login');
      final auth = repository();
      final record = await auth.authorize(cancellation: CancellationSignal());
      expect(record, isNotNull);
      final verifier = Uri.splitQueryString(
        adapter.bodies.single,
      )['code_verifier']!;
      expect(
        PkceChallenge.fromVerifier(verifier).challenge,
        browser.calls.single.uri.queryParameters['code_challenge'],
      );
    },
  );

  test('a callback with a mismatched state never starts exchange', () async {
    browser.respond = (_) => Uri.parse(
      'pixiv://account/login?code=synthetic-code&state=synthetic-other-state',
    );
    await expectLater(
      repository().authorize(cancellation: CancellationSignal()),
      _failure(AppFailureKind.invalidData),
    );
    expect(adapter.requests, isEmpty);
  });

  test('browser, callback and state failures have distinct safe codes before exchange', () async {
    final store = MemorySessionStore();
    final manager = AuthSessionManager(
      repository: repository(),
      store: store,
      now: () => now,
    );
    addTearDown(manager.dispose);
    await manager.initialize();
    browser.respond = (_) => throw StateError('synthetic platform detail');
    await manager.signIn();
    expect(manager.state.authFailureCode, 'AUTH-BROWSER');
    for (final entry in {
      'code=synthetic&state=other': 'AUTH-STATE',
      'code=%FF': 'AUTH-CALLBACK',
      'code=synthetic%00invalid': 'AUTH-CALLBACK',
      'error=synthetic-error&error_description=private': 'AUTH-DENIED',
    }.entries) {
      browser.respond = (_) => Uri.parse('pixiv://account/login?${entry.key}');
      await manager.retry();
      expect(manager.state.authFailureCode, entry.value);
      expect(manager.state.failure?.httpStatus, isNull);
    }
    browser.respond = (_) => null;
    await manager.retry();
    expect(manager.state.authFailureCode, isNull);
    expect(adapter.requests, isEmpty);
    expect(store.accountWrites, isEmpty);
  });

  test('a rejected response never writes and a fresh valid mirrored response signs in once', () async {
    final store = MemorySessionStore();
    final manager = AuthSessionManager(
      repository: repository(),
      store: store,
      now: () => now,
    );
    addTearDown(manager.dispose);
    await manager.initialize();
    final payload = {
      'access_token': 'synthetic-access',
      'refresh_token': 'synthetic-refresh',
      'expires_in': 3600,
      'token_type': 'bearer',
      'user': {'id': 123},
    };
    var conflict = true;
    adapter.respond = (_) => ResponseBody.fromString(
      jsonEncode({
        ...payload,
        'response': {
          ...payload,
          if (conflict) 'user': {'id': 456},
        },
      }),
      200,
    );
    await manager.signIn();
    expect(manager.state.issue, AuthIssue.authorize);
    expect(manager.state.authFailureCode, 'AUTH-CONFLICT · HTTP 200');
    expect(manager.current, isNull);
    expect(store.accountWrites, isEmpty);
    expect(adapter.requests, hasLength(1));
    conflict = false;
    await manager.retry();
    expect(manager.state.hasSession, isTrue);
    expect(manager.state.authFailureCode, isNull);
    expect(store.accountWrites, hasLength(1));
    expect(browser.calls, hasLength(2));
    expect(adapter.requests, hasLength(2));
  });

  test('only the configured callback destination is accepted', () async {
    final auth = repository();
    for (final callback in [
      'other://account/login?code=synthetic-code',
      'https://account/login?code=synthetic-code',
      'pixiv://untrusted.example.invalid/login?code=synthetic-code',
      'pixiv://account/other?code=synthetic-code',
      'pixiv://account/login/?code=synthetic-code',
      'pixiv://account:443/login?code=synthetic-code',
      'pixiv://someone@account/login?code=synthetic-code',
      'pixiv://account/login?code=synthetic-code#fragment',
      'pixiv://account/login?code=synthetic-code#',
    ]) {
      browser.respond = (_) => Uri.parse(callback);
      await expectLater(
        auth.authorize(cancellation: CancellationSignal()),
        _failure(AppFailureKind.invalidData),
      );
    }
    expect(adapter.requests, isEmpty);
  });

  test(
    'missing, duplicate and malformed callback fields are rejected',
    () async {
      final auth = repository();
      final invalidQueries = [
        '',
        'code=',
        'code=%20',
        'code=synthetic-one&code=synthetic-two',
        'code=synthetic%0Acode',
        'code=synthetic%0Dcode',
        'code=synthetic%00code',
        'code=synthetic&state=',
        'code=synthetic&state=one&state=two',
        'code=synthetic&error=access_denied',
        'error=access_denied&error=access_denied',
        'code=%FF',
      ];
      for (final query in invalidQueries) {
        browser.respond = (_) => Uri.parse('pixiv://account/login?$query');
        await expectLater(
          auth.authorize(cancellation: CancellationSignal()),
          _failure(AppFailureKind.invalidData),
        );
      }
      expect(adapter.requests, isEmpty);
    },
  );

  test('duplicate matching state values are rejected', () async {
    browser.respond = (call) {
      final state = call.uri.queryParameters['state'];
      return Uri.parse(
        'pixiv://account/login?code=synthetic&state=$state&state=$state',
      );
    };
    await expectLater(
      repository().authorize(cancellation: CancellationSignal()),
      _failure(AppFailureKind.invalidData),
    );
    expect(adapter.requests, isEmpty);
  });

  test(
    'browser dismissal and access_denied both cancel without exchange',
    () async {
      final auth = repository();
      browser.respond = (_) => null;
      expect(await auth.authorize(cancellation: CancellationSignal()), isNull);
      browser.respond = (call) => _callback(call, {'error': 'access_denied'});
      expect(await auth.authorize(cancellation: CancellationSignal()), isNull);
      expect(adapter.requests, isEmpty);
    },
  );

  test('an unknown authorization error becomes a safe failure', () async {
    browser.respond = (call) => _callback(call, {
      'error': 'synthetic-new-error',
      'error_description': 'synthetic detail stays internal',
    });
    await expectLater(
      repository().authorize(cancellation: CancellationSignal()),
      _failure(AppFailureKind.unknown),
    );
    expect(adapter.requests, isEmpty);
  });

  test(
    'empty configuration and unsupported platforms never open a browser',
    () async {
      final unconfigured = repository(
        config: const PixivAuthConfiguration(clientId: '', clientSecret: ''),
      );
      final unsupported = repository(supported: false);
      expect(unconfigured.authorizationAvailable, isFalse);
      expect(unsupported.authorizationAvailable, isFalse);
      await expectLater(
        unconfigured.authorize(cancellation: CancellationSignal()),
        _failure(AppFailureKind.permissionDenied),
      );
      await expectLater(
        unsupported.authorize(cancellation: CancellationSignal()),
        _failure(AppFailureKind.permissionDenied),
      );
      expect(browser.calls, isEmpty);
      expect(adapter.requests, isEmpty);
    },
  );

  test('an already cancelled action never opens a browser', () async {
    await expectLater(
      repository().authorize(cancellation: CancellationSignal()..cancel()),
      throwsA(isA<RequestCancelled>()),
    );
    expect(browser.calls, isEmpty);
  });

  test(
    'cancelling an attempt rejects its late browser result before exchange',
    () async {
      final callback = Completer<Uri?>();
      browser.respond = (_) => callback.future;
      final auth = repository();
      final cancellation = CancellationSignal();
      final result = expectLater(
        auth.authorize(cancellation: cancellation),
        throwsA(isA<RequestCancelled>()),
      );
      await Future<void>.delayed(Duration.zero);
      cancellation.cancel();
      expect(browser.calls.single.cancellation.isCancelled, isTrue);
      callback.complete(
        _callback(browser.calls.single, {'code': 'synthetic-late'}),
      );
      await result;
      expect(adapter.requests, isEmpty);
    },
  );

  test(
    'reentrant authorization does not create a second browser attempt',
    () async {
      final callback = Completer<Uri?>();
      browser.respond = (_) => callback.future;
      final auth = repository();
      final first = auth.authorize(cancellation: CancellationSignal());
      await Future<void>.delayed(Duration.zero);
      await expectLater(
        auth.authorize(cancellation: CancellationSignal()),
        _failure(AppFailureKind.invalidData),
      );
      expect(browser.calls, hasLength(1));
      callback.complete(
        _callback(browser.calls.single, {'code': 'synthetic-code'}),
      );
      await first;
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'dispose invalidates a pending browser result and all future actions',
    () async {
      final callback = Completer<Uri?>();
      browser.respond = (_) => callback.future;
      final auth = repository();
      final pending = expectLater(
        auth.authorize(cancellation: CancellationSignal()),
        throwsA(isA<RequestCancelled>()),
      );
      await Future<void>.delayed(Duration.zero);
      auth.dispose();
      expect(auth.authorizationAvailable, isFalse);
      expect(browser.calls.single.cancellation.isCancelled, isTrue);
      callback.complete(
        _callback(browser.calls.single, {'code': 'synthetic-late'}),
      );
      await pending;
      await expectLater(
        auth.authorize(cancellation: CancellationSignal()),
        throwsA(isA<RequestCancelled>()),
      );
      await expectLater(
        auth.refresh(_previous(now), cancellation: CancellationSignal()),
        throwsA(isA<RequestCancelled>()),
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('dispose also cancels an in-flight credential refresh', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (_) {
      started.complete();
      return response.future;
    };
    final auth = repository();
    final refreshed = expectLater(
      auth.refresh(_previous(now), cancellation: CancellationSignal()),
      throwsA(isA<RequestCancelled>()),
    );
    await started.future;
    auth.dispose();
    await refreshed.timeout(const Duration(seconds: 1));
    response.complete(_response());
    await Future<void>.delayed(Duration.zero);
  });
}

SessionRecord _previous(DateTime now) => SessionRecord(
  accountId: '200000001',
  accessToken: 'synthetic-old-access',
  refreshToken: 'synthetic-old-refresh',
  expiresAt: now,
);

Uri _callback(_BrowserCall call, Map<String, String> parameters) => Uri(
  scheme: 'pixiv',
  host: 'account',
  path: '/login',
  queryParameters: {'state': call.uri.queryParameters['state']!, ...parameters},
);

Matcher _failure(AppFailureKind kind) => throwsA(
  isA<AppFailure>()
      .having((error) => error.kind, 'kind', kind)
      .having(
        (error) => error.toString(),
        'safe message',
        isNot(contains('synthetic')),
      ),
);

final class _Browser implements AuthBrowser {
  final calls = <_BrowserCall>[];
  FutureOr<Uri?> Function(_BrowserCall)? respond;

  @override
  Future<Uri?> authorize(
    Uri authorizationUri, {
    required String callbackScheme,
    required CancellationSignal cancellation,
  }) async {
    final call = _BrowserCall(authorizationUri, callbackScheme, cancellation);
    calls.add(call);
    final handler = respond;
    return handler == null
        ? _callback(call, {'code': 'synthetic-code'})
        : handler(call);
  }

  @override
  void dispose() {}
}

final class _BrowserCall {
  const _BrowserCall(this.uri, this.callbackScheme, this.cancellation);

  final Uri uri;
  final String callbackScheme;
  final CancellationSignal cancellation;
}

ResponseBody _response() => ResponseBody.fromString(
  jsonEncode({
    'access_token': 'synthetic-access',
    'refresh_token': 'synthetic-refresh',
    'expires_in': 3600,
    'token_type': 'bearer',
    'user': {'id': '200000001'},
  }),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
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
    return respond?.call(options) ?? _response();
  }

  @override
  void close({bool force = false}) {}
}

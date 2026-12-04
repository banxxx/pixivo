import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web_auth_2_platform_interface/flutter_web_auth_2_platform_interface.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_repository.dart';
import 'package:pixivo/features/auth/data/pixiv_oauth_client.dart';
import 'package:pixivo/features/auth/data/pkce_challenge.dart';
import 'package:pixivo/features/auth/data/system_auth_browser.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _SyntheticBrowserPlatform platform;
  late SystemAuthBrowser browser;
  final authorizationUri = Uri.https('auth.example.invalid', '/login', {
    'code_challenge': 'synthetic-challenge',
  });

  setUp(() {
    platform = _SyntheticBrowserPlatform();
    browser = SystemAuthBrowser(platform: platform);
  });

  tearDown(() async {
    browser.dispose();
    await _flush();
  });

  Future<Uri?> authorize({CancellationSignal? cancellation}) =>
      browser.authorize(
        authorizationUri,
        callbackScheme: 'pixiv',
        cancellation: cancellation ?? CancellationSignal(),
      );

  test('opens the external browser and returns its callback once', () async {
    final result = authorize();
    await _flush();
    expect(platform.cleanupCount, 1);
    expect(platform.calls.single.url, authorizationUri.toString());
    expect(platform.calls.single.callbackScheme, 'pixiv');
    expect(platform.calls.single.options['useWebview'], isFalse);
    expect(platform.calls.single.options['cancelOnResume'], isFalse);
    final callback = Uri.parse('pixiv://account/login?code=synthetic-code');
    platform.results.single.complete(callback.toString());
    expect(await result, callback);
    await _flush();
    expect(platform.cleanupCount, 2);
  });

  test(
    'native dismissal returns null without exposing platform text',
    () async {
      final result = authorize();
      await _flush();
      platform.results.single.completeError(
        PlatformException(code: 'CANCELED', message: 'synthetic native detail'),
      );
      expect(await result, isNull);
      await _flush();
      expect(platform.cleanupCount, 2);
    },
  );

  test('platform failures become safe application failures', () async {
    final result = authorize();
    final expectation = expectLater(
      result,
      throwsA(
        isA<AppFailure>()
            .having((failure) => failure.kind, 'kind', AppFailureKind.unknown)
            .having(
              (failure) => failure.toString(),
              'message',
              isNot(contains('synthetic native detail')),
            ),
      ),
    );
    await _flush();
    platform.results.single.completeError(
      PlatformException(
        code: 'UNAVAILABLE',
        message: 'synthetic native detail',
      ),
    );
    await expectation;
  });

  test('invalid authorization inputs never reach the platform', () {
    for (final uri in [
      Uri.parse('http://auth.example.invalid/login'),
      Uri.parse('https://name@auth.example.invalid/login'),
      Uri.parse('https://auth.example.invalid/login#fragment'),
    ]) {
      expect(
        () => browser.authorize(
          uri,
          callbackScheme: 'pixiv',
          cancellation: CancellationSignal(),
        ),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    }
    expect(
      () => browser.authorize(
        authorizationUri,
        callbackScheme: 'Pixivo_Callback',
        cancellation: CancellationSignal(),
      ),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(platform.calls, isEmpty);
    expect(platform.cleanupCount, 0);
  });

  test('invalid callback syntax or destination scheme fails safely', () async {
    for (final callback in [
      'https://auth.example.invalid/callback?code=synthetic',
      'pixiv://name@account/login?code=synthetic',
      'pixiv://account/login?code=synthetic#fragment',
      'pixiv://[invalid',
    ]) {
      final result = authorize();
      final expectation = expectLater(
        result,
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      await _flush();
      platform.results.last.complete(callback);
      await expectation;
    }
  });

  test('a cancelled request does not open the browser', () {
    final cancellation = CancellationSignal()..cancel();
    expect(
      () => authorize(cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    expect(platform.calls, isEmpty);
    expect(platform.cleanupCount, 0);
  });

  test('reentry cannot replace an active platform callback', () async {
    final first = authorize();
    await _flush();
    expect(() => authorize(), throwsA(_failure(AppFailureKind.unknown)));
    final otherBrowser = SystemAuthBrowser(platform: platform);
    addTearDown(otherBrowser.dispose);
    expect(
      () => otherBrowser.authorize(
        authorizationUri,
        callbackScheme: 'pixiv',
        cancellation: CancellationSignal(),
      ),
      throwsA(_failure(AppFailureKind.unknown)),
    );
    platform.results.single.complete('pixiv://account/login?code=synthetic');
    await first;
    expect(platform.calls, hasLength(1));
  });

  test(
    'explicit cancellation completes before native cleanup returns',
    () async {
      final cleanup = Completer<void>();
      final cancellation = CancellationSignal();
      final result = authorize(cancellation: cancellation);
      final expectation = expectLater(result, throwsA(isA<RequestCancelled>()));
      await _flush();
      platform.onCleanup = () => cleanup.future;
      cancellation.cancel();
      await expectation;
      await _flush();
      expect(platform.cleanupCount, 2);
      cleanup.complete();
      platform.results.single.complete(
        'pixiv://account/login?code=synthetic-late',
      );
      await _flush();
      expect(platform.cleanupCount, 2);
    },
  );

  test(
    'old cleanup and late completion cannot cancel the next attempt',
    () async {
      final cleanup = Completer<void>();
      final cancellation = CancellationSignal();
      final first = authorize(cancellation: cancellation);
      final firstResult = expectLater(first, throwsA(isA<RequestCancelled>()));
      await _flush();
      platform.onCleanup = () => cleanup.future;
      cancellation.cancel();
      await firstResult;
      var secondCompleted = false;
      final second = authorize().then((value) {
        secondCompleted = true;
        return value;
      });
      await _flush();
      expect(platform.calls, hasLength(1));
      platform.results.first.complete(
        'pixiv://account/login?code=synthetic-old',
      );
      await _flush();
      expect(secondCompleted, isFalse);
      expect(platform.cleanupCount, 2);
      platform.onCleanup = null;
      cleanup.complete();
      await _flush();
      expect(platform.calls, hasLength(2));
      expect(platform.cleanupCount, 3);
      platform.results.last.complete(
        'pixiv://account/login?code=synthetic-new',
      );
      expect((await second)?.queryParameters['code'], 'synthetic-new');
      await _flush();
      expect(platform.cleanupCount, 4);
    },
  );

  test('replacement adapters share the platform cleanup barrier', () async {
    final cleanup = Completer<void>();
    final first = authorize();
    final firstResult = expectLater(first, throwsA(isA<RequestCancelled>()));
    await _flush();
    platform.onCleanup = () => cleanup.future;
    browser.dispose();
    await firstResult;
    browser = SystemAuthBrowser(platform: platform);
    final next = authorize();
    await _flush();
    expect(platform.calls, hasLength(1));
    platform.results.first.completeError(PlatformException(code: 'CANCELED'));
    platform.onCleanup = null;
    cleanup.complete();
    await _flush();
    expect(platform.calls, hasLength(2));
    platform.results.last.complete('pixiv://account/login?code=synthetic-next');
    expect((await next)?.queryParameters['code'], 'synthetic-next');
  });

  test('cancellation during startup cleanup skips the native launch', () async {
    final cleanup = Completer<void>();
    platform.onCleanup = () => cleanup.future;
    final cancellation = CancellationSignal();
    final result = authorize(cancellation: cancellation);
    final expectation = expectLater(result, throwsA(isA<RequestCancelled>()));
    await _flush();
    cancellation.cancel();
    await expectation;
    cleanup.complete();
    await _flush();
    expect(platform.calls, isEmpty);
  });

  test('failed startup cleanup can be retried before a new launch', () async {
    platform.onCleanup = () async => throw PlatformException(
      code: 'synthetic_cleanup_failure',
      message: 'synthetic private detail',
    );
    await expectLater(authorize(), throwsA(_failure(AppFailureKind.unknown)));
    expect(platform.calls, isEmpty);
    platform.onCleanup = null;
    final next = authorize();
    await _flush();
    platform.results.single.complete(
      'pixiv://account/login?code=synthetic-next',
    );
    expect(await next, isNotNull);
  });

  test('disposal cancels pending work and prevents future launches', () async {
    final result = authorize();
    final expectation = expectLater(result, throwsA(isA<RequestCancelled>()));
    await _flush();
    browser.dispose();
    await expectation;
    expect(() => authorize(), throwsA(isA<RequestCancelled>()));
    platform.results.single.complete(
      'pixiv://account/login?code=synthetic-late',
    );
    await _flush();
    expect(platform.calls, hasLength(1));
  });

  test(
    'Android return from a Custom Tab clears its registered callback',
    () async {
      final native = _NativeRegistryBrowserPlatform();
      browser = SystemAuthBrowser(
        platform: native,
        targetPlatform: TargetPlatform.android,
      );
      final result = authorize();
      await _flush();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(await result, isNull);
      expect(native.callbacks, isEmpty);
      expect(native.nativeCancellations, 1);
    },
  );

  test(
    'a callback before resume leaves the next authorization active',
    () async {
      final native = _NativeRegistryBrowserPlatform();
      browser = SystemAuthBrowser(
        platform: native,
        targetPlatform: TargetPlatform.android,
      );
      final first = authorize();
      await _flush();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      native.callback('pixiv://account/login?code=synthetic-first');
      expect((await first)?.queryParameters['code'], 'synthetic-first');
      var completed = false;
      final next = authorize().then((value) {
        completed = true;
        return value;
      });
      await _flush();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _flush();
      expect(completed, isFalse);
      expect(native.callbacks.keys, ['pixiv']);
      expect(native.nativeCancellations, 0);
      native.callback('pixiv://account/login?code=synthetic-next');
      expect((await next)?.queryParameters['code'], 'synthetic-next');
    },
  );

  test('a callback that wins queued resume cleanup is preserved', () async {
    final native = _NativeRegistryBrowserPlatform();
    browser = SystemAuthBrowser(
      platform: native,
      targetPlatform: TargetPlatform.android,
    );
    final result = authorize();
    await _flush();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    native.callback('pixiv://account/login?code=synthetic-complete');
    expect((await result)?.queryParameters['code'], 'synthetic-complete');
    expect(native.nativeCancellations, 0);
    final next = authorize();
    await _flush();
    native.callback('pixiv://account/login?code=synthetic-next');
    expect((await next)?.queryParameters['code'], 'synthetic-next');
  });

  test('iOS waits for native completion when the app resumes', () async {
    final native = _NativeRegistryBrowserPlatform(cancelOnCleanup: false);
    browser = SystemAuthBrowser(
      platform: native,
      targetPlatform: TargetPlatform.iOS,
    );
    var completed = false;
    final result = authorize().then((value) {
      completed = true;
      return value;
    });
    await _flush();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _flush();
    expect(completed, isFalse);
    expect(native.cleanupCount, 1);
    native.dismiss('pixiv');
    expect(await result, isNull);
  });

  for (final includesState in [true, false]) {
    test(
      'a stale native callback routed to a new attempt is rejected ${includesState ? 'by state' : 'by PKCE'}',
      () async {
        final native = _NativeRegistryBrowserPlatform();
        browser = SystemAuthBrowser(
          platform: native,
          targetPlatform: TargetPlatform.android,
        );
        const configuration = PixivAuthConfiguration(
          clientId: 'synthetic-client',
          clientSecret: 'synthetic-client-secret',
        );
        final adapter = _PkceBoundAdapter();
        final client = PixivOAuthClient(
          configuration: configuration,
          adapter: adapter,
          now: () => DateTime.utc(2026, 12, 4),
        );
        final repository = PixivAuthRepository(
          configuration: configuration,
          browser: browser,
          client: client,
          random: Random(19),
        );
        addTearDown(repository.dispose);
        addTearDown(client.close);
        final cancellation = CancellationSignal();
        final first = repository.authorize(cancellation: cancellation);
        final cancelled = expectLater(first, throwsA(isA<RequestCancelled>()));
        await _flush();
        final oldQuery = native.calls.single.queryParameters;
        adapter.challenges['synthetic-old'] = oldQuery['code_challenge']!;
        cancellation.cancel();
        await cancelled;
        final next = repository.authorize(cancellation: CancellationSignal());
        final rejected = expectLater(
          next,
          throwsA(
            _failure(
              includesState
                  ? AppFailureKind.invalidData
                  : AppFailureKind.authenticationRequired,
            ),
          ),
        );
        await _flush();
        expect(native.calls, hasLength(2));
        // Native callback routing is keyed by scheme, so an old browser may
        // deliver to the currently registered Future. The repository must
        // reject that code, even though this attempt may have to be restarted.
        native.callback(
          Uri(
            scheme: 'pixiv',
            host: 'account',
            path: '/login',
            queryParameters: {
              'code': 'synthetic-old',
              if (includesState) 'state': oldQuery['state']!,
            },
          ).toString(),
        );
        await rejected;
        expect(adapter.successfulExchanges, 0);
        expect(adapter.exchangeCount, includesState ? 0 : 1);

        final retry = repository.authorize(cancellation: CancellationSignal());
        await _flush();
        final current = native.calls.last.queryParameters;
        adapter.challenges['synthetic-current'] = current['code_challenge']!;
        native.callback(
          Uri(
            scheme: 'pixiv',
            host: 'account',
            path: '/login',
            queryParameters: {
              'code': 'synthetic-current',
              'state': current['state']!,
            },
          ).toString(),
        );
        expect((await retry)?.accountId, 'synthetic-account');
        expect(adapter.successfulExchanges, 1);
      },
    );
  }
}

Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

final class _SyntheticBrowserPlatform extends FlutterWebAuth2Platform {
  final calls =
      <({String url, String callbackScheme, Map<String, dynamic> options})>[];
  final results = <Completer<String>>[];
  Future<void> Function()? onCleanup;
  int cleanupCount = 0;

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
    required Map<String, dynamic> options,
  }) {
    calls.add((url: url, callbackScheme: callbackUrlScheme, options: options));
    final result = Completer<String>();
    results.add(result);
    return result.future;
  }

  @override
  Future<void> clearAllDanglingCalls() async {
    cleanupCount++;
    await onCleanup?.call();
  }
}

/// Mirrors Android's callback registry and cleanup, including same-scheme
/// callbacks being delivered to the most recently registered native Future.
final class _NativeRegistryBrowserPlatform extends FlutterWebAuth2Platform {
  _NativeRegistryBrowserPlatform({this.cancelOnCleanup = true});

  final bool cancelOnCleanup;
  final callbacks = <String, Completer<String>>{};
  final calls = <Uri>[];
  int cleanupCount = 0;
  int nativeCancellations = 0;

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
    required Map<String, dynamic> options,
  }) {
    calls.add(Uri.parse(url));
    final result = Completer<String>();
    callbacks[callbackUrlScheme] = result;
    return result.future;
  }

  void callback(String uri) =>
      callbacks.remove(Uri.parse(uri).scheme)?.complete(uri);

  void dismiss(String scheme) {
    final result = callbacks.remove(scheme);
    if (result != null) {
      nativeCancellations++;
      result.completeError(PlatformException(code: 'CANCELED'));
    }
  }

  @override
  Future<void> clearAllDanglingCalls() async {
    cleanupCount++;
    if (cancelOnCleanup) {
      for (final scheme in callbacks.keys.toList()) {
        dismiss(scheme);
      }
    }
  }
}

final class _PkceBoundAdapter implements HttpClientAdapter {
  final challenges = <String, String>{};
  int exchangeCount = 0;
  int successfulExchanges = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    exchangeCount++;
    final body = await utf8.decoder.bind(requestStream!).join();
    final form = Uri.splitQueryString(body);
    final expected = challenges[form['code']];
    final proof = PkceChallenge.fromVerifier(form['code_verifier']!).challenge;
    if (proof != expected) {
      return ResponseBody.fromString('{"error":"invalid_grant"}', 400);
    }
    successfulExchanges++;
    return ResponseBody.fromString(
      jsonEncode({
        'access_token': 'synthetic-access',
        'refresh_token': 'synthetic-refresh',
        'expires_in': 3600,
        'token_type': 'bearer',
        'user': {'id': 'synthetic-account'},
      }),
      200,
    );
  }

  @override
  void close({bool force = false}) {}
}

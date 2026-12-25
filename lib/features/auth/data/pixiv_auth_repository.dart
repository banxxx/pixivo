import 'dart:math';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/auth_browser.dart';
import '../domain/auth_repository.dart';
import '../domain/session_record.dart';
import 'pixiv_auth_configuration.dart';
import 'pixiv_oauth_client.dart';
import 'pkce_challenge.dart';

/// Browser and OAuth transports have separate owners in the app composition.
final class PixivAuthRepository implements AuthRepository {
  PixivAuthRepository({
    required this._configuration,
    required this._browser,
    required this._client,
    this.authorizationSupported = true,
    Random? random,
  }) : _random = random ?? Random.secure();

  final PixivAuthConfiguration _configuration;
  final AuthBrowser _browser;
  final PixivOAuthClient _client;
  final Random _random;
  final bool authorizationSupported;
  final CancellationSignal _disposed = CancellationSignal();
  CancellationSignal? _active;

  @override
  bool get authorizationAvailable =>
      !_disposed.isCancelled &&
      authorizationSupported &&
      _configuration.isConfigured;

  @override
  Future<SessionRecord?> authorize({
    required CancellationSignal cancellation,
  }) async {
    _disposed.throwIfCancelled();
    cancellation.throwIfCancelled();
    if (!authorizationAvailable) {
      throw const AppFailure(
        AppFailureKind.permissionDenied,
        authReason: AuthFailureReason.client,
      );
    }
    if (_active != null) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.browser,
      );
    }
    final active = CancellationSignal();
    _active = active;
    final detach = [
      _disposed.onCancel(active.cancel),
      cancellation.onCancel(active.cancel),
    ];
    try {
      final pkce = PkceChallenge.generate(random: _random);
      final state = randomOAuthValue(random: _random);
      final authorizationUri = _configuration.authorizationEndpoint.replace(
        queryParameters: {
          'client': _configuration.authorizationClient,
          'code_challenge': pkce.challenge,
          'code_challenge_method': 'S256',
          'state': state,
        },
      );
      final callback = await _openBrowser(authorizationUri, active);
      active.throwIfCancelled();
      if (callback == null) return null;
      final code = _readCallback(callback, expectedState: state);
      if (code == null) return null;
      final record = await _client.exchangeCode(
        code: code,
        codeVerifier: pkce.verifier,
        cancellation: active,
      );
      active.throwIfCancelled();
      return record;
    } finally {
      for (final listener in detach) {
        listener();
      }
      if (identical(_active, active)) _active = null;
    }
  }

  Future<Uri?> _openBrowser(Uri uri, CancellationSignal cancellation) async {
    try {
      return await _browser.authorize(
        uri,
        callbackScheme: _configuration.callbackUri.scheme,
        cancellation: cancellation,
      );
    } on RequestCancelled {
      rethrow;
    } on AppFailure catch (failure) {
      if (failure.kind == AppFailureKind.invalidData) throw _invalidCallback;
      throw AppFailure(failure.kind, authReason: AuthFailureReason.browser);
    } on FormatException {
      throw _invalidCallback;
    } catch (_) {
      throw const AppFailure(
        AppFailureKind.unknown,
        authReason: AuthFailureReason.browser,
      );
    }
  }

  static const _invalidCallback = AppFailure(
    AppFailureKind.invalidData,
    authReason: AuthFailureReason.callback,
  );

  String? _readCallback(Uri callback, {required String expectedState}) {
    final expected = _configuration.callbackUri;
    if (callback.scheme != expected.scheme ||
        callback.host != expected.host ||
        callback.path != expected.path ||
        callback.hasPort ||
        callback.userInfo.isNotEmpty ||
        callback.hasFragment) {
      throw _invalidCallback;
    }
    final Map<String, List<String>> parameters;
    try {
      parameters = callback.queryParametersAll;
    } on FormatException {
      throw _invalidCallback;
    }
    final states = parameters['state'];
    // Pixiv's state echo is unverified. If present, it must match. When absent,
    // the one-use verifier must still be proven by the token endpoint.
    if (states != null &&
        (states.length != 1 || states.single != expectedState)) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.state,
      );
    }
    final errors = parameters['error'];
    final codes = parameters['code'];
    if (errors != null) {
      if (errors.length != 1 || codes != null) {
        throw _invalidCallback;
      }
      if (errors.single == 'access_denied') return null;
      throw const AppFailure(
        AppFailureKind.unknown,
        authReason: AuthFailureReason.denied,
      );
    }
    if (codes == null ||
        codes.length != 1 ||
        codes.single.trim().isEmpty ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(codes.single)) {
      throw _invalidCallback;
    }
    return codes.single;
  }

  @override
  Future<SessionRecord> refresh(
    SessionRecord session, {
    required CancellationSignal cancellation,
  }) async {
    _disposed.throwIfCancelled();
    cancellation.throwIfCancelled();
    final active = CancellationSignal();
    final detach = [
      _disposed.onCancel(active.cancel),
      cancellation.onCancel(active.cancel),
    ];
    try {
      final record = await _client.refresh(session, cancellation: active);
      active.throwIfCancelled();
      return record;
    } finally {
      for (final listener in detach) {
        listener();
      }
    }
  }

  void dispose() {
    _disposed.cancel();
    _active = null;
  }
}

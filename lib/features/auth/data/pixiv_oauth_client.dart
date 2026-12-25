import 'dart:convert';
import 'dart:io' show HttpException, SocketException, TlsException;

import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/session_record.dart';
import 'pixiv_auth_configuration.dart';

/// Separate OAuth transport with one attempt per exchange or refresh.
final class PixivOAuthClient {
  PixivOAuthClient({
    required PixivAuthConfiguration configuration,
    HttpClientAdapter? adapter,
    DateTime Function()? now,
  }) : _configuration = configuration,
       _now = now ?? DateTime.now {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.plain,
        contentType: Headers.formUrlEncodedContentType,
        followRedirects: false,
        maxRedirects: 0,
        validateStatus: (_) => true,
        headers: {
          'Accept': 'application/json',
          // Invalid configuration is rejected before any request is sent.
          if (configuration.isConfigured) 'User-Agent': configuration.userAgent,
        },
      ),
    );
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final PixivAuthConfiguration _configuration;
  final DateTime Function() _now;
  final CancellationSignal _closed = CancellationSignal();
  late final Dio _dio;

  Future<SessionRecord> exchangeCode({
    required String code,
    required String codeVerifier,
    CancellationSignal? cancellation,
  }) async {
    if (!_validCredential(code) ||
        !RegExp(r'^[A-Za-z0-9._~-]{43,128}$').hasMatch(codeVerifier)) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.request,
      );
    }
    return _request({
      'grant_type': 'authorization_code',
      'code': code,
      'code_verifier': codeVerifier,
      'redirect_uri': _configuration.tokenRedirectUri.toString(),
    }, cancellation: cancellation);
  }

  Future<SessionRecord> refresh(
    SessionRecord session, {
    CancellationSignal? cancellation,
  }) => _request(
    {'grant_type': 'refresh_token', 'refresh_token': session.refreshToken},
    previous: session,
    cancellation: cancellation,
  );

  Future<SessionRecord> _request(
    Map<String, String> grant, {
    SessionRecord? previous,
    CancellationSignal? cancellation,
  }) async {
    _closed.throwIfCancelled();
    cancellation?.throwIfCancelled();
    if (!_configuration.isConfigured) {
      throw const AppFailure(
        AppFailureKind.permissionDenied,
        authReason: AuthFailureReason.client,
      );
    }
    final active = CancellationSignal();
    final detach = [
      _closed.onCancel(active.cancel),
      if (cancellation != null) cancellation.onCancel(active.cancel),
    ];
    final cancelToken = CancelToken();
    final detachToken = active.onCancel(() => cancelToken.cancel());
    final requestedAt = _now().toUtc();
    int? receivedStatus;
    try {
      final response = await _dio.postUri<String>(
        _configuration.tokenEndpoint,
        data: {
          'client_id': _configuration.clientId,
          'client_secret': _configuration.clientSecret,
          'include_policy': 'true',
          ...grant,
        },
        cancelToken: cancelToken,
      );
      active.throwIfCancelled();
      receivedStatus = response.statusCode;
      final data = _decode(response.data);
      final failure = _responseFailure(response.statusCode, data);
      if (failure != null) throw failure;
      return _sessionFrom(data, previous, requestedAt);
    } catch (error) {
      if (active.isCancelled ||
          error is RequestCancelled ||
          (error is DioException && error.type == DioExceptionType.cancel)) {
        throw const RequestCancelled();
      }
      throw _safeFailure(error, receivedStatus);
    } finally {
      detachToken();
      for (final listener in detach) {
        listener();
      }
    }
  }

  Map<String, dynamic>? _decode(String? body) {
    try {
      final decoded = jsonDecode(body ?? '');
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  AppFailure? _responseFailure(int? status, Map<String, dynamic>? data) {
    if (status != null && status >= 300 && status < 400) {
      return const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.redirect,
      );
    }
    // Only an explicit OAuth invalid_grant revokes an existing grant. Unknown
    // error objects must not hide a meaningful HTTP error (e.g. 429 or 503).
    switch (data?['error']) {
      case 'invalid_grant':
        return const AppFailure(
          AppFailureKind.authenticationRequired,
          authReason: AuthFailureReason.grant,
        );
      case 'invalid_client' || 'unauthorized_client' || 'invalid_scope':
        return const AppFailure(
          AppFailureKind.permissionDenied,
          authReason: AuthFailureReason.client,
        );
      case 'invalid_request' || 'unsupported_grant_type':
        return const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.request,
        );
      case 'server_error' || 'temporarily_unavailable':
        return const AppFailure(AppFailureKind.serviceUnavailable);
    }
    if (status != null && status >= 200 && status < 300) {
      return data != null && _hasError(data) ? _rejected : null;
    }
    if (status == 408) return const AppFailure.timeout(TimeoutStage.server);
    if (status == 407) {
      return const AppFailure(
        AppFailureKind.network,
        authReason: AuthFailureReason.proxy,
      );
    }
    return AppFailure(switch (status) {
      401 || 403 => AppFailureKind.permissionDenied,
      404 => AppFailureKind.notFound,
      429 => AppFailureKind.rateLimited,
      != null && >= 500 && <= 599 => AppFailureKind.serviceUnavailable,
      _ => AppFailureKind.unknown,
    }, authReason: AuthFailureReason.http);
  }

  static const _rejected = AppFailure(
    AppFailureKind.unknown,
    authReason: AuthFailureReason.rejected,
  );

  bool _hasError(Map<String, dynamic> data) {
    final errors = data['errors'];
    return (data['error'] != null && data['error'] != false) ||
        data['has_error'] == true ||
        (errors is Map && errors.isNotEmpty) ||
        (errors is List && errors.isNotEmpty);
  }

  // The wrapper must be valid on its own. Never assemble a session by taking
  // missing fields from the outer object or silently choosing between users.
  void _checkDuplicates(
    Map<String, dynamic> outer,
    Map<String, dynamic> inner,
  ) {
    for (final field in const [
      'access_token',
      'refresh_token',
      'token_type',
      'expires_in',
      'user',
    ]) {
      if (!outer.containsKey(field)) continue;
      final a = outer[field];
      final b = inner[field];
      final matches = switch (field) {
        'user' =>
          a is Map &&
              b is Map &&
              _accountId(a['id']) != null &&
              _accountId(a['id']) == _accountId(b['id']),
        'token_type' =>
          a is String && b is String && a.toLowerCase() == b.toLowerCase(),
        'expires_in' => a is int && b is int && a == b,
        _ => a is String && a == b,
      };
      if (!matches) {
        throw const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.conflict,
        );
      }
    }
  }

  SessionRecord _sessionFrom(
    Map<String, dynamic>? data,
    SessionRecord? previous,
    DateTime requestedAt,
  ) {
    if (data == null) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.json,
      );
    }
    final Map<String, dynamic> payload;
    if (data.containsKey('response')) {
      final wrapped = data['response'];
      if (wrapped is! Map<String, dynamic>) {
        throw const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.fields,
        );
      }
      if (_hasError(wrapped)) throw _rejected;
      _checkDuplicates(data, wrapped);
      payload = wrapped;
    } else {
      payload = data;
    }
    final accessToken = payload['access_token'];
    final refreshToken = payload.containsKey('refresh_token')
        ? payload['refresh_token']
        : previous?.refreshToken;
    final tokenType = payload['token_type'];
    final expiresIn = payload['expires_in'];
    if (accessToken is! String ||
        !_validCredential(accessToken) ||
        refreshToken is! String ||
        !_validCredential(refreshToken) ||
        tokenType is! String ||
        tokenType.toLowerCase() != 'bearer') {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.fields,
      );
    }
    if (expiresIn is! int ||
        expiresIn <= 0 ||
        expiresIn > 0x7fffffffffffffff ~/ Duration.microsecondsPerSecond) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.lifetime,
      );
    }
    final String? accountId;
    if (payload.containsKey('user')) {
      final user = payload['user'];
      accountId = user is Map<String, dynamic> ? _accountId(user['id']) : null;
    } else {
      accountId = previous?.accountId;
    }
    if (accountId == null ||
        (previous != null && accountId != previous.accountId)) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.account,
      );
    }
    final DateTime expiresAt;
    try {
      expiresAt = requestedAt.add(Duration(seconds: expiresIn));
    } on ArgumentError {
      throw const AppFailure(
        AppFailureKind.invalidData,
        authReason: AuthFailureReason.lifetime,
      );
    }
    if (!expiresAt.isAfter(_now().toUtc())) {
      throw const AppFailure.timeout(TimeoutStage.expired);
    }
    return SessionRecord(
      accountId: accountId,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
  }

  void close() {
    _closed.cancel();
    _dio.close(force: true);
  }
}

String? _accountId(Object? value) => switch (value) {
  String() when _validCredential(value) => value,
  int() when value > 0 => value.toString(),
  _ => null,
};

bool _validCredential(String value) =>
    value.trim().isNotEmpty && !RegExp(r'[\x00-\x1f\x7f]').hasMatch(value);

AppFailure _safeFailure(Object error, int? receivedStatus) {
  if (error is AppFailure) {
    return AppFailure(
      error.kind,
      timeoutStage: error.timeoutStage,
      authReason: error.authReason,
      httpStatus: receivedStatus ?? error.httpStatus,
    );
  }
  final status =
      receivedStatus ??
      (error is DioException ? error.response?.statusCode : null);
  final cause = error is DioException ? error.error : error;
  if (cause is TlsException ||
      (error is DioException &&
          error.type == DioExceptionType.badCertificate)) {
    return AppFailure(
      AppFailureKind.unknown,
      authReason: AuthFailureReason.tls,
      httpStatus: status,
    );
  }
  if (cause is FormatException) {
    return AppFailure(
      AppFailureKind.invalidData,
      authReason: AuthFailureReason.json,
      httpStatus: status,
    );
  }
  if (error is! DioException) {
    return AppFailure(
      AppFailureKind.unknown,
      authReason: AuthFailureReason.transport,
      httpStatus: status,
    );
  }
  return switch (error.type) {
    DioExceptionType.connectionTimeout => AppFailure(
      AppFailureKind.timeout,
      timeoutStage: TimeoutStage.connect,
      httpStatus: status,
    ),
    DioExceptionType.sendTimeout => AppFailure(
      AppFailureKind.timeout,
      timeoutStage: TimeoutStage.send,
      httpStatus: status,
    ),
    DioExceptionType.receiveTimeout => AppFailure(
      AppFailureKind.timeout,
      timeoutStage: TimeoutStage.receive,
      httpStatus: status,
    ),
    DioExceptionType.connectionError => AppFailure(
      AppFailureKind.network,
      authReason: AuthFailureReason.transport,
      httpStatus: status,
    ),
    DioExceptionType.transformTimeout => AppFailure(
      AppFailureKind.invalidData,
      authReason: AuthFailureReason.json,
      httpStatus: status,
    ),
    DioExceptionType.unknown
        when error.error is SocketException || error.error is HttpException =>
      AppFailure(
        AppFailureKind.network,
        authReason: AuthFailureReason.transport,
        httpStatus: status,
      ),
    _ => AppFailure(
      AppFailureKind.unknown,
      authReason: AuthFailureReason.transport,
      httpStatus: status,
    ),
  };
}

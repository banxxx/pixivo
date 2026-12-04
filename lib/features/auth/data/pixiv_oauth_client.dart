import 'dart:convert';
import 'dart:io' show HttpException, SocketException;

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
      throw const AppFailure(AppFailureKind.invalidData);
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
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final active = CancellationSignal();
    final detach = [
      _closed.onCancel(active.cancel),
      if (cancellation != null) cancellation.onCancel(active.cancel),
    ];
    final cancelToken = CancelToken();
    final detachToken = active.onCancel(() => cancelToken.cancel());
    final requestedAt = _now().toUtc();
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
      throw _safeFailure(error);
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
      return const AppFailure(AppFailureKind.invalidData);
    }
    final error = data?['error'];
    if (error != null && error != false) {
      final kind = switch (error) {
        'invalid_grant' => AppFailureKind.authenticationRequired,
        'invalid_client' ||
        'unauthorized_client' ||
        'invalid_scope' => AppFailureKind.permissionDenied,
        'invalid_request' ||
        'unsupported_grant_type' => AppFailureKind.invalidData,
        'server_error' ||
        'temporarily_unavailable' => AppFailureKind.serviceUnavailable,
        _ => AppFailureKind.unknown,
      };
      return AppFailure(kind);
    }
    if (status != null && status >= 200 && status < 300) {
      if (data?['has_error'] == true ||
          (data?['errors'] is Map && (data!['errors'] as Map).isNotEmpty)) {
        return const AppFailure(AppFailureKind.unknown);
      }
      return null;
    }
    // A token endpoint's bare 401 may concern client authentication. Only an
    // explicit invalid_grant confirms that the user's refresh grant is invalid.
    return AppFailure(switch (status) {
      401 || 403 => AppFailureKind.permissionDenied,
      404 => AppFailureKind.notFound,
      408 => AppFailureKind.timeout,
      429 => AppFailureKind.rateLimited,
      != null && >= 500 && <= 599 => AppFailureKind.serviceUnavailable,
      _ => AppFailureKind.unknown,
    });
  }

  SessionRecord _sessionFrom(
    Map<String, dynamic>? data,
    SessionRecord? previous,
    DateTime requestedAt,
  ) {
    if (data == null) throw const AppFailure(AppFailureKind.invalidData);
    final Map<String, dynamic> payload;
    if (data.containsKey('response')) {
      if (data['response'] is! Map<String, dynamic> ||
          data.containsKey('access_token')) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      payload = data['response'] as Map<String, dynamic>;
    } else {
      payload = data;
    }
    if (payload['error'] != null && payload['error'] != false) {
      throw const AppFailure(AppFailureKind.unknown);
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
        tokenType.toLowerCase() != 'bearer' ||
        expiresIn is! int ||
        expiresIn <= 0 ||
        expiresIn > 0x7fffffffffffffff ~/ Duration.microsecondsPerSecond) {
      throw const AppFailure(AppFailureKind.invalidData);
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
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final DateTime expiresAt;
    try {
      expiresAt = requestedAt.add(Duration(seconds: expiresIn));
    } on ArgumentError {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    if (!expiresAt.isAfter(_now().toUtc())) {
      throw const AppFailure(AppFailureKind.timeout);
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

AppFailure _safeFailure(Object error) {
  if (error is AppFailure) return AppFailure(error.kind);
  final kind = error is DioException
      ? switch (error.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout => AppFailureKind.timeout,
          DioExceptionType.connectionError => AppFailureKind.network,
          DioExceptionType.transformTimeout => AppFailureKind.invalidData,
          DioExceptionType.unknown
              when error.error is SocketException ||
                  error.error is HttpException =>
            AppFailureKind.network,
          _ => AppFailureKind.unknown,
        }
      : AppFailureKind.unknown;
  return AppFailure(kind);
}

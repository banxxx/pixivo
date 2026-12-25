import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate, HttpException, SocketException;

import 'package:dio/dio.dart';

import '../errors/app_failure.dart';
import 'api_diagnostic.dart';
import 'api_retry_policy.dart';
import 'api_session.dart';
import 'cancellation_signal.dart';
import 'pixiv_endpoint.dart';
import 'pixiv_hosts.dart';
import 'rate_limit.dart';

typedef ApiRetryWait = Future<void> Function(
  Duration duration,
  CancellationSignal cancellation,
);

/// Metadata transport. OAuth and CDN requests use their own clients.
final class PixivApiClient {
  PixivApiClient({
    required this._sessions,
    HttpClientAdapter? adapter,
    Uri? baseUri,
    Map<String, String> compatibilityHeaders = const {},
    ApiRetryPolicy? retryPolicy,
    ApiRetryWait? wait,
    DateTime Function()? now,
    this._diagnostics,
  }) : baseUri = baseUri ?? Uri.https(PixivHosts.api),
       _retryPolicy = retryPolicy ?? ApiRetryPolicy(),
       _wait = wait ?? _waitWithCancellation,
       _now = now ?? DateTime.now {
    _validateBaseUri(this.baseUri);
    const allowedHeaders = {
      'app-os',
      'app-os-version',
      'user-agent',
      'accept-language',
    };
    for (final entry in compatibilityHeaders.entries) {
      if (!allowedHeaders.contains(entry.key.toLowerCase()) ||
          RegExp(r'[\r\n]').hasMatch(entry.value)) {
        throw ArgumentError('Unsupported API compatibility header.');
      }
    }
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.plain,
        followRedirects: false,
        maxRedirects: 0,
        validateStatus: (_) => true,
        headers: {'Accept': 'application/json', ...compatibilityHeaders},
      ),
    );
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Uri baseUri;
  final ApiSessionSource _sessions;
  final ApiRetryPolicy _retryPolicy;
  final ApiRetryWait _wait;
  final DateTime Function() _now;
  final void Function(ApiDiagnostic)? _diagnostics;
  final CancellationSignal _closed = CancellationSignal();
  late final Dio _dio;
  final _rateLimits = Expando<Map<PixivEndpoint, RateLimitGate>>();

  RateLimitGate _rateLimit(ApiSession session, PixivEndpoint endpoint) =>
      (_rateLimits[session] ??= {}).putIfAbsent(
        endpoint,
        () => RateLimitGate(now: _now),
      );

  ApiSession requireSession() {
    _closed.throwIfCancelled();
    final session = _sessions.current;
    if (session == null || session.cancellation.isCancelled) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    return session;
  }

  Future<ApiSession> acquireSession({CancellationSignal? cancellation}) async {
    final active = CancellationSignal();
    final detach = [
      _closed.onCancel(active.cancel),
      if (cancellation != null) cancellation.onCancel(active.cancel),
    ];
    try {
      active.throwIfCancelled();
      final source = _sessions;
      final session = source is RefreshingApiSessionSource
          ? await _awaitWithCancellation(source.ensureSession(), active)
          : requireSession();
      active.throwIfCancelled();
      _ensureCurrent(session);
      return session;
    } finally {
      for (final listener in detach) {
        listener();
      }
    }
  }

  bool isCurrent(ApiSession session) =>
      !_closed.isCancelled &&
      !session.cancellation.isCancelled &&
      identical(_sessions.current, session);

  Future<Object?> get(
    PixivEndpoint endpoint, {
    required ApiSession session,
    Map<String, Object?> query = const {},
    Uri? pageUri,
    CancellationSignal? cancellation,
  }) {
    if (endpoint.method != 'GET' || (pageUri != null && query.isNotEmpty)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final uri =
        pageUri ??
        baseUri.replace(
          path: endpoint.path,
          queryParameters: {
            for (final entry in query.entries)
              if (entry.value != null) entry.key: entry.value.toString(),
          },
        );
    return _request(endpoint, uri, session, cancellation: cancellation);
  }

  Future<void> post(
    PixivEndpoint endpoint, {
    required ApiSession session,
    Map<String, Object?> form = const {},
    CancellationSignal? cancellation,
  }) async {
    await postForResult(
      endpoint,
      session: session,
      form: form,
      cancellation: cancellation,
    );
  }

  /// Some writes return the created resource needed to track their outcome.
  Future<Object?> postForResult(
    PixivEndpoint endpoint, {
    required ApiSession session,
    Map<String, Object?> form = const {},
    CancellationSignal? cancellation,
  }) {
    if (endpoint.method != 'POST') {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return _request(
      endpoint,
      baseUri.replace(path: endpoint.path),
      session,
      form: form,
      cancellation: cancellation,
    );
  }

  Future<Object?> _request(
    PixivEndpoint endpoint,
    Uri uri,
    ApiSession session, {
    Map<String, Object?>? form,
    CancellationSignal? cancellation,
  }) async {
    _validateUri(uri, endpoint);
    _ensureCurrent(session);
    final active = CancellationSignal();
    final detach = [
      _closed.onCancel(active.cancel),
      session.cancellation.onCancel(active.cancel),
      if (cancellation != null) cancellation.onCancel(active.cancel),
    ];
    final token = CancelToken();
    final detachToken = active.onCancel(() => token.cancel());
    var authenticationReplayed = false;
    var transientRetries = 0;
    try {
      for (var attempt = 0; ; attempt++) {
        active.throwIfCancelled();
        _ensureCurrent(session);
        _rateLimit(session, endpoint).check();
        final credentialRevision = session.credentialRevision;
        final authorizationHeader = session.authorizationHeader;
        final stopwatch = Stopwatch()..start();
        int? statusCode;
        try {
          final response = await _send(
            endpoint,
            uri,
            session,
            authorizationHeader,
            token,
            form,
          );
          statusCode = response.statusCode;
          active.throwIfCancelled();
          _ensureCurrent(session);
          final failure = _httpFailure(response, endpoint);
          if (failure != null) {
            throw _rateLimit(session, endpoint).record(failure);
          }
          final Object? data;
          if (endpoint == PixivEndpoint.novelText) {
            final html = response.data;
            if (html == null || html.length > 4 * 1024 * 1024) {
              throw AppFailure(
                AppFailureKind.invalidData,
                endpoint: endpoint.name,
              );
            }
            data = html;
          } else {
            data = _decode(response.data, endpoint);
          }
          _report(
            ApiDiagnostic(
              endpoint: endpoint,
              attempt: attempt + 1,
              elapsed: stopwatch.elapsed,
              statusCode: statusCode,
            ),
          );
          return data;
        } catch (error) {
          final cancelled =
              error is RequestCancelled ||
              active.isCancelled ||
              !isCurrent(session) ||
              (error is DioException && error.type == DioExceptionType.cancel);
          if (cancelled) {
            _report(
              ApiDiagnostic(
                endpoint: endpoint,
                attempt: attempt + 1,
                elapsed: stopwatch.elapsed,
                statusCode: statusCode,
                cancelled: true,
              ),
            );
            throw const RequestCancelled();
          }
          final failure = _mapError(error, endpoint);
          _report(
            ApiDiagnostic(
              endpoint: endpoint,
              attempt: attempt + 1,
              elapsed: stopwatch.elapsed,
              statusCode: statusCode,
              failureKind: failure.kind,
            ),
          );
          final source = _sessions;
          if (endpoint.method == 'GET' &&
              failure.kind == AppFailureKind.authenticationRequired &&
              source is RefreshingApiSessionSource) {
            if (authenticationReplayed) {
              await _rejectSession(
                source,
                session,
                credentialRevision,
                cancellation,
              );
              throw failure;
            }
            authenticationReplayed = true;
            await _awaitWithCancellation(
              source.refresh(session, rejectedRevision: credentialRevision),
              active,
            );
            continue;
          }
          final delay = endpoint.method == 'GET'
              ? _retryPolicy.delayFor(failure, transientRetries)
              : null;
          if (delay == null) throw failure;
          transientRetries++;
          await _wait(delay, active);
        }
      }
    } finally {
      detachToken();
      for (final listener in detach) {
        listener();
      }
    }
  }

  Future<void> _rejectSession(
    RefreshingApiSessionSource source,
    ApiSession session,
    int credentialRevision,
    CancellationSignal? cancellation,
  ) async {
    // Rejection intentionally invalidates this session. Only a caller cancel,
    // client shutdown or replacement by another account cancels this result.
    final active = CancellationSignal();
    final detach = [
      _closed.onCancel(active.cancel),
      if (cancellation != null) cancellation.onCancel(active.cancel),
    ];
    try {
      active.throwIfCancelled();
      await _awaitWithCancellation(
        source.reject(session, rejectedRevision: credentialRevision),
        active,
      );
      active.throwIfCancelled();
      final current = _sessions.current;
      if (current != null && !identical(current, session)) {
        throw const RequestCancelled();
      }
    } finally {
      for (final listener in detach) {
        listener();
      }
    }
  }

  Future<Response<String>> _send(
    PixivEndpoint endpoint,
    Uri uri,
    ApiSession session,
    String authorizationHeader,
    CancelToken token,
    Map<String, Object?>? form,
  ) async {
    var destination = uri;
    for (var redirects = 0; ; redirects++) {
      _validateUri(destination, endpoint);
      _ensureCurrent(session);
      _rateLimit(session, endpoint).check();
      final response = await _dio.requestUri<String>(
        destination,
        data: form,
        options: Options(
          method: endpoint.method,
          headers: {'Authorization': authorizationHeader},
          contentType: form == null ? null : Headers.formUrlEncodedContentType,
        ),
        cancelToken: token,
      );
      _ensureCurrent(session);
      const redirectStatuses = {301, 302, 303, 307, 308};
      if (!redirectStatuses.contains(response.statusCode)) return response;
      // Only reads can follow a verified redirect to this registered endpoint.
      final locations = response.headers['location'];
      if (endpoint.method != 'GET' ||
          redirects >= 2 ||
          locations == null ||
          locations.length != 1 ||
          locations.single.trim().isEmpty) {
        throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
      }
      try {
        destination = destination.resolve(locations.single);
      } on FormatException {
        throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
      }
    }
  }

  AppFailure? _httpFailure(Response<String> response, PixivEndpoint endpoint) {
    final status = response.statusCode;
    if (status != null && status >= 200 && status < 300) return null;
    final kind = switch (status ?? 0) {
      401 => AppFailureKind.authenticationRequired,
      403 => AppFailureKind.permissionDenied,
      404 => AppFailureKind.notFound,
      408 => AppFailureKind.timeout,
      429 => AppFailureKind.rateLimited,
      >= 500 && <= 599 => AppFailureKind.serviceUnavailable,
      >= 300 && <= 399 => AppFailureKind.invalidData,
      _ => AppFailureKind.unknown,
    };
    final retryAfter = _retryAfter(response.headers['retry-after']);
    return AppFailure(kind, endpoint: endpoint.name, retryAfter: retryAfter);
  }

  Duration? _retryAfter(List<String>? values) {
    if (values == null || values.length != 1) return null;
    final value = values.single.trim();
    if (RegExp(r'^\d+$').hasMatch(value)) {
      final seconds = int.tryParse(value);
      if (seconds == null || seconds > 0x7fffffffffffffff ~/ 1000000) {
        return unboundedRetryAfter;
      }
      return Duration(seconds: seconds);
    }
    try {
      final delay = HttpDate.parse(value).difference(_now().toUtc());
      return delay.isNegative ? Duration.zero : delay;
    } on HttpException {
      return null;
    }
  }

  Object? _decode(String? body, PixivEndpoint endpoint) {
    if (body == null || body.trim().isEmpty) {
      if (endpoint.method == 'POST') return null;
      throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
    }
    final Object? data;
    try {
      data = jsonDecode(body);
    } on FormatException {
      throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
    }
    if (data is! Map<String, dynamic>) {
      throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
    }
    final businessError = data['error'];
    if (businessError != null && businessError != false) {
      // Upstream sources do not document a stable business-error code mapping.
      throw AppFailure(AppFailureKind.unknown, endpoint: endpoint.name);
    }
    return data;
  }

  AppFailure _mapError(Object error, PixivEndpoint endpoint) {
    if (error is AppFailure) return error;
    final kind = error is DioException
        ? switch (error.type) {
            DioExceptionType.connectionTimeout ||
            DioExceptionType.sendTimeout ||
            DioExceptionType.receiveTimeout => AppFailureKind.timeout,
            DioExceptionType.connectionError => AppFailureKind.network,
            DioExceptionType.transformTimeout => AppFailureKind.invalidData,
            DioExceptionType.badCertificate => AppFailureKind.unknown,
            DioExceptionType.unknown when error.error is FormatException =>
              AppFailureKind.invalidData,
            DioExceptionType.unknown
                when error.error is SocketException ||
                    error.error is HttpException =>
              AppFailureKind.network,
            _ => AppFailureKind.unknown,
          }
        : AppFailureKind.unknown;
    return AppFailure(kind, endpoint: endpoint.name);
  }

  void _ensureCurrent(ApiSession session) {
    if (!isCurrent(session)) throw const RequestCancelled();
  }

  void _validateUri(Uri uri, PixivEndpoint endpoint) {
    if (uri.scheme != 'https' ||
        uri.host != baseUri.host ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path != endpoint.path) {
      throw AppFailure(AppFailureKind.invalidData, endpoint: endpoint.name);
    }
  }

  void _report(ApiDiagnostic diagnostic) {
    try {
      _diagnostics?.call(diagnostic);
    } catch (_) {
      // Diagnostic sinks cannot change a request or trigger a repeated write.
    }
  }

  void close() {
    _closed.cancel();
    _dio.close(force: true);
  }
}

void _validateBaseUri(Uri uri) {
  if (uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.port != 443 ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    throw ArgumentError('Expected an HTTPS API origin.');
  }
}

Future<void> _waitWithCancellation(
  Duration duration,
  CancellationSignal cancellation,
) async {
  cancellation.throwIfCancelled();
  final completion = Completer<void>();
  final timer = Timer(duration, completion.complete);
  final detach = cancellation.onCancel(() {
    timer.cancel();
    if (!completion.isCompleted) {
      completion.completeError(const RequestCancelled());
    }
  });
  try {
    await completion.future;
  } finally {
    timer.cancel();
    detach();
  }
}

Future<T> _awaitWithCancellation<T>(
  Future<T> future,
  CancellationSignal cancellation,
) async {
  final completion = Completer<T>();
  final detach = cancellation.onCancel(() {
    if (!completion.isCompleted) {
      completion.completeError(const RequestCancelled());
    }
  });
  unawaited(
    future.then<void>(
      (value) {
        if (!completion.isCompleted) completion.complete(value);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completion.isCompleted) {
          completion.completeError(error, stackTrace);
        }
      },
    ),
  );
  try {
    return await completion.future;
  } finally {
    detach();
  }
}

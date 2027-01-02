enum AppFailureKind {
  network,
  timeout,
  authenticationRequired,
  permissionDenied,
  notFound,
  rateLimited,
  serviceUnavailable,
  invalidData,
  storage,
  unknown,
}

/// Optional, safe context. Never pass a transport exception or response to UI.
enum TimeoutStage { connect, send, receive, server, expired }

/// Only fixed categories may cross the OAuth boundary. Names double as the
/// debug codes, never use response text or platform error strings here.
enum AuthFailureReason {
  browser,
  callback,
  state,
  denied,
  transport,
  tls,
  proxy,
  redirect,
  client,
  grant,
  request,
  http,
  rejected,
  json,
  fields,
  lifetime,
  account,
  conflict,
}

/// Carries safe error context across the repository boundary.
final class AppFailure implements Exception {
  const AppFailure(
    this.kind, {
    this.timeoutStage,
    this.authReason,
    int? httpStatus,
    this.endpoint,
    this.retryAfter,
    this.retryNotBefore,
  }) : httpStatus = httpStatus != null && httpStatus >= 100 && httpStatus <= 599
           ? httpStatus
           : null,
       assert(timeoutStage == null || kind == AppFailureKind.timeout);

  const AppFailure.timeout(TimeoutStage stage)
    : this(AppFailureKind.timeout, timeoutStage: stage);

  final AppFailureKind kind;
  final TimeoutStage? timeoutStage;
  final AuthFailureReason? authReason;
  final int? httpStatus;
  final String? endpoint;
  final Duration? retryAfter;

  /// Anchored once when a 429 is received; forwarding must not restart the wait.
  final DateTime? retryNotBefore;

  bool get _accessFailure =>
      kind == AppFailureKind.permissionDenied ||
      kind == AppFailureKind.notFound;

  /// A rejection from OAuth says nothing about the requested resource.
  bool get isContentUnavailable => _accessFailure && authReason == null;
  bool get isAuthorizationRejection => _accessFailure && authReason != null;

  @override
  String toString() => 'AppFailure(${kind.name})';
}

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

/// Carries safe error context across the repository boundary.
final class AppFailure implements Exception {
  const AppFailure(
    this.kind, {
    this.endpoint,
    this.retryAfter,
    this.retryNotBefore,
  });

  final AppFailureKind kind;
  final String? endpoint;
  final Duration? retryAfter;

  /// Anchored once when a 429 is received; forwarding must not restart the wait.
  final DateTime? retryNotBefore;

  @override
  String toString() => 'AppFailure(${kind.name})';
}

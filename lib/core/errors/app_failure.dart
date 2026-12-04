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
  const AppFailure(this.kind, {this.endpoint, this.retryAfter});

  final AppFailureKind kind;
  final String? endpoint;
  final Duration? retryAfter;

  @override
  String toString() => 'AppFailure(${kind.name})';
}

import '../errors/app_failure.dart';

/// In-memory wait for one confirmed endpoint scope. No timers or requests.
final class RateLimitGate {
  RateLimitGate({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  AppFailure? _failure;
  int _revision = 0;
  Object? _probe;

  AppFailure? get failure => _failure;
  bool get isWaiting => _failure?.retryNotBefore?.isAfter(_now()) ?? false;

  void check({bool automatic = false}) {
    final failure = _failure;
    if (failure != null && (isWaiting || automatic || _probe != null)) {
      throw failure;
    }
  }

  AppFailure record(AppFailure failure) {
    if (failure.kind != AppFailureKind.rateLimited) return failure;
    var deadline = failure.retryNotBefore;
    final delay = failure.retryAfter;
    if (deadline == null && delay != null && !delay.isNegative) {
      final now = _now().toUtc();
      // DateTime's limit is smaller than Duration's. Saturate, never wrap or
      // turn an extremely long server wait into permission to retry now.
      const maxMicros = 8640000000000000000;
      final available = maxMicros - now.microsecondsSinceEpoch;
      deadline = DateTime.fromMicrosecondsSinceEpoch(
        delay.inMicroseconds > available
            ? maxMicros
            : now.microsecondsSinceEpoch + delay.inMicroseconds,
        isUtc: true,
      );
    }
    final previous = _failure;
    if (previous?.retryNotBefore case final DateTime previousDeadline
        when previousDeadline.isAfter(_now()) &&
            (deadline == null || previousDeadline.isAfter(deadline))) {
      return previous!;
    }
    _revision++;
    return _failure = AppFailure(
      failure.kind,
      endpoint: failure.endpoint,
      retryAfter: failure.retryAfter,
      retryNotBefore: deadline,
    );
  }

  /// A retained limit permits one manual probe after its wait. Navigation and
  /// automatic append cannot probe; a new 429 cannot be cleared by an older read.
  Future<T> run<T>(
    Future<T> Function() request, {
    required bool automatic,
    required bool Function() isCurrent,
  }) async {
    check(automatic: automatic);
    final revision = _revision;
    final probe = _failure == null ? null : Object();
    if (probe != null) _probe = probe;
    try {
      final result = await request();
      if (isCurrent() && revision == _revision) _failure = null;
      return result;
    } on AppFailure catch (failure) {
      if (isCurrent() && failure.kind == AppFailureKind.rateLimited) {
        throw record(failure);
      }
      rethrow;
    } finally {
      if (identical(_probe, probe)) _probe = null;
    }
  }
}

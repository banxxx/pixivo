import 'dart:math';

import '../errors/app_failure.dart';

/// A server wait too large to represent is never scheduled automatically.
const unboundedRetryAfter = Duration(microseconds: 0x7fffffffffffffff);

final class ApiRetryPolicy {
  ApiRetryPolicy({
    this.maxRetries = 2,
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 30),
    double Function()? random,
  }) : _random = random ?? Random().nextDouble {
    if (maxRetries < 0 ||
        maxRetries > 2 ||
        initialDelay.isNegative ||
        maxDelay.isNegative ||
        initialDelay > maxDelay) {
      throw ArgumentError('Invalid API retry policy.');
    }
  }

  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  final double Function() _random;

  Duration? delayFor(AppFailure failure, int retriesSoFar) {
    if (retriesSoFar >= maxRetries) return null;
    final retryable = switch (failure.kind) {
      AppFailureKind.network ||
      AppFailureKind.timeout ||
      AppFailureKind.serviceUnavailable => true,
      // 429 recovery belongs to an explicit user action after the server wait.
      AppFailureKind.rateLimited => false,
      _ => false,
    };
    if (!retryable) return null;
    final serverDelay = failure.retryAfter;
    if (serverDelay == unboundedRetryAfter ||
        (serverDelay != null && serverDelay > maxDelay)) {
      return null;
    }

    final jitter = 0.5 + _random().clamp(0.0, 1.0) * 0.5;
    final milliseconds =
        (initialDelay.inMilliseconds * pow(2, retriesSoFar) * jitter).round();
    var delay = Duration(
      milliseconds: min(milliseconds, maxDelay.inMilliseconds),
    );
    if (serverDelay != null && serverDelay > delay) delay = serverDelay;
    return delay;
  }
}

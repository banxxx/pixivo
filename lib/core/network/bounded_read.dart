import 'dart:async';

import '../errors/app_failure.dart';
import 'cancellation_signal.dart';

/// Bounds the complete read, including repositories which ignore cancellation.
/// The source future stays observed; its late value/error cannot replace the
/// timeout or cancellation outcome. This helper never retries a request.
Future<T> boundedRead<T>(
  Future<T> Function(CancellationSignal signal) read, {
  CancellationSignal? cancellation,
  Duration timeout = const Duration(seconds: 20),
}) async {
  final signal = CancellationSignal();
  final cancelled = Completer<T>();
  final detach = cancellation?.onCancel(() {
    signal.cancel();
    if (!cancelled.isCompleted) {
      cancelled.completeError(const RequestCancelled());
    }
  });
  try {
    final result =
        await Future.any([
          Future<T>.sync(() {
            signal.throwIfCancelled();
            return read(signal);
          }),
          cancelled.future,
        ]).timeout(
          timeout,
          onTimeout: () {
            signal.cancel();
            throw const AppFailure(AppFailureKind.timeout);
          },
        );
    cancellation?.throwIfCancelled();
    return result;
  } finally {
    detach?.call();
  }
}

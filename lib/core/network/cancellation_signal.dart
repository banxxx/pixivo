import 'dart:async';

final class RequestCancelled implements Exception {
  const RequestCancelled();

  @override
  String toString() => 'RequestCancelled';
}

/// A request-scoped cancellation signal independent of the HTTP client.
final class CancellationSignal {
  final Set<void Function()> _listeners = {};
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void throwIfCancelled() {
    if (_isCancelled) throw const RequestCancelled();
  }

  /// Returns a function that detaches the listener after request completion.
  void Function() onCancel(void Function() listener) {
    if (_isCancelled) {
      Zone.current.runGuarded(listener);
      return () {};
    }
    void registeredListener() => listener();
    _listeners.add(registeredListener);
    return () => _listeners.remove(registeredListener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final listeners = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final listener in listeners) {
      Zone.current.runGuarded(listener);
    }
  }
}

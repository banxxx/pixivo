import '../../../core/network/cancellation_signal.dart';

abstract interface class AuthBrowser {
  /// Returns the platform callback, or null when the system reports dismissal.
  Future<Uri?> authorize(
    Uri authorizationUri, {
    required String callbackScheme,
    required CancellationSignal cancellation,
  });

  void dispose();
}

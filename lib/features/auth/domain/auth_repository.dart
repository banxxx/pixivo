import '../../../core/network/cancellation_signal.dart';
import 'session_record.dart';

/// A platform/protocol adapter owns authorization and credential exchange.
/// It resolves one authorization attempt once and returns null on user cancel.
abstract interface class AuthRepository {
  bool get authorizationAvailable;

  Future<SessionRecord?> authorize({required CancellationSignal cancellation});

  Future<SessionRecord> refresh(
    SessionRecord session, {
    required CancellationSignal cancellation,
  });
}

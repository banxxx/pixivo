import 'session_record.dart';

abstract interface class SessionStore {
  Future<SessionRecord?> read();

  /// Replace the entire record, including a rotated refresh credential.
  Future<void> write(SessionRecord session);

  Future<void> clear();
}

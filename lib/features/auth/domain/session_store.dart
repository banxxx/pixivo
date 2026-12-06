import 'session_collection.dart';

abstract interface class SessionStore {
  Future<SessionCollection> read();

  /// Replace the account set and selection together, including rotations.
  Future<void> write(SessionCollection accounts);

  Future<void> clear();
}

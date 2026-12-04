import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/domain/auth_repository.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/auth/domain/session_store.dart';

SessionRecord syntheticSessionRecord({
  String accountId = 'synthetic-account',
  String accessToken = 'synthetic-access',
  String refreshToken = 'synthetic-refresh',
  DateTime? expiresAt,
}) => SessionRecord(
  accountId: accountId,
  accessToken: accessToken,
  refreshToken: refreshToken,
  expiresAt: expiresAt ?? DateTime.utc(2026, 12, 5),
);

/// Entirely in memory. Hooks allow tests to control completion ordering.
final class MemorySessionStore implements SessionStore {
  MemorySessionStore({this.value, this.onRead, this.onWrite, this.onClear});

  SessionRecord? value;
  Future<SessionRecord?> Function()? onRead;
  Future<void> Function(SessionRecord)? onWrite;
  Future<void> Function()? onClear;
  int readCount = 0;
  int clearCount = 0;
  final writes = <SessionRecord>[];
  final operations = <String>[];

  @override
  Future<SessionRecord?> read() async {
    readCount++;
    operations.add('read');
    final read = onRead;
    return read == null ? value : await read();
  }

  @override
  Future<void> write(SessionRecord session) async {
    writes.add(session);
    operations.add('write');
    await onWrite?.call(session);
    value = session;
  }

  @override
  Future<void> clear() async {
    clearCount++;
    operations.add('clear');
    await onClear?.call();
    value = null;
  }
}

final class SyntheticAuthRepository implements AuthRepository {
  SyntheticAuthRepository({
    this.authorizationAvailable = true,
    SessionRecord? authorizationResult,
    this.onAuthorize,
    this.onRefresh,
  }) : authorizationResult = authorizationResult ?? syntheticSessionRecord();

  @override
  bool authorizationAvailable;
  SessionRecord? authorizationResult;
  Future<SessionRecord?> Function(CancellationSignal)? onAuthorize;
  Future<SessionRecord> Function(SessionRecord, CancellationSignal)? onRefresh;
  int authorizationCount = 0;
  int refreshCount = 0;
  final authorizations = <CancellationSignal>[];
  final refreshCancellations = <CancellationSignal>[];
  final refreshRecords = <SessionRecord>[];

  @override
  Future<SessionRecord?> authorize({
    required CancellationSignal cancellation,
  }) async {
    authorizationCount++;
    authorizations.add(cancellation);
    final authorize = onAuthorize;
    return authorize == null
        ? authorizationResult
        : await authorize(cancellation);
  }

  @override
  Future<SessionRecord> refresh(
    SessionRecord session, {
    required CancellationSignal cancellation,
  }) async {
    refreshCount++;
    refreshRecords.add(session);
    refreshCancellations.add(cancellation);
    final refresh = onRefresh;
    return refresh == null
        ? syntheticSessionRecord(
            accountId: session.accountId,
            accessToken: 'synthetic-access-rotated',
            refreshToken: 'synthetic-refresh-rotated',
          )
        : await refresh(session, cancellation);
  }
}

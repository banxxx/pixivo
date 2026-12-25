import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_session.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/auth_repository.dart';
import '../domain/session_record.dart';
import '../domain/session_collection.dart';
import '../domain/session_store.dart';
import 'auth_state.dart';

/// Owns credentials, serialized persistence and one account lifecycle at a time.
final class AuthSessionManager implements RefreshingApiSessionSource {
  AuthSessionManager({
    required AuthRepository repository,
    required this._store,
    DateTime Function()? now,
    Duration expiryMargin = const Duration(seconds: 30),
  }) : _repository = repository,
       _now = now ?? DateTime.now,
       _expiryMargin = expiryMargin {
    if (expiryMargin.isNegative) {
      throw ArgumentError('Expiry margin must be non-negative.');
    }
    _state = AuthState(
      phase: AuthPhase.initializing,
      authorizationAvailable: repository.authorizationAvailable,
    );
  }

  final AuthRepository _repository;
  final SessionStore _store;
  final DateTime Function() _now;
  final Duration _expiryMargin;
  final _changes = StreamController<AuthState>.broadcast(sync: true);
  final _disposed = CancellationSignal();
  Future<void> _storageTail = Future.value();
  Future<void>? _restoration;
  Future<void>? _authorization;
  Future<void>? _refreshing;
  CancellationSignal? _authorizationCancellation;
  SessionRecord? _record;
  SessionRecord? _pendingRecord;
  SessionRecord? _pendingAuthorizationRecord;
  ApiSession? _session;
  late AuthState _state;
  bool _initialized = false;
  int _epoch = 0;
  SessionCollection _accounts = SessionCollection();
  String? _selectedId;
  final _pendingRotations = <String, SessionRecord>{};
  bool _committingAuthorization = false;
  bool _managingAccounts = false;
  String? _expectedIdentity;
  Future<void> Function()? _retryAction;

  AuthState get state => _state;
  Stream<AuthState> get changes => _changes.stream;

  @override
  ApiSession? get current => _session;

  Future<void> initialize() {
    _disposed.throwIfCancelled();
    if (_initialized) return Future.value();
    return _restoration ??= _restore(_epoch);
  }

  Future<void> _restore(int epoch) async {
    try {
      final accounts = await _awaitActive(_storage(_store.read), _disposed);
      _checkEpoch(epoch);
      _accounts = accounts;
      _selectedId = accounts.activeId;
      final record = accounts.account(_selectedId)?.session;
      _initialized = true;
      if (record == null) {
        _publish(
          _selectedId == null ? AuthPhase.signedOut : AuthPhase.requiresLogin,
        );
        return;
      }
      _record = record;
      _session = _newSession(record);
      _publish(AuthPhase.signedIn);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) {
        _disposed.throwIfCancelled();
        return;
      }
      _initialized = true;
      _publish(
        AuthPhase.signedOut,
        issue: AuthIssue.restore,
        failure: _safeFailure(error),
      );
      return;
    }
    if (_record!.expiresWithin(_now(), _expiryMargin)) {
      try {
        await refresh(
          _session!,
          rejectedRevision: _session!.credentialRevision,
        );
      } catch (_) {
        // Refresh has already published its recoverable or terminal state.
      }
    }
  }

  Future<void> signIn() => _signIn();

  Future<void> _signIn({String? expectedIdentity}) {
    _disposed.throwIfCancelled();
    if (_authorization != null) return _authorization!;
    if (!_repository.authorizationAvailable) return Future.value();
    if (_state.issue == AuthIssue.restore ||
        _state.issue == AuthIssue.clear ||
        _managingAccounts) {
      return Future.value();
    }
    if (!_initialized) {
      final epoch = _epoch;
      final operation = initialize().then<void>((_) async {
        _authorization = null;
        if (!_isCurrentEpoch(epoch)) return;
        await _signIn(expectedIdentity: expectedIdentity);
      });
      _authorization = operation;
      return operation;
    }
    _startEpoch();
    _expectedIdentity = expectedIdentity;
    _initialized = true;
    final cancellation = CancellationSignal();
    _authorizationCancellation = cancellation;
    _publish(AuthPhase.authorizing);
    final operation = _authorize(_epoch, cancellation);
    _authorization = operation;
    unawaited(
      operation.whenComplete(() {
        if (identical(_authorization, operation)) _authorization = null;
      }),
    );
    return operation;
  }

  Future<void> _authorize(int epoch, CancellationSignal cancellation) async {
    var issue = AuthIssue.authorize;
    try {
      _checkEpoch(epoch);
      cancellation.throwIfCancelled();
      issue = AuthIssue.authorize;
      final record = await _awaitActive(
        _repository.authorize(cancellation: cancellation),
        cancellation,
      );
      _checkEpoch(epoch);
      if (record == null) {
        _restoreSelection();
        return;
      }
      if (!record.expiresAt.isAfter(_now().toUtc())) {
        throw const AppFailure.timeout(TimeoutStage.expired);
      }
      if (_expectedIdentity != null && record.accountId != _expectedIdentity) {
        issue = AuthIssue.identity;
        throw const AppFailure(AppFailureKind.invalidData);
      }
      _pendingAuthorizationRecord = record;
      issue = AuthIssue.persist;
      _committingAuthorization = true;
      _publish(AuthPhase.authorizing);
      await _finishAuthorization(epoch);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) return;
      if (error is RequestCancelled) {
        _restoreSelection();
      } else {
        _restoreSelection(issue: issue, failure: _safeFailure(error));
      }
    } finally {
      if (_isCurrentEpoch(epoch)) {
        _committingAuthorization = false;
        _authorizationCancellation = null;
        _publish(_state.phase, issue: _state.issue, failure: _state.failure);
      }
    }
  }

  Future<void> reauthorize(String accountId) {
    if (_accounts.account(accountId) == null || _state.isBusy) {
      return Future.value();
    }
    return _signIn(expectedIdentity: accountId);
  }

  void cancelSignIn() {
    if (_state.phase != AuthPhase.authorizing || _committingAuthorization) {
      return;
    }
    // A callback that completes after cancellation belongs to the old epoch.
    _startEpoch();
    _initialized = true;
    _expectedIdentity = null;
    _restoreSelection();
  }

  Future<void> signOut() {
    _disposed.throwIfCancelled();
    if (!_initialized || _state.issue == AuthIssue.restore) {
      return clearAllAccounts();
    }
    final id = _selectedId;
    final pendingId = _committingAuthorization
        ? _pendingAuthorizationRecord?.accountId
        : null;
    return _removeAccounts({?id, ?pendingId});
  }

  Future<void> clearAllAccounts() {
    _disposed.throwIfCancelled();
    _startEpoch();
    _initialized = true;
    _selectedId = null;
    _pendingRotations.clear();
    _publish(AuthPhase.signingOut);
    return _clearSession(
      _epoch,
      AuthPhase.signedOut,
      (_) => SessionCollection(),
    );
  }

  Future<void> _clearSession(
    int epoch,
    AuthPhase phase,
    SessionCollection Function(SessionCollection) change,
  ) async {
    _retryAction = () {
      _publish(AuthPhase.signingOut);
      return _clearSession(_epoch, phase, change);
    };
    try {
      await _writeAccounts(epoch, change);
      _checkEpoch(epoch);
      _retryAction = null;
      _publish(phase);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) return;
      _publish(phase, issue: AuthIssue.clear, failure: _safeFailure(error));
    }
  }

  Future<void> switchAccount(String accountId) => _selectAccount(accountId);

  Future<void> useGuest() => _selectAccount(null, guest: true);

  Future<void> _selectAccount(String? id, {bool guest = false}) async {
    _disposed.throwIfCancelled();
    await initialize();
    if (_state.issue == AuthIssue.restore ||
        _state.issue == AuthIssue.clear ||
        _managingAccounts ||
        _committingAuthorization ||
        (id != null && _accounts.account(id) == null)) {
      return;
    }
    if (id == _selectedId &&
        _accounts.guestSelected == guest &&
        _state.phase != AuthPhase.authorizing &&
        _state.issue != AuthIssue.select &&
        _pendingAuthorizationRecord == null) {
      return;
    }
    final previous = _selectedId;
    _startEpoch();
    final epoch = _epoch;
    _managingAccounts = true;
    _publish(AuthPhase.switching);
    try {
      await _writeAccounts(
        epoch,
        (accounts) => accounts.select(id, guest: guest),
      );
      _checkEpoch(epoch);
      _selectedId = id;
      _retryAction = null;
      _managingAccounts = false;
      _restoreSelection();
      if (_session != null) {
        try {
          await ensureSession();
        } catch (_) {
          /* State carries recovery. */
        }
      }
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) return;
      _selectedId = previous;
      _managingAccounts = false;
      _retryAction = () => _selectAccount(id, guest: guest);
      _restoreSelection(issue: AuthIssue.select, failure: _safeFailure(error));
    }
  }

  Future<void> removeAccount(String id) {
    if (_accounts.account(id) == null ||
        _managingAccounts ||
        (_state.isBusy && id != _selectedId) ||
        _state.issue == AuthIssue.restore ||
        _state.issue == AuthIssue.clear) {
      return Future.value();
    }
    return _removeAccounts({id});
  }

  Future<void> _removeAccounts(Set<String> ids) async {
    final active = ids.contains(_selectedId) || ids.isEmpty;
    final previousPhase = _state.phase;
    if (active) {
      _startEpoch();
      _selectedId = null;
      _initialized = true;
    }
    for (final id in ids) {
      _pendingRotations.remove(id);
    }
    final epoch = _epoch;
    _managingAccounts = true;
    _publish(active ? AuthPhase.signingOut : _state.phase);
    SessionCollection remove(SessionCollection accounts) {
      for (final id in ids) {
        accounts = accounts.remove(id);
      }
      return active ? accounts.select(null) : accounts;
    }

    await _clearSession(
      epoch,
      active ? AuthPhase.signedOut : previousPhase,
      remove,
    );
    if (_isCurrentEpoch(epoch)) {
      _managingAccounts = false;
      _publish(_state.phase, issue: _state.issue, failure: _state.failure);
    }
  }

  void _restoreSelection({AuthIssue? issue, AppFailure? failure}) {
    _session?.invalidate();
    _pendingRecord = _pendingRotations[_selectedId];
    final record =
        _pendingRotations[_selectedId] ??
        _accounts.account(_selectedId)?.session;
    _record = record;
    _session = record == null ? null : _newSession(record);
    _publish(
      record != null
          ? AuthPhase.signedIn
          : _selectedId == null
          ? AuthPhase.signedOut
          : AuthPhase.requiresLogin,
      issue: issue,
      failure: failure,
    );
  }

  @override
  Future<ApiSession> ensureSession() async {
    final wasInitializing = !_initialized;
    await initialize();
    _disposed.throwIfCancelled();
    if (_state.issue == AuthIssue.restore ||
        (wasInitializing && _state.failure != null)) {
      throw _state.failure!;
    }
    final session = _session;
    if (session == null) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    if (_refreshing != null) {
      await _refreshing;
    } else if (_pendingRotations.containsKey(_selectedId) ||
        _pendingRecord != null ||
        _record!.expiresWithin(_now(), _expiryMargin)) {
      await refresh(session, rejectedRevision: session.credentialRevision);
    }
    _checkSession(session);
    if (!_record!.expiresAt.isAfter(_now().toUtc())) {
      const failure = AppFailure.timeout(TimeoutStage.expired);
      _publish(AuthPhase.signedIn, issue: AuthIssue.refresh, failure: failure);
      throw failure;
    }
    return session;
  }

  @override
  Future<void> refresh(ApiSession session, {required int rejectedRevision}) {
    _checkSession(session);
    if (_state.issue == AuthIssue.clear) {
      return Future.error(
        _state.failure ?? const AppFailure(AppFailureKind.storage),
      );
    }
    // A late rejection also waits for a newer rotation already in progress.
    if (_refreshing != null) return _refreshing!;
    if (rejectedRevision < session.credentialRevision) return Future.value();
    if (rejectedRevision != session.credentialRevision) {
      return Future.error(const AppFailure(AppFailureKind.invalidData));
    }
    final operation = _refresh(session, _epoch);
    _refreshing = operation;
    // Handle completion on a separate branch without creating an unhandled
    // error Future when callers are cancelled while this shared work continues.
    unawaited(
      operation.then<void>(
        (_) {
          if (identical(_refreshing, operation)) _refreshing = null;
        },
        onError: (Object _, StackTrace _) {
          if (identical(_refreshing, operation)) _refreshing = null;
        },
      ),
    );
    return operation;
  }

  Future<void> _refresh(ApiSession session, int epoch) async {
    _publish(AuthPhase.refreshing);
    var issue = AuthIssue.refresh;
    try {
      if (_pendingRecord != null) {
        issue = AuthIssue.persist;
        await _awaitActive(_persistPending(epoch), session.cancellation);
        _checkSession(session);
        if (!_record!.expiresWithin(_now(), _expiryMargin)) {
          _publish(AuthPhase.signedIn);
          return;
        }
      }
      issue = AuthIssue.refresh;
      final record = await _awaitActive(
        _repository.refresh(_record!, cancellation: session.cancellation),
        session.cancellation,
      );
      _checkSession(session);
      if (record.accountId != _record!.accountId) {
        throw const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.account,
        );
      }
      if (!record.expiresAt.isAfter(_now().toUtc())) {
        throw const AppFailure.timeout(TimeoutStage.expired);
      }
      _pendingRecord = record;
      _pendingRotations[record.accountId] = record;
      issue = AuthIssue.persist;
      await _awaitActive(_persistPending(epoch), session.cancellation);
      _checkSession(session);
      if (!_record!.expiresAt.isAfter(_now().toUtc())) {
        // Keep the newest durable refresh credential if storage took longer
        // than the access lifetime. A later explicit retry can renew it.
        issue = AuthIssue.refresh;
        throw const AppFailure.timeout(TimeoutStage.expired);
      }
      _publish(AuthPhase.signedIn);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) throw const RequestCancelled();
      final failure = _safeFailure(error);
      if (issue == AuthIssue.refresh &&
          failure.kind == AppFailureKind.authenticationRequired) {
        await _expireSelected(failure: failure);
      } else {
        _publish(AuthPhase.signedIn, issue: issue, failure: failure);
      }
      throw failure;
    }
  }

  @override
  Future<void> reject(
    ApiSession session, {
    required int rejectedRevision,
  }) async {
    _checkSession(session);
    if (_refreshing != null) {
      await _refreshing;
      _checkSession(session);
    }
    if (rejectedRevision < session.credentialRevision) return;
    if (rejectedRevision != session.credentialRevision) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    await _expireSelected();
  }

  Future<void> _expireSelected({AppFailure? failure}) async {
    final id = _selectedId!;
    _pendingRotations.remove(id);
    _pendingRecord = null;
    _startEpoch();
    _managingAccounts = true;
    final epoch = _epoch;
    _publish(AuthPhase.requiresLogin, failure: failure);
    await _clearSession(
      _epoch,
      AuthPhase.requiresLogin,
      (accounts) => accounts.put(StoredAccount(id: id)).select(id),
    );
    if (_isCurrentEpoch(epoch)) {
      _managingAccounts = false;
      _publish(_state.phase, issue: _state.issue, failure: _state.failure);
    }
  }

  Future<void> _persistPending(int epoch) async {
    final record = _pendingRecord!;
    await _writeAccounts(
      epoch,
      (accounts) =>
          accounts.put(StoredAccount(id: record.accountId, session: record)),
    );
    _checkEpoch(epoch);
    _record = record;
    _pendingRecord = null;
    final session = _session;
    if (session == null) {
      _session = _newSession(record);
    } else {
      session.updateAccessToken(record.accessToken);
    }
  }

  Future<void> _finishAuthorization(int epoch) async {
    final record = _pendingAuthorizationRecord!;
    await _writeAccounts(
      epoch,
      (accounts) => accounts
          .put(StoredAccount(id: record.accountId, session: record))
          .select(record.accountId),
    );
    _checkEpoch(epoch);
    _selectedId = record.accountId;
    _pendingAuthorizationRecord = null;
    _record = record;
    _session?.invalidate();
    _session = _newSession(record);
    if (_record!.expiresWithin(_now(), _expiryMargin)) {
      try {
        await refresh(
          _session!,
          rejectedRevision: _session!.credentialRevision,
        );
      } catch (_) {
        // Refresh owns the published failure and any required invalidation.
      }
    } else {
      _publish(AuthPhase.signedIn);
    }
  }

  Future<void> retry() async {
    _disposed.throwIfCancelled();
    if (_state.isBusy || _state.issue == null) return;
    if (_retryAction != null &&
        (_state.issue == AuthIssue.clear || _state.issue == AuthIssue.select)) {
      await _retryAction!();
    } else if (_state.issue == AuthIssue.restore) {
      _initialized = false;
      _restoration = null;
      _publish(AuthPhase.initializing);
      await initialize();
    } else if (_pendingAuthorizationRecord != null) {
      final epoch = _epoch;
      _committingAuthorization = true;
      _publish(AuthPhase.authorizing);
      try {
        await _finishAuthorization(epoch);
      } catch (error) {
        if (!_isCurrentEpoch(epoch)) return;
        _restoreSelection(
          issue: AuthIssue.persist,
          failure: _safeFailure(error),
        );
      } finally {
        if (_isCurrentEpoch(epoch)) {
          _committingAuthorization = false;
          _publish(_state.phase, issue: _state.issue, failure: _state.failure);
        }
      }
    } else if (_state.issue == AuthIssue.authorize ||
        _state.issue == AuthIssue.identity) {
      await _signIn(expectedIdentity: _expectedIdentity);
    } else if (_session != null) {
      try {
        await refresh(
          _session!,
          rejectedRevision: _session!.credentialRevision,
        );
      } catch (_) {
        // The state already carries a safe failure for the explicit retry UI.
      }
    } else {
      await _signIn(expectedIdentity: _expectedIdentity);
    }
  }

  Future<void> _writeAccounts(
    int epoch,
    SessionCollection Function(SessionCollection) change,
  ) => _storage(() async {
    _checkEpoch(epoch);
    var next = _accounts;
    final rotations = Map<String, SessionRecord>.of(_pendingRotations);
    for (final record in rotations.values) {
      if (next.account(record.accountId) != null) {
        next = next.put(StoredAccount(id: record.accountId, session: record));
      }
    }
    next = change(next);
    if (next.accounts.isEmpty && !next.guestSelected) {
      await _store.clear();
    } else {
      await _store.write(next);
    }
    // A started write must finish before a newer selection/removal transforms
    // this durable snapshot. Its UI result still belongs to the old epoch.
    _accounts = next;
    for (final entry in rotations.entries) {
      if (identical(_pendingRotations[entry.key], entry.value)) {
        _pendingRotations.remove(entry.key);
      }
    }
    _checkEpoch(epoch);
  });

  ApiSession _newSession(SessionRecord record) => ApiSession(
    accountScope: sha256.convert(utf8.encode(record.accountId)).toString(),
    accountEpoch: _epoch,
    accessToken: record.accessToken,
  );

  Future<T> _storage<T>(Future<T> Function() operation) {
    final result = _storageTail.then((_) => operation());
    _storageTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<T> _awaitActive<T>(
    Future<T> work,
    CancellationSignal cancellation,
  ) async {
    final cancelled = Completer<T>();
    void cancel() {
      if (!cancelled.isCompleted) {
        cancelled.completeError(const RequestCancelled());
      }
    }

    final detach = cancellation.onCancel(cancel);
    final detachDisposed = _disposed.onCancel(cancel);
    try {
      return await Future.any([work, cancelled.future]);
    } finally {
      detach();
      detachDisposed();
    }
  }

  void _startEpoch() {
    if (_pendingRecord != null) {
      _pendingRotations[_pendingRecord!.accountId] = _pendingRecord!;
    }
    _epoch++;
    _session?.invalidate();
    _authorizationCancellation?.cancel();
    _authorizationCancellation = null;
    _session = null;
    _record = null;
    _pendingRecord = null;
    _pendingAuthorizationRecord = null;
    _committingAuthorization = false;
    _managingAccounts = false;
    _retryAction = null;
    _authorization = null;
    _refreshing = null;
  }

  void _checkEpoch(int epoch) {
    if (!_isCurrentEpoch(epoch)) throw const RequestCancelled();
  }

  bool _isCurrentEpoch(int epoch) => !_disposed.isCancelled && epoch == _epoch;

  void _checkSession(ApiSession session) {
    _disposed.throwIfCancelled();
    if (!identical(_session, session) || session.cancellation.isCancelled) {
      throw const RequestCancelled();
    }
  }

  void _publish(AuthPhase phase, {AuthIssue? issue, AppFailure? failure}) {
    if (_disposed.isCancelled) return;
    _state = AuthState(
      phase: phase,
      accountScope: _session?.accountScope ?? 'signed-out',
      accountEpoch: _epoch,
      userId: phase == AuthPhase.signedIn || phase == AuthPhase.refreshing
          ? _record?.accountId
          : null,
      authorizationAvailable: _repository.authorizationAvailable,
      issue: issue,
      failure: failure,
      accounts: List.unmodifiable([
        for (final account in _accounts.accounts)
          SavedAccount(id: account.id, requiresLogin: account.session == null),
      ]),
      selectedAccountId: _selectedId,
      canCancelAuthorization:
          phase == AuthPhase.authorizing && !_committingAuthorization,
      managingAccounts: _managingAccounts,
      isGuest: phase == AuthPhase.signedOut && _accounts.guestSelected,
    );
    _changes.add(_state);
  }

  void dispose() {
    if (_disposed.isCancelled) return;
    _disposed.cancel();
    _startEpoch();
    unawaited(_changes.close());
  }
}

AppFailure _safeFailure(Object error) => error is AppFailure
    ? AppFailure(
        error.kind,
        retryAfter: error.retryAfter,
        timeoutStage: error.timeoutStage,
        authReason: error.authReason,
        httpStatus: error.httpStatus,
      )
    : const AppFailure(AppFailureKind.unknown);

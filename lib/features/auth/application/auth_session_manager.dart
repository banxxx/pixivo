import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_session.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/auth_repository.dart';
import '../domain/session_record.dart';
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
  ApiSession? _session;
  late AuthState _state;
  bool _initialized = false;
  int _epoch = 0;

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
      final record = await _awaitActive(_storage(_store.read), _disposed);
      _checkEpoch(epoch);
      _initialized = true;
      if (record == null) {
        _publish(AuthPhase.signedOut);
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

  Future<void> signIn() {
    _disposed.throwIfCancelled();
    if (_authorization != null) return _authorization!;
    if (!_repository.authorizationAvailable) return Future.value();
    _startEpoch();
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
    var issue = AuthIssue.clear;
    try {
      // Cleanup runs after any old write that has already reached the store.
      await _storage(() async {
        _checkEpoch(epoch);
        await _store.clear();
      });
      _checkEpoch(epoch);
      cancellation.throwIfCancelled();
      issue = AuthIssue.authorize;
      final record = await _awaitActive(
        _repository.authorize(cancellation: cancellation),
        cancellation,
      );
      _checkEpoch(epoch);
      if (record == null) {
        _publish(AuthPhase.signedOut);
        return;
      }
      if (!record.expiresAt.isAfter(_now().toUtc())) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      _pendingRecord = record;
      issue = AuthIssue.persist;
      await _finishAuthorization(epoch);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) return;
      if (error is RequestCancelled) {
        _publish(AuthPhase.signedOut);
      } else {
        _publish(
          AuthPhase.signedOut,
          issue: issue,
          failure: _safeFailure(error),
        );
      }
    }
  }

  void cancelSignIn() {
    if (_state.phase != AuthPhase.authorizing) return;
    // A callback that completes after cancellation belongs to the old epoch.
    _startEpoch();
    _initialized = true;
    _publish(AuthPhase.signedOut);
    // An authorization write may already be in the platform store.
    unawaited(_clearSession(_epoch, AuthPhase.signedOut));
  }

  Future<void> signOut() {
    _disposed.throwIfCancelled();
    _startEpoch();
    _initialized = true;
    _publish(AuthPhase.signingOut);
    return _clearSession(_epoch, AuthPhase.signedOut);
  }

  Future<void> _clearSession(int epoch, AuthPhase phase) async {
    try {
      await _storage(() async {
        _checkEpoch(epoch);
        await _store.clear();
      });
      _checkEpoch(epoch);
      _publish(phase);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) return;
      _publish(phase, issue: AuthIssue.clear, failure: _safeFailure(error));
    }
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
    } else if (_pendingRecord != null ||
        _record!.expiresWithin(_now(), _expiryMargin)) {
      await refresh(session, rejectedRevision: session.credentialRevision);
    }
    _checkSession(session);
    if (!_record!.expiresAt.isAfter(_now().toUtc())) {
      const failure = AppFailure(AppFailureKind.timeout);
      _publish(AuthPhase.signedIn, issue: AuthIssue.refresh, failure: failure);
      throw failure;
    }
    return session;
  }

  @override
  Future<void> refresh(ApiSession session, {required int rejectedRevision}) {
    _checkSession(session);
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
      if (record.accountId != _record!.accountId ||
          !record.expiresAt.isAfter(_now().toUtc())) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      _pendingRecord = record;
      issue = AuthIssue.persist;
      await _awaitActive(_persistPending(epoch), session.cancellation);
      _checkSession(session);
      if (!_record!.expiresAt.isAfter(_now().toUtc())) {
        // Keep the newest durable refresh credential if storage took longer
        // than the access lifetime. A later explicit retry can renew it.
        issue = AuthIssue.refresh;
        throw const AppFailure(AppFailureKind.timeout);
      }
      _publish(AuthPhase.signedIn);
    } catch (error) {
      if (!_isCurrentEpoch(epoch)) throw const RequestCancelled();
      final failure = _safeFailure(error);
      if (issue == AuthIssue.refresh &&
          failure.kind == AppFailureKind.authenticationRequired) {
        _startEpoch();
        _publish(AuthPhase.requiresLogin, failure: failure);
        await _clearSession(_epoch, AuthPhase.requiresLogin);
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
    _startEpoch();
    _publish(AuthPhase.requiresLogin);
    await _clearSession(_epoch, AuthPhase.requiresLogin);
  }

  Future<void> _persistPending(int epoch) async {
    final record = _pendingRecord!;
    await _storage(() async {
      _checkEpoch(epoch);
      await _store.write(record);
    });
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
    await _persistPending(epoch);
    _checkEpoch(epoch);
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
    if (_state.issue == AuthIssue.clear) {
      final phase = _state.phase;
      _publish(AuthPhase.signingOut);
      await _clearSession(_epoch, phase);
    } else if (_state.issue == AuthIssue.restore) {
      _initialized = false;
      _restoration = null;
      _publish(AuthPhase.initializing);
      await initialize();
    } else if (_pendingRecord != null && _session == null) {
      final epoch = _epoch;
      _publish(AuthPhase.authorizing);
      try {
        await _finishAuthorization(epoch);
      } catch (error) {
        if (!_isCurrentEpoch(epoch)) return;
        _publish(
          AuthPhase.signedOut,
          issue: AuthIssue.persist,
          failure: _safeFailure(error),
        );
      }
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
      await signIn();
    }
  }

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
    _epoch++;
    _session?.invalidate();
    _authorizationCancellation?.cancel();
    _authorizationCancellation = null;
    _session = null;
    _record = null;
    _pendingRecord = null;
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
    ? AppFailure(error.kind, retryAfter: error.retryAfter)
    : const AppFailure(AppFailureKind.unknown);

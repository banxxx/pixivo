import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

import '../../support/auth_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4);

  AuthSessionManager managerFor({
    MemorySessionStore? store,
    SyntheticAuthRepository? repository,
    DateTime Function()? clock,
  }) {
    final manager = AuthSessionManager(
      repository: repository ?? SyntheticAuthRepository(),
      store: store ?? MemorySessionStore(),
      now: clock ?? () => now,
    );
    addTearDown(manager.dispose);
    return manager;
  }

  test('empty storage initializes once and requires a login', () async {
    final store = MemorySessionStore();
    final manager = managerFor(store: store);
    await Future.wait([manager.initialize(), manager.initialize()]);
    expect(store.readCount, 1);
    expect(manager.state.phase, AuthPhase.signedOut);
    expect(manager.state.userId, isNull);
    expect(manager.current, isNull);
    await expectLater(
      manager.ensureSession(),
      throwsA(_failure(AppFailureKind.authenticationRequired)),
    );
  });

  test('a valid stored record restores without a network refresh', () async {
    final record = syntheticSessionRecord();
    final store = MemorySessionStore(value: record);
    final repository = SyntheticAuthRepository();
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    expect(manager.state.phase, AuthPhase.signedIn);
    expect(manager.current!.authorizationHeader, 'Bearer synthetic-access');
    expect(await manager.ensureSession(), same(manager.current));
    expect(repository.refreshCount, 0);
    expect(store.writes, isEmpty);
    expect(manager.state.accountScope, manager.current!.accountScope);
    expect(manager.state.accountEpoch, manager.current!.accountEpoch);
    expect(manager.state.userId, 'synthetic-account');
  });

  test(
    'the current user survives refresh and clears before logout completes',
    () async {
      final refresh = Completer<SessionRecord>();
      final clear = Completer<void>();
      final store = MemorySessionStore(value: syntheticSessionRecord());
      final repository = SyntheticAuthRepository(
        onRefresh: (_, _) => refresh.future,
      );
      final manager = managerFor(store: store, repository: repository);
      expect(manager.state.userId, isNull);
      await manager.initialize();
      final session = manager.current!;
      final rotating = manager.refresh(session, rejectedRevision: 0);
      await _flush();
      expect(manager.state.phase, AuthPhase.refreshing);
      expect(manager.state.userId, 'synthetic-account');
      refresh.complete(syntheticSessionRecord());
      await rotating;
      expect(manager.state.userId, 'synthetic-account');

      store.onClear = () => clear.future;
      final loggingOut = manager.signOut();
      await _flush();
      expect(manager.state.phase, AuthPhase.signingOut);
      expect(manager.state.userId, isNull);
      clear.complete();
      await loggingOut;
      expect(manager.state.userId, isNull);
    },
  );

  test(
    'a replacement login hides the previous user until it succeeds',
    () async {
      final authorization = Completer<SessionRecord?>();
      final manager = managerFor(
        store: MemorySessionStore(value: syntheticSessionRecord()),
        repository: SyntheticAuthRepository(
          onAuthorize: (_) => authorization.future,
        ),
      );
      await manager.initialize();
      final loggingIn = manager.signIn();
      await _flush();
      expect(manager.state.phase, AuthPhase.authorizing);
      expect(manager.state.userId, isNull);
      authorization.complete(
        syntheticSessionRecord(accountId: 'synthetic-other'),
      );
      await loggingIn;
      expect(manager.state.userId, 'synthetic-other');
      final session = manager.current!;
      await manager.reject(session, rejectedRevision: 0);
      expect(manager.state.phase, AuthPhase.requiresLogin);
      expect(manager.state.userId, isNull);
    },
  );

  for (final kind in [AppFailureKind.invalidData, AppFailureKind.unknown]) {
    test(
      'a $kind restore failure remains visible and retries storage',
      () async {
        final store = MemorySessionStore(
          onRead: () async => throw AppFailure(kind),
        );
        final manager = managerFor(store: store);
        await manager.initialize();
        expect(manager.current, isNull);
        expect(manager.state.issue, AuthIssue.restore);
        expect(manager.state.failure!.kind, kind);
        store.onRead = null;
        store.value = syntheticSessionRecord();
        await manager.retry();
        expect(store.readCount, 2);
        expect(manager.state.phase, AuthPhase.signedIn);
        expect(manager.state.failure, isNull);
      },
    );
  }

  test('expired restoration rotates the whole record before use', () async {
    final store = MemorySessionStore(
      value: syntheticSessionRecord(expiresAt: now),
    );
    final repository = SyntheticAuthRepository();
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    expect(repository.refreshCount, 1);
    expect(store.value!.accessToken, 'synthetic-access-rotated');
    expect(store.value!.refreshToken, 'synthetic-refresh-rotated');
    expect(
      manager.current!.authorizationHeader,
      'Bearer synthetic-access-rotated',
    );
    expect(manager.state.phase, AuthPhase.signedIn);
  });

  test(
    'expiry margin includes the boundary and leaves later records valid',
    () async {
      final expiringRepository = SyntheticAuthRepository();
      final expiring = managerFor(
        store: MemorySessionStore(
          value: syntheticSessionRecord(
            expiresAt: now.add(const Duration(seconds: 30)),
          ),
        ),
        repository: expiringRepository,
      );
      final validRepository = SyntheticAuthRepository();
      final valid = managerFor(
        store: MemorySessionStore(
          value: syntheticSessionRecord(
            expiresAt: now.add(const Duration(seconds: 31)),
          ),
        ),
        repository: validRepository,
      );
      await Future.wait([expiring.initialize(), valid.initialize()]);
      expect(expiringRepository.refreshCount, 1);
      expect(validRepository.refreshCount, 0);
    },
  );

  test(
    'duplicate login actions share a single authorization attempt',
    () async {
      final authorization = Completer<SessionRecord?>();
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) => authorization.future,
      );
      final store = MemorySessionStore();
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      final first = manager.signIn();
      final second = manager.signIn();
      await _flush();
      expect(repository.authorizationCount, 1);
      expect(manager.state.phase, AuthPhase.authorizing);
      authorization.complete(syntheticSessionRecord());
      await Future.wait([first, second]);
      expect(manager.state.phase, AuthPhase.signedIn);
      expect(store.writes, hasLength(1));
    },
  );

  test('an authorization adapter can report user cancellation', () async {
    final store = MemorySessionStore();
    final manager = managerFor(
      store: store,
      repository: SyntheticAuthRepository(onAuthorize: (_) async => null),
    );
    await manager.initialize();
    await manager.signIn();
    expect(manager.state.phase, AuthPhase.signedOut);
    expect(manager.state.failure, isNull);
    expect(store.writes, isEmpty);
  });

  test(
    'cancelling authorization prevents a late success from restoring it',
    () async {
      final authorization = Completer<SessionRecord?>();
      final store = MemorySessionStore();
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) => authorization.future,
      );
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      final login = manager.signIn();
      await _flush();
      manager.cancelSignIn();
      expect(repository.authorizations.single.isCancelled, isTrue);
      expect(manager.state.phase, AuthPhase.signedOut);
      authorization.complete(syntheticSessionRecord());
      await login;
      expect(manager.current, isNull);
      expect(store.writes, isEmpty);
    },
  );

  test('unavailable authorization does not start a fake login', () async {
    final repository = SyntheticAuthRepository(authorizationAvailable: false);
    final manager = managerFor(repository: repository);
    await manager.initialize();
    await manager.signIn();
    expect(repository.authorizationCount, 0);
    expect(manager.state.phase, AuthPhase.signedOut);
    expect(manager.state.authorizationAvailable, isFalse);
  });

  test('an authorization failure is safe and can be retried', () async {
    final repository = SyntheticAuthRepository(
      onAuthorize: (_) async => throw StateError('synthetic adapter failure'),
    );
    final manager = managerFor(repository: repository);
    await manager.initialize();
    await manager.signIn();
    expect(manager.state.issue, AuthIssue.authorize);
    expect(manager.state.failure!.kind, AppFailureKind.unknown);
    expect(manager.state.authFailureCode, 'AUTH-UNKNOWN');
    repository.onAuthorize = null;
    await manager.retry();
    expect(manager.state.phase, AuthPhase.signedIn);
    expect(manager.state.authFailureCode, isNull);
  });

  test('records that expire before commit are not stored or reported as parse failures', () async {
    final expired = syntheticSessionRecord(expiresAt: now);
    final store = MemorySessionStore();
    final repository = SyntheticAuthRepository(
      authorizationResult: expired,
      onRefresh: (_, _) async => expired,
    );
    final manager = managerFor(repository: repository, store: store);
    await manager.initialize();
    await manager.signIn();
    expect(manager.state.authFailureCode, 'AUTH-EXPIRED');
    expect(store.accountWrites, isEmpty);
    repository.authorizationResult = syntheticSessionRecord();
    await manager.retry();
    final current = manager.current!;
    await expectLater(
      manager.refresh(current, rejectedRevision: current.credentialRevision),
      throwsA(_failure(AppFailureKind.timeout)),
    );
    expect(manager.state.authFailureCode, 'REFRESH-EXPIRED');
    expect(manager.current, same(current));
    expect(store.accountWrites, hasLength(1));
  });

  test(
    'diagnostics distinguish refresh and discard invalid status values',
    () async {
      final store = MemorySessionStore(value: syntheticSessionRecord());
      var status = 403;
      final repository = SyntheticAuthRepository(
        onRefresh: (_, _) async => throw AppFailure(
          AppFailureKind.permissionDenied,
          authReason: AuthFailureReason.http,
          httpStatus: status,
        ),
      );
      final manager = managerFor(repository: repository, store: store);
      await manager.initialize();
      final current = manager.current!;
      for (final value in [403, 0, 600, 123456789]) {
        status = value;
        await expectLater(
          manager.refresh(
            current,
            rejectedRevision: current.credentialRevision,
          ),
          throwsA(_failure(AppFailureKind.permissionDenied)),
        );
        expect(
          manager.state.authFailureCode,
          status == 403 ? 'REFRESH-HTTP · HTTP 403' : 'REFRESH-HTTP',
        );
        expect(manager.current, same(current));
        expect(store.accountWrites, isEmpty);
      }
    },
  );

  test('a late storage restore cannot undo logout', () async {
    final restoration = Completer<SessionRecord?>();
    final store = MemorySessionStore(onRead: () => restoration.future);
    final manager = managerFor(store: store);
    final restoring = manager.initialize();
    await _flush();
    final logout = manager.signOut();
    restoration.complete(syntheticSessionRecord());
    await Future.wait([restoring, logout]);
    expect(manager.state.phase, AuthPhase.signedOut);
    expect(manager.current, isNull);
    expect(store.value, isNull);
  });

  test('concurrent refresh requests share one credential rotation', () async {
    final refreshed = Completer<SessionRecord>();
    final repository = SyntheticAuthRepository(
      onRefresh: (_, _) => refreshed.future,
    );
    final store = MemorySessionStore(value: syntheticSessionRecord());
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final session = manager.current!;
    final epoch = manager.state.accountEpoch;
    final first = manager.refresh(session, rejectedRevision: 0);
    final second = manager.refresh(session, rejectedRevision: 0);
    final waitingRequest = manager.ensureSession();
    await _flush();
    expect(repository.refreshCount, 1);
    expect(manager.state.phase, AuthPhase.refreshing);
    refreshed.complete(
      syntheticSessionRecord(accessToken: 'synthetic-new-access'),
    );
    await Future.wait([first, second, waitingRequest]);
    expect(manager.current, same(session));
    expect(manager.state.accountEpoch, epoch);
    expect(session.credentialRevision, 1);
    expect(session.authorizationHeader, 'Bearer synthetic-new-access');
    expect(store.writes, hasLength(1));
  });

  test(
    'a late rejection for the previous revision reuses newer credentials',
    () async {
      final repository = SyntheticAuthRepository();
      final manager = managerFor(
        repository: repository,
        store: MemorySessionStore(value: syntheticSessionRecord()),
      );
      await manager.initialize();
      final session = manager.current!;
      await manager.refresh(session, rejectedRevision: 0);
      await manager.refresh(session, rejectedRevision: 0);
      await manager.reject(session, rejectedRevision: 0);
      expect(repository.refreshCount, 1);
      expect(manager.current, same(session));
      expect(manager.state.phase, AuthPhase.signedIn);
    },
  );

  test('stale refresh and rejection await the current rotation', () async {
    final repository = SyntheticAuthRepository();
    final store = MemorySessionStore(value: syntheticSessionRecord());
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final session = manager.current!;
    await manager.refresh(session, rejectedRevision: 0);
    expect(session.credentialRevision, 1);

    final rotated = Completer<SessionRecord>();
    repository.onRefresh = (_, _) => rotated.future;
    final rotation = manager.refresh(session, rejectedRevision: 1);
    var staleRefreshFinished = false;
    var rejectionFinished = false;
    final staleRefresh = manager.refresh(session, rejectedRevision: 0);
    final rejection = manager.reject(session, rejectedRevision: 1);
    unawaited(
      staleRefresh.then<void>(
        (_) {
          staleRefreshFinished = true;
        },
        onError: (Object _, StackTrace _) {
          staleRefreshFinished = true;
        },
      ),
    );
    unawaited(
      rejection.then<void>(
        (_) {
          rejectionFinished = true;
        },
        onError: (Object _, StackTrace _) {
          rejectionFinished = true;
        },
      ),
    );
    await _flush();
    expect(repository.refreshCount, 2);
    expect(staleRefreshFinished, isFalse);
    expect(rejectionFinished, isFalse);
    expect(session.cancellation.isCancelled, isFalse);
    expect(manager.state.phase, AuthPhase.refreshing);

    rotated.complete(
      syntheticSessionRecord(accessToken: 'synthetic-revision-two'),
    );
    await Future.wait([rotation, staleRefresh, rejection]);
    expect(session.credentialRevision, 2);
    expect(session.authorizationHeader, 'Bearer synthetic-revision-two');
    expect(manager.current, same(session));
    expect(manager.state.phase, AuthPhase.signedIn);
    expect(store.clearCount, 0);
  });

  test(
    'temporary refresh failure preserves storage and supports retry',
    () async {
      final original = syntheticSessionRecord();
      final store = MemorySessionStore(value: original);
      final repository = SyntheticAuthRepository(
        onRefresh: (_, _) async =>
            throw const AppFailure(AppFailureKind.network),
      );
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      final session = manager.current!;
      await expectLater(
        manager.refresh(session, rejectedRevision: 0),
        throwsA(_failure(AppFailureKind.network)),
      );
      expect(manager.current, same(session));
      expect(store.value, same(original));
      expect(store.clearCount, 0);
      expect(manager.state.issue, AuthIssue.refresh);
      repository.onRefresh = null;
      await manager.retry();
      expect(manager.state.failure, isNull);
      expect(repository.refreshCount, 2);
      expect(manager.current, same(session));
    },
  );

  test(
    'revoked refresh invalidates the old account and clears storage',
    () async {
      final store = MemorySessionStore(value: syntheticSessionRecord());
      final repository = SyntheticAuthRepository(
        onRefresh: (_, _) async =>
            throw const AppFailure(AppFailureKind.authenticationRequired),
      );
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      final session = manager.current!;
      final epoch = manager.state.accountEpoch;
      await expectLater(
        manager.refresh(session, rejectedRevision: 0),
        throwsA(_failure(AppFailureKind.authenticationRequired)),
      );
      expect(session.cancellation.isCancelled, isTrue);
      expect(manager.current, isNull);
      expect(manager.state.phase, AuthPhase.requiresLogin);
      expect(manager.state.accountEpoch, greaterThan(epoch));
      expect(store.value, isNull);
    },
  );

  test('rejection of the current revision requires a new login', () async {
    final store = MemorySessionStore(value: syntheticSessionRecord());
    final manager = managerFor(store: store);
    await manager.initialize();
    final session = manager.current!;
    await manager.reject(session, rejectedRevision: 0);
    expect(manager.current, isNull);
    expect(session.cancellation.isCancelled, isTrue);
    expect(manager.state.phase, AuthPhase.requiresLogin);
    expect(store.value, isNull);
  });

  test('failed rotation persistence retries the new record without refreshing again', () async {
    final original = syntheticSessionRecord();
    final store = MemorySessionStore(
      value: original,
      onWrite: (_) async => throw StateError('synthetic write failure'),
    );
    final repository = SyntheticAuthRepository();
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final session = manager.current!;
    await expectLater(
      manager.refresh(session, rejectedRevision: 0),
      throwsA(_failure(AppFailureKind.unknown)),
    );
    expect(manager.state.issue, AuthIssue.persist);
    expect(session.authorizationHeader, 'Bearer synthetic-access');
    expect(store.value, same(original));
    store.onWrite = null;
    await manager.retry();
    expect(repository.refreshCount, 1);
    expect(store.value!.refreshToken, 'synthetic-refresh-rotated');
    expect(session.authorizationHeader, 'Bearer synthetic-access-rotated');
    expect(session.credentialRevision, 1);
    expect(manager.state.failure, isNull);
  });

  test(
    'an expired pending rotation renews using the latest refresh credential',
    () async {
      var currentTime = now;
      final store = MemorySessionStore(
        value: syntheticSessionRecord(),
        onWrite: (_) async => throw StateError('synthetic write failure'),
      );
      final pendingRecord = syntheticSessionRecord(
        accessToken: 'synthetic-pending-access',
        refreshToken: 'synthetic-pending-refresh',
        expiresAt: currentTime.add(const Duration(minutes: 1)),
      );
      final repository = SyntheticAuthRepository(
        onRefresh: (_, _) async => pendingRecord,
      );
      final manager = managerFor(
        store: store,
        repository: repository,
        clock: () => currentTime,
      );
      await manager.initialize();
      final session = manager.current!;
      await expectLater(
        manager.refresh(session, rejectedRevision: 0),
        throwsA(_failure(AppFailureKind.unknown)),
      );
      expect(manager.state.issue, AuthIssue.persist);

      currentTime = currentTime.add(const Duration(minutes: 2));
      store.onWrite = null;
      repository.onRefresh = (record, _) async {
        expect(record.refreshToken, 'synthetic-pending-refresh');
        return syntheticSessionRecord(
          accessToken: 'synthetic-renewed-access',
          refreshToken: 'synthetic-renewed-refresh',
          expiresAt: currentTime.add(const Duration(hours: 1)),
        );
      };
      final ready = await manager.ensureSession();
      expect(repository.refreshCount, 2);
      expect(ready, same(session));
      expect(ready.authorizationHeader, 'Bearer synthetic-renewed-access');
      expect(store.value!.refreshToken, 'synthetic-renewed-refresh');
      expect(store.value!.expiresAt.isAfter(currentTime), isTrue);
      expect(manager.state.failure, isNull);
    },
  );

  test(
    'initial authorization remains unavailable until its record is saved',
    () async {
      final store = MemorySessionStore(
        onWrite: (_) async => throw StateError('synthetic write failure'),
      );
      final repository = SyntheticAuthRepository();
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      await manager.signIn();
      expect(manager.current, isNull);
      expect(manager.state.phase, AuthPhase.signedOut);
      expect(manager.state.issue, AuthIssue.persist);
      store.onWrite = null;
      await manager.retry();
      expect(repository.authorizationCount, 1);
      expect(manager.state.phase, AuthPhase.signedIn);
      expect(store.value, isNotNull);
    },
  );

  test(
    'logout discards an unsaved authorization before a later retry',
    () async {
      final store = MemorySessionStore(
        onWrite: (_) async => throw StateError('synthetic write failure'),
      );
      final repository = SyntheticAuthRepository();
      final manager = managerFor(store: store, repository: repository);
      await manager.initialize();
      await manager.signIn();
      expect(manager.state.issue, AuthIssue.persist);
      expect(store.writes, hasLength(1));

      await manager.signOut();
      store.onWrite = null;
      await manager.retry();
      expect(manager.state.phase, AuthPhase.signedOut);
      expect(manager.current, isNull);
      expect(store.value, isNull);
      expect(store.writes, hasLength(1));
      expect(repository.authorizationCount, 1);
    },
  );

  test(
    'logout waits for an active old write before clearing its result',
    () async {
      final write = Completer<void>();
      final store = MemorySessionStore(
        value: syntheticSessionRecord(),
        onWrite: (_) => write.future,
      );
      final manager = managerFor(store: store);
      await manager.initialize();
      final session = manager.current!;
      final rotation = manager.refresh(session, rejectedRevision: 0);
      final rotationResult = expectLater(
        rotation,
        throwsA(isA<RequestCancelled>()),
      );
      await _flush();
      expect(store.writes, hasLength(1));
      final logout = manager.signOut();
      expect(manager.current, isNull);
      expect(session.cancellation.isCancelled, isTrue);
      expect(store.clearCount, 0);
      write.complete();
      await Future.wait([logout, rotationResult]);
      expect(store.value, isNull);
      expect(store.operations, ['read', 'write', 'clear']);
      expect(manager.state.phase, AuthPhase.signedOut);
    },
  );

  test('a late refresh cannot restore the account after logout', () async {
    final refreshed = Completer<SessionRecord>();
    final store = MemorySessionStore(value: syntheticSessionRecord());
    final repository = SyntheticAuthRepository(
      onRefresh: (_, _) => refreshed.future,
    );
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final rotation = manager.refresh(manager.current!, rejectedRevision: 0);
    final rotationResult = expectLater(
      rotation,
      throwsA(isA<RequestCancelled>()),
    );
    await _flush();
    await manager.signOut();
    refreshed.complete(
      syntheticSessionRecord(accessToken: 'synthetic-late-access'),
    );
    await rotationResult;
    expect(store.writes, isEmpty);
    expect(store.value, isNull);
    expect(manager.current, isNull);
    expect(manager.state.phase, AuthPhase.signedOut);
  });

  test(
    'logout cleanup failure is visible and retry clears the remaining record',
    () async {
      final store = MemorySessionStore(
        value: syntheticSessionRecord(),
        onClear: () async => throw StateError('synthetic clear failure'),
      );
      final manager = managerFor(store: store);
      await manager.initialize();
      await manager.signOut();
      expect(manager.current, isNull);
      expect(manager.state.phase, AuthPhase.signedOut);
      expect(manager.state.issue, AuthIssue.clear);
      expect(store.value, isNotNull);
      store.onClear = null;
      await manager.retry();
      expect(store.clearCount, 2);
      expect(store.value, isNull);
      expect(manager.state.failure, isNull);
    },
  );

  test('new authorization supersedes a pending old refresh', () async {
    final refreshed = Completer<SessionRecord>();
    final store = MemorySessionStore(value: syntheticSessionRecord());
    final repository = SyntheticAuthRepository(
      authorizationResult: syntheticSessionRecord(
        accountId: 'synthetic-second-account',
      ),
      onRefresh: (_, _) => refreshed.future,
    );
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final previous = manager.current!;
    final rotation = manager.refresh(previous, rejectedRevision: 0);
    final rotationResult = expectLater(
      rotation,
      throwsA(isA<RequestCancelled>()),
    );
    await _flush();
    await manager.signIn();
    final replacement = manager.current!;
    refreshed.complete(
      syntheticSessionRecord(accessToken: 'synthetic-old-refresh-result'),
    );
    await rotationResult;
    expect(previous.cancellation.isCancelled, isTrue);
    expect(manager.current, same(replacement));
    expect(replacement.accountEpoch, greaterThan(previous.accountEpoch));
    expect(store.value!.accountId, 'synthetic-second-account');
  });

  test('disposal ignores a late authorization completion', () async {
    final authorization = Completer<SessionRecord?>();
    final store = MemorySessionStore();
    final repository = SyntheticAuthRepository(
      onAuthorize: (_) => authorization.future,
    );
    final manager = managerFor(store: store, repository: repository);
    await manager.initialize();
    final login = manager.signIn();
    await _flush();
    manager.dispose();
    authorization.complete(syntheticSessionRecord());
    await login;
    expect(repository.authorizations.single.isCancelled, isTrue);
    expect(store.writes, isEmpty);
    expect(manager.current, isNull);
  });

  test(
    'disposal releases callers waiting for an unfinished storage read',
    () async {
      final restoration = Completer<SessionRecord?>();
      final store = MemorySessionStore(onRead: () => restoration.future);
      final manager = managerFor(store: store);
      final changes = <AuthState>[];
      final subscription = manager.changes.listen(changes.add);
      addTearDown(subscription.cancel);
      final initializing = expectLater(
        manager.initialize(),
        throwsA(isA<RequestCancelled>()),
      );
      final acquiring = expectLater(
        manager.ensureSession(),
        throwsA(isA<RequestCancelled>()),
      );
      await _flush();
      expect(store.readCount, 1);
      manager.dispose();
      await Future.wait([initializing, acquiring])
          .timeout(const Duration(seconds: 1));
      final stoppedState = manager.state;
      final stoppedChanges = changes.length;

      restoration.complete(syntheticSessionRecord());
      await _flush();
      expect(manager.state, same(stoppedState));
      expect(changes, hasLength(stoppedChanges));
      expect(manager.current, isNull);
      expect(store.writes, isEmpty);
    },
  );

  test('diagnostic representations contain no record values', () async {
    final manager = managerFor(
      store: MemorySessionStore(value: syntheticSessionRecord()),
    );
    await manager.initialize();
    expect(syntheticSessionRecord().toString(), 'SessionRecord');
    expect(manager.current.toString(), 'ApiSession');
    expect(manager.state.toString(), 'AuthState(signedIn)');
  });
}

Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

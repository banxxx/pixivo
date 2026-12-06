import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

import '../../support/auth_fakes.dart';

void main() {
  late MemorySessionStore store;
  late SyntheticAuthRepository repository;
  late AuthSessionManager manager;
  final now = DateTime.utc(2026, 12, 5);
  SessionRecord record(
    String id, {
    String revision = 'first',
    bool expired = false,
  }) => syntheticSessionRecord(
    accountId: id,
    accessToken: 'synthetic-$id-$revision',
    refreshToken: 'synthetic-refresh-$id-$revision',
    expiresAt: expired ? now : DateTime.utc(2030),
  );

  setUp(() async {
    store = MemorySessionStore(
      accounts: SessionCollection(
        accounts: [
          StoredAccount(id: 'A', session: record('A')),
          StoredAccount(id: 'B', session: record('B')),
        ],
        activeId: 'A',
      ),
    );
    repository = SyntheticAuthRepository(authorizationResult: record('C'));
    manager = AuthSessionManager(
      repository: repository,
      store: store,
      now: () => now,
    );
    await manager.initialize();
  });
  tearDown(() => manager.dispose());

  test('selection is durable and creates a fresh account epoch', () async {
    final old = manager.current!;
    await manager.switchAccount('B');
    expect(manager.state.userId, 'B');
    expect(old.cancellation.isCancelled, isTrue);
    expect(manager.current!.accountEpoch, greaterThan(old.accountEpoch));
    expect(manager.current!.accountScope, isNot(old.accountScope));
    expect(store.accounts.activeId, 'B');
    final restored = AuthSessionManager(
      repository: repository,
      store: store,
      now: () => now,
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.state.userId, 'B');
    expect(restored.state.accounts, hasLength(2));
    await manager.switchAccount('A');
    expect(manager.current!.accountScope, old.accountScope);
    expect(manager.current!.accountEpoch, greaterThan(old.accountEpoch));
  });

  test('duplicate selection does not reset the active session', () async {
    final old = manager.current;
    await manager.switchAccount('A');
    await manager.switchAccount('missing');
    expect(manager.current, same(old));
    expect(store.accountWrites, isEmpty);
  });

  test('add preserves the other accounts and duplicate identity replaces its record', () async {
    await manager.signIn();
    expect(store.accounts.accounts.map((a) => a.id), ['A', 'B', 'C']);
    expect(manager.state.userId, 'C');
    repository.authorizationResult = record('A', revision: 'new');
    await manager.signIn();
    expect(store.accounts.accounts.map((a) => a.id), ['A', 'B', 'C']);
    expect(store.value!.accessToken, 'synthetic-A-new');
    expect(manager.state.userId, 'A');
  });

  test(
    'cancel or failed addition restores the selected account and saved list',
    () async {
      final callback = Completer<SessionRecord?>();
      repository.onAuthorize = (_) => callback.future;
      final adding = manager.signIn();
      await flush();
      expect(manager.current, isNull);
      manager.cancelSignIn();
      callback.complete(record('C'));
      await adding;
      expect(manager.state.userId, 'A');
      expect(store.accounts.accounts, hasLength(2));
      repository.onAuthorize = (_) async =>
          throw const AppFailure(AppFailureKind.network);
      await manager.signIn();
      expect(manager.state.userId, 'A');
      expect(manager.state.issue, AuthIssue.authorize);
      repository.onAuthorize = null;
      await manager.retry();
      expect(manager.state.userId, 'C');
      expect(store.accounts.accounts, hasLength(3));
    },
  );

  test(
    'browser cancellation preserves previous account with no storage write',
    () async {
      repository.onAuthorize = (_) async => null;
      await manager.signIn();
      expect(manager.state.userId, 'A');
      expect(store.accountWrites, isEmpty);
      expect(store.clearCount, 0);
    },
  );

  test(
    'failed add save retries the pending account without reauthorizing',
    () async {
      store.onWriteAccounts = (_) async =>
          throw const AppFailure(AppFailureKind.storage);
      await manager.signIn();
      expect(manager.state.issue, AuthIssue.persist);
      expect(manager.state.userId, 'A');
      expect(store.accounts.accounts, hasLength(2));
      store.onWriteAccounts = null;
      await manager.retry();
      expect(manager.state.userId, 'C');
      expect(repository.authorizationCount, 1);
      expect(store.accounts.accounts, hasLength(3));
    },
  );

  test('reauthorization rejects a different identity and can retry the same target', () async {
    await manager.reauthorize('B');
    expect(manager.state.issue, AuthIssue.identity);
    expect(manager.state.userId, 'A');
    expect(store.accountWrites, isEmpty);
    repository.authorizationResult = record('B', revision: 'renewed');
    await manager.retry();
    expect(manager.state.userId, 'B');
    expect(store.accounts.accounts, hasLength(2));
    expect(store.value!.accessToken, 'synthetic-B-renewed');
  });

  test('guest mode preserves accounts across a new manager', () async {
    await manager.useGuest();
    expect(manager.state.isGuest, isTrue);
    expect(store.accounts.guestSelected, isTrue);
    expect(manager.current, isNull);
    expect(manager.state.phase, AuthPhase.signedOut);
    expect(manager.state.accounts, hasLength(2));
    expect(store.accounts.activeId, isNull);
    final restored = AuthSessionManager(
      repository: repository,
      store: store,
      now: () => now,
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.current, isNull);
    expect(restored.state.isGuest, isTrue);
    await restored.switchAccount('B');
    expect(restored.state.isGuest, isFalse);
    expect(restored.state.userId, 'B');
  });

  test(
    'first guest choice persists and a failed selection remains retryable',
    () async {
      final empty = MemorySessionStore(accounts: SessionCollection());
      final fresh = AuthSessionManager(
        repository: repository,
        store: empty,
        now: () => now,
      );
      addTearDown(fresh.dispose);
      await fresh.initialize();
      expect(fresh.state.isGuest, isFalse);
      empty.onWriteAccounts = (_) async =>
          throw const AppFailure(AppFailureKind.storage);
      await fresh.useGuest();
      expect(fresh.state.isGuest, isFalse);
      expect(fresh.state.issue, AuthIssue.select);
      empty.onWriteAccounts = null;
      await fresh.retry();
      expect(fresh.state.isGuest, isTrue);
      expect(empty.accounts.guestSelected, isTrue);
      final epoch = fresh.state.accountEpoch;
      await fresh.useGuest();
      expect(fresh.state.accountEpoch, epoch);
      await fresh.clearAllAccounts();
      expect(fresh.state.isGuest, isFalse);
    },
  );

  test(
    'sign-out removes only the selected account and never auto selects another',
    () async {
      await manager.signOut();
      expect(manager.state.isGuest, isFalse);
      expect(manager.state.phase, AuthPhase.signedOut);
      expect(manager.state.selectedAccountId, isNull);
      expect(store.accounts.accounts.single.id, 'B');
      expect(store.accounts.activeId, isNull);
      await manager.switchAccount('B');
      expect(manager.state.userId, 'B');
    },
  );

  test(
    'removing an inactive account keeps the current session and epoch',
    () async {
      final session = manager.current;
      await manager.removeAccount('B');
      expect(manager.current, same(session));
      expect(manager.state.userId, 'A');
      expect(store.accounts.accounts.single.id, 'A');
    },
  );

  test('failed removal retries only that removal', () async {
    store.onWriteAccounts = (_) async =>
        throw const AppFailure(AppFailureKind.storage);
    await manager.removeAccount('A');
    expect(manager.current, isNull);
    expect(manager.state.issue, AuthIssue.clear);
    expect(store.accounts.accounts, hasLength(2));
    await manager.switchAccount('B');
    expect(manager.current, isNull);
    store.onWriteAccounts = null;
    await manager.retry();
    expect(store.accounts.accounts.single.id, 'B');
    expect(manager.state.phase, AuthPhase.signedOut);
  });

  test(
    'clear all accounts does not report success on storage failure',
    () async {
      store.onClear = () async =>
          throw const AppFailure(AppFailureKind.storage);
      await manager.clearAllAccounts();
      expect(manager.current, isNull);
      expect(manager.state.issue, AuthIssue.clear);
      expect(store.accounts.accounts, hasLength(2));
      store.onClear = null;
      await manager.retry();
      expect(store.accounts.accounts, isEmpty);
      expect(manager.state.accounts, isEmpty);
      expect(manager.state.issue, isNull);
    },
  );

  test('selection failure restores the original session and explicit retry selects target', () async {
    store.onWriteAccounts = (_) async =>
        throw const AppFailure(AppFailureKind.storage);
    await manager.switchAccount('B');
    expect(manager.state.userId, 'A');
    expect(manager.state.issue, AuthIssue.select);
    expect(store.accounts.activeId, 'A');
    store.onWriteAccounts = null;
    await manager.retry();
    expect(manager.state.userId, 'B');
  });

  test(
    'late A refresh is cancelled and cannot write over selected B',
    () async {
      final response = Completer<SessionRecord>();
      repository.onRefresh = (_, _) => response.future;
      final session = manager.current!;
      final pending = manager.refresh(session, rejectedRevision: 0);
      final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
      await flush();
      await manager.switchAccount('B');
      response.complete(record('A', revision: 'late'));
      await assertion;
      expect(manager.state.userId, 'B');
      expect(
        store.accounts.account('A')!.session!.accessToken,
        'synthetic-A-first',
      );
      expect(store.accounts.activeId, 'B');
    },
  );

  test('selection waits for started rotation write and preserves its newest durable record', () async {
    final writing = Completer<void>();
    store.onWriteAccounts = (_) => writing.future;
    repository.onRefresh = (_, _) async => record('A', revision: 'rotated');
    final pending = manager.refresh(manager.current!, rejectedRevision: 0);
    final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await flush();
    final switching = manager.switchAccount('B');
    await flush();
    expect(manager.state.phase, AuthPhase.switching);
    expect(manager.current, isNull);
    writing.complete();
    await Future.wait([switching, assertion]);
    expect(store.accounts.activeId, 'B');
    expect(
      store.accounts.account('A')!.session!.accessToken,
      'synthetic-A-rotated',
    );
    await manager.switchAccount('A');
    expect(manager.current!.authorizationHeader, 'Bearer synthetic-A-rotated');
  });

  test(
    'failed rotation is persisted with a selection before returning to A',
    () async {
      store.onWriteAccounts = (_) async =>
          throw const AppFailure(AppFailureKind.storage);
      repository.onRefresh = (_, _) async => record('A', revision: 'rotated');
      await expectLater(
        manager.refresh(manager.current!, rejectedRevision: 0),
        throwsA(isA<AppFailure>()),
      );
      store.onWriteAccounts = null;
      await manager.switchAccount('B');
      expect(
        store.accounts.account('A')!.session!.refreshToken,
        'synthetic-refresh-A-rotated',
      );
      await manager.switchAccount('A');
      await manager.ensureSession();
      expect(repository.refreshCount, 1);
      expect(
        manager.current!.authorizationHeader,
        'Bearer synthetic-A-rotated',
      );
    },
  );

  test(
    'explicit revocation retains only an account entry and leaves B usable',
    () async {
      await manager.reject(manager.current!, rejectedRevision: 0);
      expect(manager.state.phase, AuthPhase.requiresLogin);
      expect(manager.state.selectedAccountId, 'A');
      expect(manager.state.userId, isNull);
      expect(store.accounts.account('A')!.session, isNull);
      expect(manager.state.accounts.first.requiresLogin, isTrue);
      await manager.removeAccount('B');
      expect(manager.state.phase, AuthPhase.requiresLogin);
      expect(manager.state.selectedAccountId, 'A');
      repository.authorizationResult = record('A');
      await manager.reauthorize('A');
      expect(manager.state.userId, 'A');
    },
  );

  test(
    'selecting an expired saved account refreshes only that identity',
    () async {
      repository.authorizationResult = record('B');
      await manager.signIn();
      await manager.reject(manager.current!, rejectedRevision: 0);
      await manager.switchAccount('A');
      expect(manager.state.userId, 'A');
      await manager.switchAccount('B');
      expect(manager.state.phase, AuthPhase.requiresLogin);
      expect(manager.current, isNull);
      expect(manager.state.selectedAccountId, 'B');
      expect(store.accounts.account('A')!.session, isNotNull);
    },
  );

  test('a started authorization save cannot be cancelled and duplicate clicks share it', () async {
    final writing = Completer<void>();
    store.onWriteAccounts = (_) => writing.future;
    final adding = manager.signIn();
    await flush();
    expect(manager.state.canCancelAuthorization, isFalse);
    manager.cancelSignIn();
    final duplicate = manager.signIn();
    writing.complete();
    await Future.wait([adding, duplicate]);
    expect(manager.state.userId, 'C');
    expect(repository.authorizationCount, 1);
    expect(store.accounts.accounts, hasLength(3));
  });

  test(
    'logout during an add save removes the inflight new account too',
    () async {
      final writing = Completer<void>();
      store.onWriteAccounts = (_) => writing.future;
      final adding = manager.signIn();
      await flush();
      final logout = manager.signOut();
      writing.complete();
      await Future.wait([adding, logout]);
      expect(manager.state.phase, AuthPhase.signedOut);
      expect(store.accounts.accounts.single.id, 'B');
      expect(store.accounts.activeId, isNull);
    },
  );

  test('overlapping selections use one durable target', () async {
    final writing = Completer<void>();
    store.onWriteAccounts = (_) => writing.future;
    final first = manager.switchAccount('B');
    await flush();
    await manager.switchAccount('A');
    writing.complete();
    await first;
    expect(manager.state.userId, 'B');
    expect(store.accounts.activeId, 'B');
  });

  test(
    'selecting an expired saved session rotates that account before use',
    () async {
      manager.dispose();
      store.accounts = store.accounts.put(
        StoredAccount(id: 'B', session: record('B', expired: true)),
      );
      repository.onRefresh = (session, _) async =>
          record(session.accountId, revision: 'rotated');
      manager = AuthSessionManager(
        repository: repository,
        store: store,
        now: () => now,
      );
      await manager.initialize();
      expect(repository.refreshCount, 0);
      await manager.switchAccount('B');
      expect(repository.refreshRecords.single.accountId, 'B');
      expect(
        manager.current!.authorizationHeader,
        'Bearer synthetic-B-rotated',
      );
      expect(
        store.accounts.account('A')!.session!.accessToken,
        'synthetic-A-first',
      );
    },
  );

  test('failed inactive removal keeps its retry through automatic refresh attempts', () async {
    store.onWriteAccounts = (_) async =>
        throw const AppFailure(AppFailureKind.storage);
    await manager.removeAccount('B');
    final session = manager.current!;
    expect(manager.state.issue, AuthIssue.clear);
    await expectLater(
      manager.refresh(session, rejectedRevision: 0),
      throwsA(isA<AppFailure>()),
    );
    expect(repository.refreshCount, 0);
    expect(manager.state.issue, AuthIssue.clear);
    store.onWriteAccounts = null;
    await manager.retry();
    expect(manager.current, same(session));
    expect(store.accounts.accounts.single.id, 'A');
  });

  test(
    'retrying a failed add invalidates the prior temporary session handle',
    () async {
      store.onWriteAccounts = (_) async =>
          throw const AppFailure(AppFailureKind.storage);
      await manager.signIn();
      final old = manager.current!;
      await manager.retry();
      expect(old.cancellation.isCancelled, isTrue);
      expect(manager.state.userId, 'A');
      expect(manager.state.issue, AuthIssue.persist);
      store.onWriteAccounts = null;
      await manager.retry();
      expect(manager.state.userId, 'C');
    },
  );

  test(
    'unknown stored version blocks additions until reread or explicit clear',
    () async {
      manager.dispose();
      store.onRead = () async =>
          throw const AppFailure(AppFailureKind.invalidData);
      manager = AuthSessionManager(
        repository: repository,
        store: store,
        now: () => now,
      );
      await manager.initialize();
      await manager.signIn();
      expect(repository.authorizationCount, 0);
      expect(store.accountWrites, isEmpty);
      expect(manager.state.issue, AuthIssue.restore);
      store.onRead = null;
      await manager.retry();
      expect(manager.state.userId, 'A');
    },
  );
}

Future<void> flush() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

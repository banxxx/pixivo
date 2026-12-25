import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/application/login_recovery.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

import '../../support/auth_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/login_recovery_fakes.dart';
import '../../support/novel_detail_fakes.dart';

void main() {
  Future<LoginRecoveryFixture> mount(
    WidgetTester t, {
    LoginRecoveryFixture? fixture,
    String route = '/novels/810001',
    bool large = false,
    bool dark = false,
  }) async {
    final f = fixture ?? LoginRecoveryFixture();
    await f.mount(t, route: route, large: large, dark: dark);
    addTearDown(() => f.dispose(t));
    return f;
  }

  Finder key(String key) => find.byKey(ValueKey(key));
  FilledButton button(WidgetTester t, String name) =>
      t.widget<FilledButton>(key(name));
  Future<void> start(WidgetTester t) async {
    await openLoginRecovery(t);
    await recoveryTap(t, 'login-recovery-primary');
  }

  testWidgets(
    'Z1 prompt is explicit and dismiss preserves source without writes',
    (t) async {
      final f = await mount(t);
      expect(key('login-recovery-dialog'), findsNothing);
      await openLoginRecovery(t);
      expect(find.text('需要重新登录'), findsOneWidget);
      expect(f.authRepository.authorizationCount, 0);
      final coordinator = f.container.read(loginRecoveryProvider.notifier);
      expect(coordinator.begin('/novels/810001'), isNull);
      await recoveryTap(t, 'login-recovery-secondary');
      expect(f.route, '/novels/810001');
      expect(f.remote.writes, 0);
      expect(f.container.read(loginRecoveryProvider), isNull);
      expect(find.byType(AppActionFeedback), findsNothing);
    },
  );

  testWidgets(
    'Z1 repeated authorization taps start one transaction and disable waiting',
    (t) async {
      final gate = Completer<SessionRecord?>();
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) => gate.future,
          ),
        ),
      );
      await start(t);
      await t.tap(key('login-recovery-primary'));
      await t.pump();
      expect(f.authRepository.authorizationCount, 1);
      expect(button(t, 'login-recovery-primary').onPressed, isNull);
      expect(find.text('正在等待登录完成'), findsOneWidget);
      expect(f.route, '/novels/810001');
      expect(f.remote.writes, 0);
      await recoveryTap(t, 'login-recovery-secondary');
      gate.complete(syntheticSessionRecord());
      await settleImageWidgets(t);
      expect(f.manager.state.hasSession, isFalse);
      expect(f.store.writes, isEmpty);
      expect(find.text('已取消登录，公开内容可继续查看'), findsOneWidget);
      expect(f.route, '/novels/810001');
    },
  );

  testWidgets(
    'Z1 platform cancellation returns source and does not persist a session',
    (t) async {
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) async => null,
          ),
        ),
      );
      await start(t);
      expect(find.text('已取消登录，公开内容可继续查看'), findsOneWidget);
      expect(f.store.writes, isEmpty);
      expect(f.remote.writes, 0);
      expect(f.route, '/novels/810001');
    },
  );

  testWidgets(
    'Z1 authentication timeout names the failed stage and preserves the source',
    (t) async {
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) async =>
                throw const AppFailure.timeout(TimeoutStage.receive),
          ),
        ),
      );
      await start(t);
      expect(find.textContaining('等待 Pixiv 认证服务响应超时'), findsOneWidget);
      expect(f.route, '/novels/810001');
      expect(f.authRepository.authorizationCount, 1);
      expect(f.remote.writes, 0);
      await recoveryTap(t, 'login-recovery-secondary');
    },
  );

  testWidgets(
    'Z1 shows a secure connection diagnostic without raw error details',
    (t) async {
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) async => throw const AppFailure(
              AppFailureKind.unknown,
              authReason: AuthFailureReason.tls,
            ),
          ),
        ),
      );
      await start(t);
      expect(find.textContaining('无法与 Pixiv 建立安全连接'), findsOneWidget);
      expect(find.textContaining('AUTH-TLS'), findsOneWidget);
      expect(f.store.accountWrites, isEmpty);
      await recoveryTap(t, 'login-recovery-secondary');
      expect(f.route, '/novels/810001');
    },
  );

  testWidgets(
    'Z1 failure retries explicit authorization without replaying bookmark',
    (t) async {
      final repo = SyntheticAuthRepository(
        onAuthorize: (_) async =>
            throw const AppFailure(AppFailureKind.network),
      );
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(authRepository: repo),
      );
      await start(t);
      expect(find.text('这次登录未完成'), findsOneWidget);
      expect(f.route, '/novels/810001');
      repo.onAuthorize = null;
      await recoveryTap(t, 'login-recovery-primary');
      expect(f.manager.state.hasSession, isTrue);
      expect(repo.authorizationCount, 2);
      expect(f.remote.writes, 0);
      expect(find.text('登录已完成，请再次点击收藏'), findsOneWidget);
      expect(f.route, '/novels/810001');
      expect(key('login-recovery-dialog'), findsNothing);
    },
  );

  testWidgets(
    'Z1 source expansion and scroll survive owned authorization epochs',
    (t) async {
      final gate = Completer<SessionRecord?>();
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) => gate.future,
          ),
        ),
      );
      await recoveryTap(t, 'novel-caption-toggle');
      final scroll = find.byKey(const PageStorageKey('novel-detail-scroll'));
      await t.drag(scroll, const Offset(0, -120));
      await t.pumpAndSettle();
      final before = t
          .state<ScrollableState>(
            find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first,
          )
          .position
          .pixels;
      await start(t);
      expect(t.widget<Text>(key('novel-caption')).maxLines, isNull);
      gate.complete(syntheticSessionRecord());
      await settleImageWidgets(t);
      expect(f.route, '/novels/810001');
      expect(t.widget<Text>(key('novel-caption')).maxLines, isNull);
      final after = t
          .state<ScrollableState>(
            find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first,
          )
          .position
          .pixels;
      expect(after, before);
      expect(f.remote.writes, 0);
    },
  );

  testWidgets(
    'Z1 account save failure retries storage without another authorization',
    (t) async {
      final f = LoginRecoveryFixture();
      f.store.onWriteAccounts = (_) async =>
          throw StateError('synthetic storage');
      await mount(t, fixture: f);
      await start(t);
      expect(f.manager.state.issue, AuthIssue.persist);
      expect(find.text('这次登录未完成'), findsOneWidget);
      f.store.onWriteAccounts = null;
      await recoveryTap(t, 'login-recovery-primary');
      expect(f.manager.state.hasSession, isTrue);
      expect(f.authRepository.authorizationCount, 1);
      expect(f.remote.writes, 0);
      expect(f.route, '/novels/810001');
    },
  );

  testWidgets('Z1 cannot cancel account commit already in progress', (t) async {
    final saved = Completer<void>();
    final f = LoginRecoveryFixture();
    f.store.onWriteAccounts = (_) => saved.future;
    await mount(t, fixture: f);
    await start(t);
    expect(f.manager.state.canCancelAuthorization, isFalse);
    expect(button(t, 'login-recovery-secondary').onPressed, isNull);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(key('login-recovery-dialog'), findsOneWidget);
    saved.complete();
    await settleImageWidgets(t);
    expect(f.manager.state.hasSession, isTrue);
    expect(f.remote.writes, 0);
  });

  testWidgets('Z1 reauthorization rejects a different account identity', (
    t,
  ) async {
    final f = await mount(
      t,
      fixture: LoginRecoveryFixture(
        authRepository: SyntheticAuthRepository(
          authorizationResult: syntheticSessionRecord(accountId: 'other'),
        ),
      ),
    );
    await start(t);
    expect(f.manager.state.issue, AuthIssue.identity);
    expect(f.manager.state.hasSession, isFalse);
    expect(f.store.writes, isEmpty);
    await recoveryTap(t, 'login-recovery-secondary');
    expect(f.route, '/novels/810001');
    expect(f.remote.writes, 0);
  });

  testWidgets(
    'Z1 system back cancels pending authorization with late result isolation',
    (t) async {
      final gate = Completer<SessionRecord?>();
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            onAuthorize: (_) => gate.future,
          ),
        ),
      );
      await start(t);
      await t.binding.handlePopRoute();
      await settleImageWidgets(t);
      expect(key('login-recovery-dialog'), findsNothing);
      expect(f.authRepository.authorizations.single.isCancelled, isTrue);
      gate.complete(syntheticSessionRecord());
      await settleImageWidgets(t);
      expect(f.manager.state.hasSession, isFalse);
      expect(f.route, '/novels/810001');
    },
  );

  for (final change in ['repository', 'manager', 'route', 'account', 'gate']) {
    testWidgets(
      'Z1 $change change ends pending recovery and ignores late completion',
      (t) async {
        final gate = Completer<SessionRecord?>();
        final f = await mount(
          t,
          fixture: LoginRecoveryFixture(
            authRepository: SyntheticAuthRepository(
              onAuthorize: (_) => gate.future,
            ),
          ),
        );
        await start(t);
        final oldManager = f.manager;
        switch (change) {
          case 'repository':
            f.remote = DetailRemote();
            f.container.invalidate(novelRepositoryProvider);
          case 'manager':
            f.manager = f.createManager();
            await f.manager.initialize();
            f.container.invalidate(authSessionManagerProvider);
          case 'route':
            f.router.go('/home');
          case 'account':
            await f.manager.useGuest();
          case 'gate':
            await f.container
                .read(contentControlsProvider.notifier)
                .addRule(
                  HiddenContentRule(
                    kind: HiddenContentKind.artist,
                    value: '810100',
                  ),
                );
        }
        if (change == 'gate') {
          // Account invalidation schedules the root transition after this frame.
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
        }
        await settleImageWidgets(t);
        gate.complete(syntheticSessionRecord());
        await settleImageWidgets(t);
        expect(oldManager.state.hasSession, isFalse);
        expect(key('login-recovery-dialog'), findsNothing);
        expect(find.text('登录已完成，请再次点击收藏'), findsNothing);
        expect(f.remote.writes, 0);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Z1 unavailable authorization has an explanation and disabled action',
    (t) async {
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          authRepository: SyntheticAuthRepository(
            authorizationAvailable: false,
          ),
        ),
      );
      await openLoginRecovery(t);
      expect(button(t, 'login-recovery-primary').onPressed, isNull);
      expect(find.text('当前未提供授权能力，请稍后重试。'), findsOneWidget);
      await recoveryTap(t, 'login-recovery-secondary');
      expect(f.authRepository.authorizationCount, 0);
    },
  );

  testWidgets('Z1 author-list expiry retains the existing login gate', (
    t,
  ) async {
    final f = await mount(t, route: '/novels/810001/author');
    await t.tap(find.byTooltip('收藏').first);
    await settleImageWidgets(t);
    expect(key('novel-login-dialog'), findsOneWidget);
    expect(key('login-recovery-dialog'), findsNothing);
    await recoveryTap(t, 'novel-login-cancel');
    expect(f.route, '/novels/810001/author');
    expect(f.remote.writes, 0);
  });

  testWidgets(
    'Z1 session expiry keeps detail route but hides old data until public reload',
    (t) async {
      final f = await mount(
        t,
        fixture: LoginRecoveryFixture(
          store: MemorySessionStore(value: syntheticSessionRecord()),
        ),
      );
      final pending = Completer<Novel>();
      f.remote.detailGate = pending;
      final session = f.manager.current!;
      await f.manager.reject(
        session,
        rejectedRevision: session.credentialRevision,
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(f.route, '/novels/810001');
      expect(key('novel-detail-cover'), findsNothing);
      expect(key('login-recovery-dialog'), findsNothing);
      f.remote.detailGate = null;
      pending.complete(detailSample());
      await settleImageWidgets(t);
      await openLoginRecovery(t);
      expect(find.text('需要重新登录'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );

  testWidgets('Z1 unrelated account removal still resets navigation normally', (
    t,
  ) async {
    final f = await mount(
      t,
      fixture: LoginRecoveryFixture(
        store: MemorySessionStore(value: syntheticSessionRecord()),
      ),
    );
    await f.manager.signOut();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await settleImageWidgets(t);
    expect(f.route, '/home');
    expect(key('login-recovery-dialog'), findsNothing);
    expect(f.remote.writes, 0);
  });

  testWidgets(
    'Z1 dark small screen large text scrolls to both recovery actions',
    (t) async {
      await mount(t, large: true, dark: true);
      await openLoginRecovery(t);
      for (final action in [
        'login-recovery-primary',
        'login-recovery-secondary',
      ]) {
        await t.ensureVisible(key(action));
        await t.pumpAndSettle();
        expect(key(action).hitTestable(), findsOneWidget);
      }
      final semantics = t.ensureSemantics();
      expect(
        t.getSemantics(key('login-recovery-title')).label,
        contains('需要重新登录'),
      );
      semantics.dispose();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Z1.4 explicit guest selection shows feedback on real recommendation root',
    (t) async {
      final f = await mount(t, route: '/login');
      await recoveryTap(t, 'welcome-guest');
      expect(f.route, '/home');
      expect(f.manager.state.isGuest, isTrue);
      expect(f.store.accounts.guestSelected, isTrue);
      expect(find.text('已切换为游客，登录后可恢复收藏操作'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(f.remote.writes, 0);
    },
  );

  testWidgets(
    'Z1.4 guest persistence failure cannot claim success before retry',
    (t) async {
      final f = LoginRecoveryFixture();
      f.store.onWriteAccounts = (_) async =>
          throw StateError('synthetic storage');
      await mount(t, fixture: f, route: '/login');
      await recoveryTap(t, 'welcome-guest');
      expect(f.route, '/login');
      expect(find.text('已切换为游客，登录后可恢复收藏操作'), findsNothing);
      f.store.onWriteAccounts = null;
      await t.ensureVisible(find.text('重试切换'));
      await t.tap(find.text('重试切换'));
      await settleImageWidgets(t);
      expect(f.route, '/home');
      expect(find.text('已切换为游客，登录后可恢复收藏操作'), findsOneWidget);
    },
  );

  testWidgets('Z1.4 restored guest does not emit a fresh switch notification', (
    t,
  ) async {
    await mount(
      t,
      route: '/home',
      fixture: LoginRecoveryFixture(
        store: MemorySessionStore(
          accounts: SessionCollection(guestSelected: true),
        ),
      ),
    );
    expect(find.text('已切换为游客，登录后可恢复收藏操作'), findsNothing);
    expect(t.takeException(), isNull);
  });
}

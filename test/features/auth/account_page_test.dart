import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/auth/presentation/account_page.dart';
import 'package:pixivo/features/auth/presentation/login_page.dart';

import '../../support/auth_fakes.dart';

void main() {
  AuthSessionManager createManager({
    MemorySessionStore? store,
    SyntheticAuthRepository? repository,
  }) {
    final manager = AuthSessionManager(
      repository: repository ?? SyntheticAuthRepository(),
      store: store ?? MemorySessionStore(),
      now: () => DateTime.utc(2026, 12, 4),
    );
    addTearDown(manager.dispose);
    return manager;
  }

  testWidgets('unconfigured authorization has an honest unavailable state', (
    tester,
  ) async {
    await _mountAccount(tester);
    expect(find.text('登录功能准备中'), findsOneWidget);
    expect(find.text('登录 Pixiv'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets(
    'restoration exposes progress before login actions become ready',
    (tester) async {
      final restoration = Completer<SessionRecord?>();
      final manager = createManager(
        store: MemorySessionStore(onRead: () => restoration.future),
      );
      await _mountAccount(tester, manager: manager, settle: false);
      expect(find.text('正在恢复登录状态'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('登录 Pixiv'), findsNothing);
      restoration.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('尚未登录'), findsOneWidget);
      expect(find.text('登录 Pixiv'), findsOneWidget);
    },
  );

  testWidgets('authorization can be cancelled and ignores a late completion', (
    tester,
  ) async {
    final authorization = Completer<SessionRecord?>();
    final repository = SyntheticAuthRepository(
      onAuthorize: (_) => authorization.future,
    );
    final store = MemorySessionStore();
    final manager = createManager(store: store, repository: repository);
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pump();
    await tester.pump();
    expect(find.text('正在等待授权'), findsOneWidget);
    expect(find.text('登录 Pixiv'), findsNothing);
    expect(repository.authorizationCount, 1);
    await tester.tap(find.text('取消授权'));
    await tester.pumpAndSettle();
    expect(find.text('尚未登录'), findsOneWidget);
    expect(repository.authorizations.single.isCancelled, isTrue);
    authorization.complete(syntheticSessionRecord());
    await tester.pumpAndSettle();
    expect(manager.current, isNull);
    expect(store.value, isNull);
  });

  testWidgets('sign-in and confirmed sign-out use the account page actions', (
    tester,
  ) async {
    final store = MemorySessionStore();
    final manager = createManager(store: store);
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pumpAndSettle();
    expect(find.text('已登录'), findsOneWidget);
    expect(find.textContaining('synthetic-access'), findsNothing);
    expect(find.textContaining('synthetic-refresh'), findsNothing);
    expect(find.text('Pixiv ID synthetic-account'), findsOneWidget);
    expect(store.value, isNotNull);

    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(manager.current, isNotNull);

    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
    await tester.pumpAndSettle();
    expect(find.text('尚未登录'), findsOneWidget);
    expect(manager.current, isNull);
    expect(store.value, isNull);
  });

  testWidgets(
    'the account UI distinguishes each safe timeout stage after authorization',
    (tester) async {
      var stage = TimeoutStage.connect;
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) async => throw AppFailure.timeout(stage),
      );
      final manager = createManager(repository: repository);
      await _mountAccount(tester, manager: manager);
      for (final entry in {
        TimeoutStage.connect: '连接 Pixiv 认证服务超时',
        TimeoutStage.send: '发送认证请求超时',
        TimeoutStage.receive: '等待 Pixiv 认证服务响应超时',
        TimeoutStage.server: 'HTTP 408',
        TimeoutStage.expired: '认证结果已过期',
      }.entries) {
        stage = entry.key;
        final action = find.text(
          stage == TimeoutStage.connect ? '登录 Pixiv' : '重试',
        );
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(manager.state.failure?.timeoutStage, stage);
        expect(find.textContaining(entry.value), findsOneWidget);
        expect(manager.current, isNull);
      }
      expect(repository.authorizationCount, TimeoutStage.values.length);
    },
  );

  testWidgets(
    'debug diagnostics show only the safe failure code once per attempt',
    (tester) async {
      final store = MemorySessionStore();
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) async => throw const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.fields,
          httpStatus: 200,
          endpoint: 'synthetic private detail',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          authSessionManagerOverride,
          authRepositoryProvider.overrideWithValue(repository),
          sessionStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);
      final original = debugPrint;
      final lines = <String?>[];
      debugPrint = (String? message, {int? wrapWidth}) => lines.add(message);
      addTearDown(() => debugPrint = original);
      final manager = container.read(authSessionManagerProvider)!;
      await _mountAccount(tester, manager: manager);
      for (final action in ['登录 Pixiv', '重试']) {
        await tester.ensureVisible(find.text(action));
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        expect(find.textContaining('登录信息不完整或格式异常'), findsOneWidget);
        expect(find.textContaining('AUTH-FIELDS · HTTP 200'), findsOneWidget);
        expect(find.textContaining('synthetic'), findsNothing);
        expect(manager.state.failure?.endpoint, isNull);
      }
      expect(lines, List.filled(2, '[PixivoAuth] AUTH-FIELDS · HTTP 200'));
      expect(store.accountWrites, isEmpty);
      expect(repository.authorizationCount, 2);
    },
  );

  testWidgets('a failed rotation can be retried from the existing account', (
    tester,
  ) async {
    final repository = SyntheticAuthRepository(
      onRefresh: (_, _) async => throw const AppFailure(AppFailureKind.network),
    );
    final manager = createManager(
      store: MemorySessionStore(value: syntheticSessionRecord()),
      repository: repository,
    );
    await _mountAccount(tester, manager: manager);
    final current = manager.current!;
    await expectLater(
      manager.refresh(current, rejectedRevision: current.credentialRevision),
      throwsA(isA<AppFailure>()),
    );
    await tester.pumpAndSettle();
    expect(find.text('网络连接失败，请检查网络后重试。'), findsOneWidget);
    expect(find.text('退出登录'), findsOneWidget);
    repository.onRefresh = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(repository.refreshCount, 2);
    expect(find.text('已登录'), findsOneWidget);
    expect(find.text('重试'), findsNothing);
    expect(manager.current, same(current));
  });

  testWidgets('a failed session save retries persistence without new consent', (
    tester,
  ) async {
    final store = MemorySessionStore(
      onWrite: (_) async => throw StateError('synthetic write failure'),
    );
    final repository = SyntheticAuthRepository();
    final manager = createManager(store: store, repository: repository);
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pumpAndSettle();
    expect(find.text('登录信息保存失败，请重试保存。'), findsOneWidget);
    expect(find.text('登录 Pixiv'), findsNothing);
    store.onWrite = null;
    await tester.tap(find.text('重试保存'));
    await tester.pumpAndSettle();
    expect(find.text('已登录'), findsOneWidget);
    expect(repository.authorizationCount, 1);
  });

  testWidgets('failed local cleanup remains visible until it succeeds', (
    tester,
  ) async {
    final store = MemorySessionStore(
      value: syntheticSessionRecord(),
      onClear: () async => throw StateError('synthetic clear failure'),
    );
    final manager = createManager(store: store);
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
    await tester.pumpAndSettle();
    expect(find.text('本机登录信息清除失败，请重新清除。'), findsOneWidget);
    expect(find.text('登录 Pixiv'), findsNothing);
    store.onClear = null;
    await tester.tap(find.text('重新清除'));
    await tester.pumpAndSettle();
    expect(find.text('尚未登录'), findsOneWidget);
    expect(find.text('登录 Pixiv'), findsOneWidget);
    expect(store.value, isNull);
  });

  testWidgets('a session awaiting persistence can be discarded from the page', (
    tester,
  ) async {
    final store = MemorySessionStore(
      onWrite: (_) async => throw StateError('synthetic write failure'),
    );
    final repository = SyntheticAuthRepository();
    final manager = createManager(store: store, repository: repository);
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pumpAndSettle();
    expect(find.text('重试保存'), findsOneWidget);
    await tester.tap(find.text('清除本机登录信息'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
    await tester.pumpAndSettle();
    expect(manager.current, isNull);
    expect(store.value, isNull);
    expect(manager.state.issue, isNull);
    expect(find.text('重试保存'), findsNothing);
    expect(find.text('登录 Pixiv'), findsOneWidget);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pumpAndSettle();
    expect(repository.authorizationCount, 2);
  });

  testWidgets('revoked login presents a single reauthorization action', (
    tester,
  ) async {
    final manager = createManager(
      store: MemorySessionStore(
        value: syntheticSessionRecord(expiresAt: DateTime.utc(2026, 12, 3)),
      ),
      repository: SyntheticAuthRepository(
        onRefresh: (_, _) async =>
            throw const AppFailure(AppFailureKind.authenticationRequired),
      ),
    );
    await _mountAccount(tester, manager: manager);
    expect(manager.state.phase, AuthPhase.requiresLogin);
    expect(find.text('请重新登录'), findsOneWidget);
    expect(find.text('重新登录'), findsOneWidget);
    expect(find.text('重试'), findsNothing);
    await tester.tap(find.text('重新登录'));
    await tester.pumpAndSettle();
    expect(find.text('已登录'), findsOneWidget);
  });

  testWidgets('an open confirmation cannot sign out a replacement account', (
    tester,
  ) async {
    final repository = SyntheticAuthRepository(
      authorizationResult: syntheticSessionRecord(accountId: 'synthetic-next'),
    );
    final manager = createManager(
      store: MemorySessionStore(value: syntheticSessionRecord()),
      repository: repository,
    );
    await _mountAccount(tester, manager: manager);
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    await manager.signIn();
    await tester.pump();
    final replacement = manager.current;
    await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
    await tester.pumpAndSettle();
    expect(manager.current, same(replacement));
    expect(manager.state.hasSession, isTrue);
  });

  testWidgets('profile and settings provide working account routes', (
    tester,
  ) async {
    final container = ProviderContainer(overrides: [artworkRepositoryOverride]);
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider)..go('/profile');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const PixivoApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('本地预览模式'), findsOneWidget);
    await tester.tap(find.text('登录 Pixiv'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsNothing);
    expect(find.byKey(const PageStorageKey('profile-scroll')), findsOneWidget);
    router.go('/settings');
    await tester.pumpAndSettle();
    await tester.tap(find.text('账号与安全'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsNothing);
    await tester.scrollUntilVisible(find.text('外观与语言'), 200);
    expect(find.text('外观与语言'), findsOneWidget);
  });

  testWidgets('account actions and confirmation support narrow enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final manager = createManager(
      store: MemorySessionStore(value: syntheticSessionRecord()),
    );
    await _mountAccount(tester, manager: manager);
    final signOut = find.byKey(const ValueKey('account-sign-out'));
    await tester.scrollUntilVisible(signOut, 200);
    await tester.pumpAndSettle();
    expect(signOut.hitTestable(), findsOneWidget);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('account-confirm-action')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-confirm-action')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mountAccount(
  WidgetTester tester, {
  AuthSessionManager? manager,
  bool settle = true,
}) async {
  final container = ProviderContainer(
    overrides: [
      if (manager != null)
        authSessionManagerProvider.overrideWithValue(manager),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AccountPage(),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

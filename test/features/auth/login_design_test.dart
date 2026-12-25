import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

import '../../support/auth_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  for (final guest in [true, false]) {
    testWidgets(
      'online startup restores ${guest ? 'guest choice' : 'saved session'} before browsing',
      (tester) async {
        final s = await _mount(
          tester,
          store: MemorySessionStore(
            accounts: guest
                ? SessionCollection(guestSelected: true)
                : SessionCollection.single(syntheticSessionRecord()),
          ),
          route: null,
          initialize: false,
          mode: AppDataMode.online,
        );
        expect(s.route, '/home');
        expect(s.auth.state.isGuest, guest);
        expect(s.auth.state.hasSession, !guest);
        expect(find.byKey(const ValueKey('welcome-sign-in')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'guest keeps a timed-out authorization on the login page until explicit retry',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
      final store = MemorySessionStore(
        accounts: SessionCollection(guestSelected: true),
      );
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) async =>
            throw const AppFailure.timeout(TimeoutStage.connect),
      );
      final session = await _mount(
        tester,
        store: store,
        repository: repository,
        mode: AppDataMode.online,
      );
      final primary = find.byKey(const ValueKey('welcome-sign-in'));
      await tester.tap(primary);
      await settleImageWidgets(tester);
      expect(session.route, '/login');
      expect(session.auth.state.isGuest, isTrue);
      expect(store.writes, isEmpty);
      final message = find.textContaining('连接 Pixiv 认证服务超时');
      expect(message, findsOneWidget);
      expect(find.text('重试'), findsOneWidget);
      expect(
        find.descendant(of: primary, matching: find.text('重试')),
        findsOneWidget,
      );
      expect(
        tester.getRect(message).bottom,
        lessThan(tester.getRect(primary).top),
      );
      expect(tester.getRect(primary).bottom, lessThanOrEqualTo(844 - 34));
      expect(primary.hitTestable(), findsOneWidget);
      expect(repository.authorizationCount, 1);
      repository.onAuthorize = null;
      await tester.tap(primary);
      await settleImageWidgets(tester);
      expect(session.route, '/home');
      expect(session.auth.state.hasSession, isTrue);
      expect(repository.authorizationCount, 2);
    },
  );

  testWidgets(
    'debug failure code stays visible with its retry on a narrow login page',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) async => throw const AppFailure(
          AppFailureKind.invalidData,
          authReason: AuthFailureReason.conflict,
          httpStatus: 200,
        ),
      );
      final session = await _mount(
        tester,
        repository: repository,
        mode: AppDataMode.online,
        size: const Size(320, 568),
        scale: 2,
      );
      final primary = find.byKey(const ValueKey('welcome-sign-in'));
      await tester.ensureVisible(primary);
      await tester.pumpAndSettle();
      await tester.tap(primary);
      await settleImageWidgets(tester);
      final message = find.textContaining('AUTH-CONFLICT · HTTP 200');
      expect(message, findsOneWidget);
      expect(tester.getRect(message).top, greaterThanOrEqualTo(24));
      expect(
        tester.getRect(message).bottom,
        lessThan(tester.getRect(primary).top),
      );
      expect(tester.getRect(primary).bottom, lessThanOrEqualTo(544));
      expect(find.text('重试').hitTestable(), findsOneWidget);
      expect(repository.authorizationCount, 1);
      repository.onAuthorize = null;
      await tester.tap(primary);
      await settleImageWidgets(tester);
      expect(session.auth.state.hasSession, isTrue);
      expect(session.auth.state.authFailureCode, isNull);
      expect(message, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'welcome authorization cancellation stays on login and ignores late success',
    (tester) async {
      final pending = Completer<SessionRecord?>();
      final repository = SyntheticAuthRepository(
        onAuthorize: (_) => pending.future,
      );
      final s = await _mount(tester, repository: repository);
      await tester.tap(find.byKey(const ValueKey('welcome-sign-in')));
      await tester.pump();
      await tester.pump();
      expect(find.text('正在等待授权'), findsOneWidget);
      expect(s.route, '/login');
      await tester.ensureVisible(find.text('取消授权'));
      await tester.tap(find.text('取消授权'));
      await settleImageWidgets(tester);
      expect(s.route, '/login');
      pending.complete(syntheticSessionRecord());
      await settleImageWidgets(tester);
      expect(s.auth.state.hasSession, isFalse);
      expect(s.route, '/login');
    },
  );

  testWidgets('welcome persists guest and enters browsing only after success', (
    tester,
  ) async {
    final store = MemorySessionStore()
      ..onWriteAccounts = (_) async =>
          throw StateError('synthetic write failure');
    final s = await _mount(tester, store: store);
    await tester.tap(find.byKey(const ValueKey('welcome-guest')));
    await settleImageWidgets(tester);
    expect(s.route, '/login');
    expect(s.auth.state.issue, AuthIssue.select);
    store.onWriteAccounts = null;
    await tester.ensureVisible(find.text('重试切换'));
    await tester.tap(find.text('重试切换'));
    await settleImageWidgets(tester);
    expect(s.auth.state.isGuest, isTrue);
    expect(store.accounts.guestSelected, isTrue);
    expect(s.route, '/home');
  });

  testWidgets(
    'welcome sign-in reaches home and preserves agreement return path',
    (tester) async {
      final s = await _mount(tester);
      await tester.ensureVisible(find.text('隐私政策'));
      await tester.tap(find.text('隐私政策'));
      await settleImageWidgets(tester);
      expect(s.route, '/settings/privacy');
      s.container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      expect(s.route, '/login');
      await tester.ensureVisible(find.byKey(const ValueKey('welcome-sign-in')));
      await tester.tap(find.byKey(const ValueKey('welcome-sign-in')));
      await settleImageWidgets(tester);
      expect(s.auth.state.hasSession, isTrue);
      expect(s.route, '/home');
    },
  );

  testWidgets(
    'welcome large text remains scrollable with legal and guest actions',
    (tester) async {
      await _mount(tester, size: const Size(320, 568), scale: 2);
      for (final target in [
        find.byKey(const ValueKey('welcome-guest')),
        find.text('用户协议'),
      ]) {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'clearing all does not request explicit image cleanup by default',
    (tester) async {
      var clears = 0;
      final store = MemorySessionStore(value: syntheticSessionRecord());
      final s = await _mount(
        tester,
        store: store,
        route: '/settings/account',
        clearImages: () async {
          clears++;
        },
      );
      await _openClear(tester);
      expect(
        tester
            .widget<Checkbox>(
              find.byKey(const ValueKey('account-clear-images')),
            )
            .value,
        isFalse,
      );
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await settleImageWidgets(tester);
      expect(store.accounts.accounts, isEmpty);
      expect(s.auth.state.hasSession, isFalse);
      expect(clears, 0);
    },
  );

  testWidgets(
    'cache failure preserves accounts and offers another confirmation',
    (tester) async {
      var fail = true;
      final store = MemorySessionStore(value: syntheticSessionRecord());
      await _mount(
        tester,
        store: store,
        route: '/settings/account',
        clearImages: () async {
          if (fail) throw StateError('synthetic cache failure');
        },
      );
      await _openClear(tester);
      await tester.tap(find.byKey(const ValueKey('account-clear-images')));
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await settleImageWidgets(tester);
      expect(store.accounts.accounts, hasLength(1));
      fail = false;
      await _openClear(tester);
      await tester.tap(find.byKey(const ValueKey('account-clear-images')));
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await settleImageWidgets(tester);
      expect(store.accounts.accounts, isEmpty);
    },
  );

  testWidgets(
    'account change during optional cache cleanup cannot clear new selection',
    (tester) async {
      final pending = Completer<void>();
      final store = MemorySessionStore(
        accounts: SessionCollection(
          accounts: [
            StoredAccount(
              id: 'a',
              session: syntheticSessionRecord(accountId: 'a'),
            ),
            StoredAccount(
              id: 'b',
              session: syntheticSessionRecord(accountId: 'b'),
            ),
          ],
          activeId: 'a',
        ),
      );
      final s = await _mount(
        tester,
        store: store,
        route: '/settings/account',
        clearImages: () => pending.future,
      );
      await _openClear(tester);
      await tester.tap(find.byKey(const ValueKey('account-clear-images')));
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await tester.pumpAndSettle();
      await s.auth.switchAccount('b');
      pending.complete();
      await settleImageWidgets(tester);
      expect(s.auth.state.userId, 'b');
      expect(store.accounts.accounts, hasLength(2));
    },
  );

  testWidgets(
    'switcher shows fetched identities and clears them in guest mode',
    (tester) async {
      final requested = <String>[];
      final store = MemorySessionStore(
        accounts: SessionCollection(
          accounts: [
            StoredAccount(
              id: 'a',
              session: syntheticSessionRecord(accountId: 'a'),
            ),
            StoredAccount(
              id: 'b',
              session: syntheticSessionRecord(accountId: 'b'),
            ),
          ],
          activeId: 'a',
        ),
      );
      final s = await _mount(
        tester,
        store: store,
        route: '/settings/account',
        loadProfile: (id) async {
          requested.add(id);
          return ArtistDetail(
            artist: Artist(id: id, name: '合成名称 $id'),
            accountName: 'synthetic_$id',
          );
        },
      );
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await settleImageWidgets(tester);
      expect(find.text('合成名称 b'), findsOneWidget);
      expect(find.text('@synthetic_b'), findsOneWidget);
      expect(requested, containsAll(['a', 'b']));
      await tester.tap(find.byKey(const ValueKey('account-b')));
      await settleImageWidgets(tester);
      expect(s.auth.state.userId, 'b');
      final count = requested.length;
      await s.auth.useGuest();
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await settleImageWidgets(tester);
      expect(find.text('合成名称 b'), findsNothing);
      expect(find.text('Pixiv ID b'), findsOneWidget);
      expect(requested, hasLength(count));
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _openClear(WidgetTester tester) async {
  final row = find.byKey(const ValueKey('account-clear-all'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  expect(find.text('清除本机登录信息？'), findsOneWidget);
}

Future<_Session> _mount(
  WidgetTester tester, {
  MemorySessionStore? store,
  SyntheticAuthRepository? repository,
  String? route = '/login',
  bool initialize = true,
  AppDataMode mode = AppDataMode.demo,
  Size size = const Size(390, 844),
  double scale = 1,
  Future<void> Function()? clearImages,
  Future<ArtistDetail> Function(String)? loadProfile,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final auth = AuthSessionManager(
    repository: repository ?? SyntheticAuthRepository(),
    store: store ?? MemorySessionStore(),
    now: () => DateTime.utc(2026, 12, 4),
  );
  if (initialize) await auth.initialize();
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryOverride,
      discoveryRepositoryOverride,
      appDataModeProvider.overrideWithValue(mode),
      authSessionManagerProvider.overrideWithValue(auth),
      if (clearImages != null)
        clearImageCacheProvider.overrideWithValue(clearImages),
      if (loadProfile != null)
        artistDetailProvider.overrideWith((ref, id) => loadProfile(id)),
    ],
  );
  addTearDown(() {
    container.dispose();
    auth.dispose();
  });
  if (route != null) container.read(appRouterProvider).go(route);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  return _Session(container, auth);
}

class _Session {
  const _Session(this.container, this.auth);
  final ProviderContainer container;
  final AuthSessionManager auth;
  String get route => container
      .read(appRouterProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;
}

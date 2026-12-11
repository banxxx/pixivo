import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/profile/presentation/profile_page.dart';

import '../../support/auth_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/profile_expiry_fakes.dart';

Finder key(String name) => find.byKey(ValueKey(name));
void main() {
  late ProfileExpiryFixture f;
  Future<void> mount(
    WidgetTester t, {
    bool signedIn = false,
    bool large = false,
    bool dark = false,
    bool settle = true,
  }) async {
    f = ProfileExpiryFixture(signedIn: signedIn);
    await f.mount(t, large: large, dark: dark, settle: settle);
    addTearDown(() => f.dispose(t));
  }

  testWidgets('Z1.5 restored expiry has no profile reads or automatic dialog', (
    t,
  ) async {
    await mount(t);
    expect(f.route, '/profile');
    expect(find.text('登录已过期'), findsOneWidget);
    expect(find.text('重新登录后查看收藏与关注'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(f.router.canPop(), isFalse);
    expect(key('profile-bookmarks'), findsNothing);
    expect(f.artists.calls, isEmpty);
    expect(f.repository.authorizationCount, 0);
    await t.drag(find.byType(CustomScrollView), const Offset(0, 240));
    await settleImageWidgets(t);
    expect(f.artists.calls, isEmpty);
  });

  testWidgets(
    'Z1.5 confirmed expiry stays at profile and cancels late identity',
    (t) async {
      await mount(t, signedIn: true);
      expect(find.text('合成个人资料'), findsOneWidget);
      final pending = Completer<ArtistDetail>();
      f.artists.pending = pending;
      f.container.invalidate(artistDetailProvider(profileExpiryIdentity));
      await t.pump();
      await f.expire(t);
      expect(f.route, '/profile');
      expect(find.text('合成个人资料'), findsNothing);
      expect(key('profile-identity-panel'), findsNothing);
      expect(key('profile-private-bookmarks'), findsNothing);
      expect(f.artists.cancellations.every((c) => c!.isCancelled), isTrue);
      pending.complete(f.artists.detail(profileExpiryIdentity));
      await settleImageWidgets(t);
      expect(find.text('合成个人资料'), findsNothing);
      expect(find.text('登录已过期'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Z1.5 network profile failure does not impersonate expiry', (
    t,
  ) async {
    f = ProfileExpiryFixture(signedIn: true);
    f.artists.failure = const AppFailure(AppFailureKind.network);
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    expect(find.text('资料加载失败，重试'), findsOneWidget);
    expect(find.text('登录已过期'), findsNothing);
    expect(key('profile-bookmarks'), findsOneWidget);
    expect(f.manager.state.hasSession, isTrue);
  });

  testWidgets(
    'Z1.5 successful reauthorization returns to profile and reads fresh identity',
    (t) async {
      await mount(t);
      await profileTap(t, 'profile-sign-in');
      expect(f.router.state.uri.queryParameters['next'], '/profile');
      await profileTap(t, 'welcome-sign-in');
      expect(f.route, '/profile');
      expect(find.text('合成个人资料'), findsOneWidget);
      expect(find.text('登录已过期'), findsNothing);
      expect(f.artists.calls, [profileExpiryIdentity]);
      expect(f.repository.authorizationCount, 1);
      expect(f.router.canPop(), isFalse);
    },
  );

  testWidgets(
    'Z1.5 reauthorization mismatch remains on source login and can retry',
    (t) async {
      await mount(t);
      f.repository.authorizationResult = syntheticSessionRecord(
        accountId: 'synthetic-other',
      );
      await profileTap(t, 'profile-sign-in');
      await profileTap(t, 'welcome-sign-in');
      expect(f.manager.state.issue, AuthIssue.identity);
      expect(f.route, '/login');
      expect(f.router.state.uri.queryParameters['next'], '/profile');
      expect(f.store.writes, isEmpty);
      f.repository.authorizationResult = syntheticSessionRecord();
      await t.tap(find.text('重新授权'));
      await settleImageWidgets(t);
      expect(f.route, '/profile');
      expect(f.repository.authorizationCount, 2);
    },
  );

  testWidgets(
    'Z1.5 duplicate authorization and system back discard late success',
    (t) async {
      await mount(t);
      final pending = Completer<SessionRecord?>();
      f.repository.onAuthorize = (_) => pending.future;
      await profileTap(t, 'profile-sign-in');
      await profileTap(t, 'welcome-sign-in', settle: false);
      await t.tap(key('welcome-sign-in'));
      await t.pump();
      expect(f.repository.authorizationCount, 1);
      expect(f.router.canPop(), isTrue);
      await t.binding.handlePopRoute();
      await settleImageWidgets(t);
      expect(f.route, '/profile');
      expect(f.repository.authorizations.single.isCancelled, isTrue);
      pending.complete(syntheticSessionRecord());
      await settleImageWidgets(t);
      expect(f.store.writes, isEmpty);
      expect(find.text('登录已过期'), findsOneWidget);
      expect(f.artists.calls, isEmpty);
    },
  );

  testWidgets('Z1.5 leaving authorization source invalidates pending result', (
    t,
  ) async {
    await mount(t);
    final pending = Completer<SessionRecord?>();
    f.repository.onAuthorize = (_) => pending.future;
    await profileTap(t, 'profile-sign-in');
    await profileTap(t, 'welcome-sign-in', settle: false);
    f.router.go('/settings');
    await settleImageWidgets(t);
    pending.complete(syntheticSessionRecord());
    await settleImageWidgets(t);
    expect(f.store.writes, isEmpty);
    expect(f.manager.state.hasSession, isFalse);
    expect(f.route, '/settings');
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Z1.5 persistence submission blocks back and finishes at profile',
    (t) async {
      await mount(t);
      final pending = Completer<void>();
      f.store.onWriteAccounts = (_) => pending.future;
      await profileTap(t, 'profile-sign-in');
      await profileTap(t, 'welcome-sign-in', settle: false);
      expect(f.manager.state.canCancelAuthorization, isFalse);
      expect(t.widget<TextButton>(key('welcome-terms')).onPressed, isNull);
      expect(t.widget<TextButton>(key('welcome-privacy')).onPressed, isNull);
      await t.binding.handlePopRoute();
      await t.pump();
      expect(f.route, '/login');
      pending.complete();
      await settleImageWidgets(t);
      expect(f.route, '/profile');
      expect(f.manager.state.hasSession, isTrue);
    },
  );

  testWidgets(
    'Z1.5 persistence failure retries only saving and retains continuation',
    (t) async {
      await mount(t);
      f.store.onWriteAccounts = (_) async =>
          throw StateError('synthetic save failure');
      await profileTap(t, 'profile-sign-in');
      await profileTap(t, 'welcome-sign-in');
      expect(f.manager.state.issue, AuthIssue.persist);
      expect(f.route, '/login');
      f.store.onWriteAccounts = null;
      await t.tap(find.text('重试保存'));
      await settleImageWidgets(t);
      expect(f.repository.authorizationCount, 1);
      expect(f.route, '/profile');
      expect(f.store.accountWrites.length, 2);
    },
  );

  testWidgets(
    'Z1.5 guest save waits then stays on profile without account data',
    (t) async {
      await mount(t);
      final pending = Completer<void>();
      f.store.onWriteAccounts = (_) => pending.future;
      await profileTap(t, 'profile-enter-guest', settle: false);
      expect(find.text('登录已过期'), findsOneWidget);
      expect(f.manager.state.isGuest, isFalse);
      await t.tap(key('profile-enter-guest'));
      expect(f.store.accountWrites.length, 1);
      pending.complete();
      await settleImageWidgets(t);
      expect(f.route, '/profile');
      expect(find.text('游客模式'), findsOneWidget);
      expect(f.store.accounts.guestSelected, isTrue);
      expect(f.artists.calls, isEmpty);
      expect(key('action-feedback-text'), findsNothing);
    },
  );

  testWidgets('Z1.5 failed guest save remains expired and retry commits once', (
    t,
  ) async {
    await mount(t);
    f.store.onWriteAccounts = (_) async =>
        throw StateError('synthetic guest failure');
    await profileTap(t, 'profile-enter-guest');
    expect(find.text('登录已过期'), findsOneWidget);
    expect(find.text('暂时无法进入游客模式，请重试'), findsOneWidget);
    expect(f.manager.state.isGuest, isFalse);
    f.store.onWriteAccounts = null;
    await profileTap(t, 'profile-auth-retry');
    expect(f.route, '/profile');
    expect(find.text('游客模式'), findsOneWidget);
    expect(f.store.accountWrites.length, 2);
  });

  testWidgets(
    'Z1.5 local history and downloads use signed out scope and return',
    (t) async {
      await mount(t, signedIn: true);
      await f.expire(t);
      await profileTap(t, 'profile-history');
      expect(f.route, '/history');
      expect(find.text('合成作品 0'), findsWidgets);
      expect(find.text('合成作品 91'), findsNothing);
      f.router.pop();
      await settleImageWidgets(t);
      await profileTap(t, 'profile-downloads');
      expect(f.route, '/downloads');
      expect(find.text('合成本机文件'), findsOneWidget);
      expect(find.text('合成账号文件'), findsNothing);
      f.router.pop();
      await settleImageWidgets(t);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('登录已过期'), findsOneWidget);
      expect(f.privateHistory.browsing, hasLength(1));
      expect(f.privateDownloads.store.jobs, hasLength(1));
      expect(f.localDownloads.transport.started, isEmpty);
    },
  );

  testWidgets('Z1.5 settings returns to expired root with no back arrow', (
    t,
  ) async {
    await mount(t);
    await t.tap(find.byTooltip('设置'));
    await settleImageWidgets(t);
    expect(f.route, '/settings');
    f.router.pop();
    await settleImageWidgets(t);
    expect(f.route, '/profile');
    expect(find.byType(BackButton), findsNothing);
    expect(f.router.canPop(), isFalse);
  });

  testWidgets(
    'Z1.5 cleanup failure blocks new selection and offers correct repair',
    (t) async {
      await mount(t, signedIn: true);
      f.store.onWriteAccounts = (_) async =>
          throw StateError('synthetic cleanup failure');
      await f.expire(t);
      expect(f.manager.state.issue, AuthIssue.clear);
      expect(key('profile-auth-failure'), findsOneWidget);
      expect(find.text('暂时无法进入游客模式，请重试'), findsNothing);
      expect(
        t.widget<TextButton>(key('profile-enter-guest')).onPressed,
        isNull,
      );
      expect(
        t
            .widget<FilledButton>(
              find.descendant(
                of: key('profile-sign-in'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      f.store.onWriteAccounts = null;
      await profileTap(t, 'profile-auth-retry');
      expect(f.manager.state.issue, isNull);
      expect(f.route, '/profile');
      expect(find.text('登录已过期'), findsOneWidget);
    },
  );

  testWidgets(
    'Z1.5 authorization failure returned to root retries inside login page',
    (t) async {
      await mount(t);
      f.repository.onAuthorize = (_) async =>
          throw const AppFailure(AppFailureKind.network);
      await profileTap(t, 'profile-sign-in');
      await profileTap(t, 'welcome-sign-in');
      expect(f.manager.state.issue, AuthIssue.authorize);
      f.router.pop();
      await settleImageWidgets(t);
      expect(key('profile-auth-retry'), findsOneWidget);
      await profileTap(t, 'profile-auth-retry');
      expect(f.route, '/login');
      expect(f.repository.authorizationCount, 1);
    },
  );

  testWidgets('Z1.5 explicit sign out keeps prior default home reset', (
    t,
  ) async {
    await mount(t, signedIn: true);
    await f.manager.signOut();
    await settleImageWidgets(t);
    expect(f.route, '/home');
    expect(f.manager.state.phase, AuthPhase.signedOut);
    expect(find.text('登录已过期'), findsNothing);
  });

  testWidgets(
    'Z1.5 large dark layout keeps guest and local actions reachable',
    (t) async {
      await mount(t, large: true, dark: true);
      expect(find.text('登录已过期'), findsOneWidget);
      await t.ensureVisible(key('profile-enter-guest'));
      await t.pumpAndSettle();
      expect(key('profile-enter-guest').hitTestable(), findsOneWidget);
      await t.ensureVisible(key('profile-downloads'));
      await t.pumpAndSettle();
      expect(key('profile-downloads').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}

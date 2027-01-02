import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artists/presentation/artist_list_page.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/bookmarks_page.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/presentation/login_page.dart';
import 'package:pixivo/features/history/presentation/history_page.dart';
import 'package:pixivo/features/artists/presentation/artist_page.dart';
import 'package:pixivo/features/settings/presentation/settings_page.dart';

const _userId = 'synthetic-profile-viewer';
const _signedIn = AuthState(
  phase: AuthPhase.signedIn,
  userId: _userId,
  accountScope: 'synthetic-profile-scope',
  accountEpoch: 1,
  authorizationAvailable: true,
);
const _artist = Artist(id: _userId, name: '合成个人资料', isFollowed: false);

void main() {
  testWidgets('profile editor matches Q4 panels and official action styling', (
    tester,
  ) async {
    final container = await _mount(
      tester,
      artists: _Artists(
        detail: const ArtistDetail(
          artist: _artist,
          accountName: 'synthetic_profile',
          description: '仅用于布局核对。',
        ),
      ),
    );
    container.read(appRouterProvider).push('/profile/edit');
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const ValueKey('profile-edit-preview'))),
      const Rect.fromLTWH(20, 117, 350, 167),
    );
    final official = tester.getRect(
      find.byKey(const ValueKey('profile-edit-official-panel')),
    );
    expect(official.topLeft, const Offset(20, 308));
    expect(official.width, 350);
    expect(
      tester.getSize(find.byKey(const ValueKey('profile-edit-open-official'))),
      const Size(310, 48),
    );
    expect(
      tester.widget<Text>(find.text('编辑资料')).style!.fontWeight,
      FontWeight.w600,
    );
    expect(
      tester.widget<Text>(find.text('在 Pixiv 修改资料')).style!.fontWeight,
      FontWeight.w600,
    );
    expect(
      tester.widget<Text>(find.text('前往 Pixiv 编辑')).style!.fontWeight,
      FontWeight.w500,
    );
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile editor expands for long data and double text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = await _mount(
      tester,
      size: const Size(320, 640),
      artists: _Artists(
        detail: ArtistDetail(
          artist: _artist,
          accountName: 'synthetic_profile',
          description: List.filled(8, '合成简介只用于检查换行。').join(),
        ),
      ),
    );
    container.read(appRouterProvider).push('/profile/edit');
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const ValueKey('profile-edit-preview'))).height,
      greaterThan(167),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('profile-edit-open-official')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('前往 Pixiv 编辑').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'signed out profile keeps account data absent and links to login',
    (tester) async {
      final artists = _Artists();
      await _mount(
        tester,
        artists: artists,
        auth: const AuthState(
          phase: AuthPhase.signedOut,
          authorizationAvailable: true,
        ),
      );
      expect(find.text('尚未登录'), findsOneWidget);
      expect(find.text('登录 Pixiv'), findsOneWidget);
      expect(find.text('合成个人资料'), findsNothing);
      expect(find.text('关注画师'), findsNothing);
      expect(artists.detailCalls, isEmpty);
      expect(
        find.byKey(const ValueKey('profile-downloads')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('profile-history')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('登录 Pixiv'));
      await tester.pumpAndSettle();
      final page = find.byType(LoginPage);
      expect(page, findsOneWidget);
      expect(GoRouterState.of(tester.element(page)).uri.path, '/login');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('profile shows known totals including a valid public zero', (
    tester,
  ) async {
    final artists = _Artists(
      detail: const ArtistDetail(
        artist: _artist,
        illustrationCount: 3,
        mangaCount: 2,
        publicBookmarkCount: 0,
        followingCount: 4,
      ),
    );
    await _mount(tester, artists: artists);
    expect(find.text('合成个人资料'), findsOneWidget);
    expect(_stat('works', '5'), findsOneWidget);
    expect(_stat('bookmarks', '0'), findsOneWidget);
    expect(_stat('following', '4'), findsOneWidget);
    expect(_stat('followers', '—'), findsOneWidget);
    expect(find.byTooltip('设置'), findsOneWidget);
    expect(artists.detailCalls, [_userId]);
  });

  testWidgets('missing counts do not become zero or a partial work total', (
    tester,
  ) async {
    await _mount(
      tester,
      artists: _Artists(
        detail: const ArtistDetail(artist: _artist, illustrationCount: 7),
      ),
    );
    expect(find.text('合成个人资料'), findsOneWidget);
    expect(_stat('bookmarks', '—'), findsOneWidget);
    expect(_stat('works', '—'), findsOneWidget);
    expect(_stat('following', '—'), findsOneWidget);
    expect(find.text('我的收藏'), findsOneWidget);
    expect(find.text('私密收藏'), findsOneWidget);
  });

  testWidgets(
    'profile detail failure stays quiet without losing content links',
    (tester) async {
      final artists = _Artists()
        ..failure = const AppFailure(AppFailureKind.network);
      await _mount(tester, artists: artists);
      expect(find.text('资料加载失败，重试'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('我的收藏'), findsOneWidget);
      expect(find.text('私密收藏'), findsOneWidget);
      expect(artists.detailCalls, [_userId]);
      artists.failure = null;
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('合成个人资料'), findsOneWidget);
      expect(artists.detailCalls, [_userId, _userId]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an expired session removes previous profile and relationships', (
    tester,
  ) async {
    final artists = _Artists(
      detail: const ArtistDetail(artist: _artist, publicBookmarkCount: 18),
    );
    final container = await _mount(tester, artists: artists);
    expect(_stat('bookmarks', '18'), findsOneWidget);
    expect(artists.detailCalls, [_userId]);
    final lateDetail = Completer<ArtistDetail>();
    artists.pendingDetail = lateDetail;
    (container.read(authStateProvider.notifier) as _SyntheticAuth).replace(
      const AuthState(
        phase: AuthPhase.requiresLogin,
        userId: _userId,
        accountEpoch: 2,
        authorizationAvailable: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(currentUserIdProvider), isNull);
    expect(find.text('合成个人资料'), findsNothing);
    expect(_stat('bookmarks', '18'), findsNothing);
    expect(find.text('关注画师'), findsNothing);
    expect(
      container.read(appRouterProvider).routeInformationProvider.value.uri.path,
      '/profile',
    );
    expect(container.read(appRouterProvider).canPop(), isFalse);
    expect(find.text('登录已过期'), findsOneWidget);
    expect(find.text('重新登录'), findsOneWidget);
    for (final cancellation in artists.detailCancellations) {
      expect(cancellation?.isCancelled, isTrue);
    }
    lateDetail.complete(artists.detail);
    await tester.pumpAndSettle();
    expect(find.text('合成个人资料'), findsNothing);
    expect(_stat('bookmarks', '18'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile entries keep visibility and relationship routes', (
    tester,
  ) async {
    final container = await _mount(tester);
    final router = container.read(appRouterProvider);
    final destinations = <String, String>{
      '我的收藏': '/bookmarks',
      '私密收藏': '/bookmarks?visibility=private',
      '关注画师': '/artists/$_userId/following',
      '悄悄关注': '/artists/$_userId/following?visibility=private',
      '粉丝': '/artists/$_userId/followers',
      '浏览历史': '/history',
    };
    for (final entry in destinations.entries) {
      router.go('/profile');
      await tester.pumpAndSettle();
      final title = find.text(entry.key);
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      final page = entry.value.startsWith('/bookmarks')
          ? find.byType(BookmarksPage)
          : entry.value == '/history'
          ? find.byType(HistoryPage)
          : find.byType(ArtistListPage);
      expect(page, findsOneWidget);
      expect(
        GoRouterState.of(tester.element(page)).uri.toString(),
        entry.value,
      );
      if (entry.value.startsWith('/bookmarks')) {
        final expectedVisibility = entry.value.contains('visibility=private')
            ? BookmarkVisibility.private
            : BookmarkVisibility.public;
        expect(
          tester.widget<BookmarksPage>(page).initialVisibility,
          expectedVisibility,
        );
      }
      expect(tester.takeException(), isNull);
    }
    router.go('/profile');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('设置'),
      -300,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('profile-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('设置').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    final settings = find.byType(SettingsPage);
    expect(settings, findsOneWidget);
    expect(GoRouterState.of(tester.element(settings)).uri.path, '/settings');
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile remains usable at narrow width and large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(
      tester,
      size: const Size(320, 640),
      artists: _Artists(
        detail: const ArtistDetail(
          artist: Artist(id: _userId, name: '用于窄屏测试的较长合成用户昵称'),
          illustrationCount: 120,
          mangaCount: 9,
          publicBookmarkCount: 12345,
          followingCount: 456,
        ),
      ),
    );
    expect(_stat('works', '129'), findsOneWidget);
    expect(_stat('bookmarks', '12.3k'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('下载管理'));
    await tester.pumpAndSettle();
    expect(find.text('下载管理').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'guest selection replaces account features with the Q3 local view',
    (tester) async {
      final artists = _Artists();
      await _mount(
        tester,
        artists: artists,
        auth: const AuthState(
          phase: AuthPhase.signedOut,
          authorizationAvailable: true,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('profile-enter-guest')));
      await tester.pumpAndSettle();
      expect(find.text('游客模式'), findsOneWidget);
      expect(find.text('正在使用本机体验'), findsOneWidget);
      expect(find.text('本机内容'), findsOneWidget);
      expect(find.text('账号功能'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-bookmarks')), findsNothing);
      expect(find.byKey(const ValueKey('profile-stat-works')), findsNothing);
      expect(artists.detailCalls, isEmpty);
      await tester.tap(find.text('收藏与关注'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile geometry follows Q1 and keeps profile routes reachable',
    (tester) async {
      final c = await _mount(
        tester,
        artists: _Artists(
          detail: const ArtistDetail(
            artist: _artist,
            illustrationCount: 30,
            mangaCount: 6,
            publicBookmarkCount: 2400,
            followingCount: 128,
            followerCount: 355,
            accountName: 'synthetic_profile',
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('profile-identity-panel'))),
        const Rect.fromLTWH(20, 60, 350, 160),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('profile-bookmarks'))).height,
        52,
      );
      expect(find.text('@synthetic_profile'), findsOneWidget);
      expect(_stat('followers', '355'), findsOneWidget);
      expect(_stat('bookmarks', '2.4k'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-stat-works')));
      await tester.pumpAndSettle();
      expect(find.byType(ArtistPage), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('artist-works-about')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('好 P 友'));
      await tester.tap(find.text('好 P 友'));
      await tester.pumpAndSettle();
      expect(find.byType(ArtistListPage), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(ArtistListPage))).uri.path,
        '/artists/$_userId/mypixiv',
      );
      c.read(appRouterProvider).go('/profile');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile-edit')));
      await tester.pumpAndSettle();
      expect(find.text('在 Pixiv 修改资料'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Finder _stat(String name, String value) => find.descendant(
  of: find.byKey(ValueKey('profile-stat-$name')),
  matching: find.text(value),
);

Future<ProviderContainer> _mount(
  WidgetTester tester, {
  _Artists? artists,
  AuthState auth = _signedIn,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      appDataModeProvider.overrideWithValue(AppDataMode.online),
      authStateProvider.overrideWith(() => _SyntheticAuth(auth)),
      artworkAccountScopeProvider.overrideWith((ref) {
        final state = ref.watch(authStateProvider);
        return ArtworkAccountScope(
          accountScope: state.accountScope,
          accountEpoch: state.accountEpoch,
        );
      }),
      artistRepositoryProvider.overrideWithValue(artists ?? _Artists()),
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(accountScope: _userId, details: const []),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(appRouterProvider).go('/profile');
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

final class _SyntheticAuth extends AuthController {
  _SyntheticAuth(this.initial);

  final AuthState initial;

  @override
  AuthState build() => initial;

  void replace(AuthState value) => state = value;
}

final class _Artists implements ArtistRepository {
  _Artists({this.detail = const ArtistDetail(artist: _artist)});

  final ArtistDetail detail;
  AppFailure? failure;
  Completer<ArtistDetail>? pendingDetail;
  final detailCalls = <String>[];
  final detailCancellations = <CancellationSignal?>[];

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    detailCalls.add(artistId);
    detailCancellations.add(cancellation);
    if (failure case final error?) throw error;
    if (pendingDetail case final pending?) return pending.future;
    return detail;
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return PageResult(items: const []);
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async => throw StateError('This profile scenario does not write follows.');

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) async => throw StateError('This profile scenario does not write follows.');
}

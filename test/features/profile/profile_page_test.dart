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
import 'package:pixivo/features/auth/presentation/account_page.dart';
import 'package:pixivo/features/history/presentation/history_page.dart';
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
      expect(find.text('关注作者'), findsNothing);
      expect(artists.detailCalls, isEmpty);
      final downloads = find.ancestor(
        of: find.text('下载管理'),
        matching: find.byType(ListTile),
      );
      expect(tester.widget<ListTile>(downloads).enabled, isTrue);
      expect(tester.widget<ListTile>(downloads).onTap, isNotNull);
      final history = find.ancestor(
        of: find.text('浏览历史'),
        matching: find.byType(ListTile),
      );
      expect(tester.widget<ListTile>(history).enabled, isTrue);
      expect(tester.widget<ListTile>(history).onTap, isNotNull);
      await tester.tap(find.text('登录 Pixiv'));
      await tester.pumpAndSettle();
      final page = find.byType(AccountPage);
      expect(page, findsOneWidget);
      expect(
        GoRouterState.of(tester.element(page)).uri.path,
        '/settings/account',
      );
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
    expect(find.text('作品 5'), findsOneWidget);
    expect(find.text('公开收藏 0'), findsOneWidget);
    expect(find.text('关注 4'), findsOneWidget);
    expect(find.text('粉丝 0'), findsNothing);
    expect(find.text('账号与安全'), findsOneWidget);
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
    expect(find.textContaining('公开收藏 '), findsNothing);
    expect(find.textContaining('作品 '), findsNothing);
    expect(find.textContaining('关注 '), findsNothing);
    expect(find.text('我的收藏'), findsOneWidget);
    expect(find.text('私密收藏'), findsOneWidget);
  });

  testWidgets('profile detail failure can retry without losing content links', (
    tester,
  ) async {
    final artists = _Artists()
      ..failure = const AppFailure(AppFailureKind.network);
    await _mount(tester, artists: artists);
    expect(find.text('资料加载失败，重试'), findsOneWidget);
    expect(find.text('我的收藏'), findsOneWidget);
    expect(find.text('私密收藏'), findsOneWidget);
    artists.failure = null;
    await tester.tap(find.text('资料加载失败，重试'));
    await tester.pumpAndSettle();
    expect(find.text('合成个人资料'), findsOneWidget);
    expect(find.text('资料加载失败，重试'), findsNothing);
    expect(artists.detailCalls, [_userId, _userId]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an expired session removes previous profile and relationships', (
    tester,
  ) async {
    final artists = _Artists(
      detail: const ArtistDetail(artist: _artist, publicBookmarkCount: 18),
    );
    final container = await _mount(tester, artists: artists);
    expect(find.text('公开收藏 18'), findsOneWidget);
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
    expect(find.text('公开收藏 18'), findsNothing);
    expect(find.text('关注作者'), findsNothing);
    expect(
      container.read(appRouterProvider).routeInformationProvider.value.uri.path,
      '/home',
    );
    expect(container.read(appRouterProvider).canPop(), isFalse);
    container.read(appRouterProvider).go('/profile');
    await tester.pumpAndSettle();
    expect(find.text('登录已失效'), findsOneWidget);
    expect(find.text('重新登录'), findsOneWidget);
    for (final cancellation in artists.detailCancellations) {
      expect(cancellation?.isCancelled, isTrue);
    }
    lateDetail.complete(artists.detail);
    await tester.pumpAndSettle();
    expect(find.text('合成个人资料'), findsNothing);
    expect(find.text('公开收藏 18'), findsNothing);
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
      '关注作者': '/artists/$_userId/following',
      '私密关注': '/artists/$_userId/following?visibility=private',
      '粉丝': '/artists/$_userId/followers',
      '好 P 友': '/artists/$_userId/mypixiv',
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
    expect(find.text('作品 129'), findsOneWidget);
    expect(find.text('公开收藏 12345'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('下载管理'));
    await tester.pumpAndSettle();
    expect(find.text('下载管理').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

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

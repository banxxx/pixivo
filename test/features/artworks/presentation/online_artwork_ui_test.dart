import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_feed_view.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_grid.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/presentation/account_page.dart';
import 'package:pixivo/features/profile/presentation/profile_page.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

void main() {
  ProviderContainer createContainer({
    _SyntheticRepository? repository,
    AuthPhase phase = AuthPhase.signedOut,
  }) {
    final container = ProviderContainer(
      overrides: [
        appDataModeProvider.overrideWithValue(AppDataMode.online),
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artworkRepositoryProvider.overrideWithValue(
          repository ?? _SyntheticRepository(),
        ),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(
            accountScope: 'synthetic',
            artworks: [_artwork()],
          ),
        ),
        authStateProvider.overrideWith(() => _AccountState(phase)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  for (final route in [
    '/home',
    '/artworks/synthetic',
    '/artworks/synthetic/view',
  ]) {
    testWidgets(
      '$route presents a working login action for authentication failure',
      (tester) async {
        final repository = _SyntheticRepository(
          failure: AppFailureKind.authenticationRequired,
        );
        final container = createContainer(repository: repository);
        final router = container.read(appRouterProvider)..go(route);
        await _mount(tester, container, const PixivoApp());
        expect(find.text('登录后查看作品'), findsOneWidget);
        expect(find.text('重试'), findsNothing);
        expect(find.text('在线合成作品'), findsNothing);
        await tester.tap(find.text('登录 Pixiv'));
        await tester.pumpAndSettle();
        expect(find.byType(AccountPage), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text('登录后查看作品'), findsOneWidget);
      },
    );
  }

  testWidgets('expired account state presents reauthorization on the feed', (
    tester,
  ) async {
    final container = createContainer(
      repository: _SyntheticRepository(
        failure: AppFailureKind.authenticationRequired,
      ),
      phase: AuthPhase.requiresLogin,
    );
    container.read(appRouterProvider).go('/home');
    await _mount(tester, container, const PixivoApp());
    expect(find.text('登录已失效'), findsOneWidget);
    await tester.tap(find.text('重新登录'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.text('请重新登录'), findsOneWidget);
  });

  testWidgets('ordinary connection failure retains the request retry', (
    tester,
  ) async {
    final repository = _SyntheticRepository(failure: AppFailureKind.network);
    final container = createContainer(repository: repository);
    container.read(appRouterProvider).go('/home');
    await _mount(tester, container, const PixivoApp());
    expect(find.text('作品加载失败'), findsOneWidget);
    expect(find.text('登录后查看作品'), findsNothing);
    repository.failure = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('在线合成作品'), findsOneWidget);
    expect(repository.feedCalls, 2);
  });

  for (final refresh in [true, false]) {
    testWidgets(
      'authentication failure during ${refresh ? 'refresh' : 'append'} retains works and offers login',
      (tester) async {
        var retryCount = 0;
        final container = createContainer();
        const failure = AppFailure(AppFailureKind.authenticationRequired);
        await _mount(
          tester,
          container,
          _testApp(
            CustomScrollView(
              slivers: [
                ArtworkFeedSliver(
                  state: ArtworkFeedState(
                    items: [_artwork()],
                    hasLoaded: true,
                    refreshError: refresh ? failure : null,
                    loadMoreError: refresh ? null : failure,
                  ),
                  onRefresh: () async => retryCount++,
                  onLoadMore: ({bool automatic = false}) async => retryCount++,
                ),
              ],
            ),
          ),
        );
        expect(find.text('在线合成作品'), findsOneWidget);
        await tester.ensureVisible(find.text('登录 Pixiv'));
        expect(find.text('重试刷新'), findsNothing);
        expect(find.text('重试加载更多'), findsNothing);
        expect(retryCount, 0);
      },
    );
  }

  for (final saved in [true, false, null]) {
    testWidgets(
      'online card displays bookmark value $saved and provides its action',
      (tester) async {
        final container = createContainer(phase: AuthPhase.signedIn);
        await _mount(
          tester,
          container,
          _testApp(
            SizedBox(width: 180, child: ArtworkCard(artwork: _artwork(saved))),
          ),
        );
        final bookmark = find.byKey(const ValueKey('bookmark-synthetic'));
        expect(bookmark, findsOneWidget);
        final button = tester.widget<IconButton>(bookmark);
        expect(button.onPressed, isNotNull);
        expect(button.isSelected, saved);
        if (saved == null) {
          expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
        }
      },
    );
  }

  testWidgets(
    'online detail can cancel its known bookmark through the repository',
    (tester) async {
      final container = createContainer(
        repository: _SyntheticRepository(saved: true),
        phase: AuthPhase.signedIn,
      );
      container.read(appRouterProvider).go('/artworks/synthetic');
      await _mount(tester, container, const PixivoApp());
      await tester.ensureVisible(find.text('已收藏'));
      final button = tester.widget<TextButton>(
        find.ancestor(of: find.text('已收藏'), matching: find.byType(TextButton)),
      );
      expect(button.onPressed, isNotNull);
      await tester.tap(find.text('已收藏'));
      await tester.pumpAndSettle();
      expect(
        container.read(bookmarkProvider('synthetic')).isBookmarked,
        isFalse,
      );
    },
  );

  testWidgets(
    'online profile shows account collection entries without inventing a total',
    (tester) async {
      final repository = _SyntheticRepository();
      final container = createContainer(
        repository: repository,
        phase: AuthPhase.signedIn,
      );
      await _mount(tester, container, _testApp(const ProfilePage()));
      expect(find.text('演示用户'), findsOneWidget);
      expect(find.text('本地预览模式\n收藏仅保留在本次会话'), findsNothing);
      expect(find.textContaining('件作品'), findsNothing);
      expect(find.text('把喜欢的画留在这里'), findsNothing);
      expect(find.text('我的收藏'), findsOneWidget);
      expect(find.text('私密收藏'), findsOneWidget);
      expect(repository.detailCalls, 0);
    },
  );

  testWidgets('online home provides its collection entry', (tester) async {
    final container = createContainer(phase: AuthPhase.signedIn);
    await _mount(tester, container, const PixivoApp());
    expect(find.byTooltip('只看收藏'), findsNothing);
    expect(find.byTooltip('我的收藏'), findsOneWidget);
    expect(find.text('在线合成作品'), findsOneWidget);
  });

  testWidgets(
    'unconfigured online login describes the configuration requirement',
    (tester) async {
      final container = ProviderContainer(
        overrides: [appDataModeProvider.overrideWithValue(AppDataMode.online)],
      );
      addTearDown(container.dispose);
      await _mount(
        tester,
        container,
        MaterialApp(theme: AppTheme.light, home: const AccountPage()),
      );
      expect(find.text('登录暂时不可用，请检查应用配置。'), findsOneWidget);
      expect(find.textContaining('本地示例'), findsNothing);
      expect(find.text('登录 Pixiv'), findsNothing);
    },
  );
}

Future<void> _mount(
  WidgetTester tester,
  ProviderContainer container,
  Widget child,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: child),
  );
  await tester.pumpAndSettle();
}

Widget _testApp(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

Artwork _artwork([bool? saved]) => Artwork(
  id: 'synthetic',
  title: '在线合成作品',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
  isBookmarked: saved,
);

class _AccountState extends AuthController {
  _AccountState(this.phase);
  final AuthPhase phase;

  @override
  AuthState build() => AuthState(
    phase: phase,
    userId: phase == AuthPhase.signedIn ? 'synthetic' : null,
    authorizationAvailable: true,
  );
}

class _SyntheticRepository extends DemoArtworkRepository {
  _SyntheticRepository({this.failure, bool? saved})
    : super(
        accountScope: 'synthetic',
        details: [ArtworkDetail(artwork: _artwork(saved))],
      );

  AppFailureKind? failure;
  int feedCalls = 0;
  int detailCalls = 0;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    feedCalls++;
    if (failure != null) return Future.error(AppFailure(failure!));
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailCalls++;
    if (failure != null) return Future.error(AppFailure(failure!));
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

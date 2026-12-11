import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/app/widgets/app_shell.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/rate_limit_clock.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_action_scope.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';
import 'package:pixivo/features/downloads/presentation/download_viewer_page.dart';
import 'package:pixivo/features/home/presentation/home_page.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_browse_page.dart'
    show NovelBrowsePage;
import 'package:pixivo/features/novels/presentation/novel_recommendations_page.dart'
    show NovelRecommendationsPage;
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'download_management_fakes.dart';
import 'image_loading.dart';
import 'main_discovery_fakes.dart';
import 'novel_fakes.dart';
import 'viewer_fakes.dart';

class OfflineArtworks extends DemoArtworkRepository {
  OfflineArtworks({super.pageSize = 3}) : super(details: mainDiscoveryDetails);
  AppFailureKind? failure;
  Completer<PageResult<Artwork>>? gate;
  PageResult<Artwork>? result;
  final requests = <(FeedQuery, PageCursor?, CancellationSignal?)>[];
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    requests.add((query, cursor, cancellation));
    if (gate != null) return gate!.future;
    if (failure != null) return Future.error(AppFailure(failure!));
    if (result != null) return Future.value(result);
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

class OfflineNovels extends FakeNovelRepository {
  AppFailureKind? failure;
  final requests = <NovelQuery>[];

  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    requests.add(query);
    if (failure != null) return Future.error(AppFailure(failure!));
    return super.fetch(query, cursor: cursor, cancellation: cancellation);
  }
}

Finder ofKey(String key) => find.byKey(ValueKey(key));

/// Every request, identity, file lookup and transfer is synthetic. The default
/// viewer route is a text substitute so a fake URI is never read as a file.
class OfflineFixture {
  DateTime now = DateTime.utc(2026, 12, 9);
  OfflineArtworks artworks = OfflineArtworks();
  OfflineNovels novels = OfflineNovels();
  final tags = MainTags();
  final network = StreamController<NetworkAccess>.broadcast();
  final downloads = ManagementFixture();
  final images = ViewerImages();
  final controls = SyntheticContentControls();
  ArtworkAccountScope scope = const ArtworkAccountScope(
    accountScope: 'offline-fixture',
    accountEpoch: 1,
  );
  String? user = 'synthetic-offline-user';
  late DownloadManager manager = downloads.manager;
  late final container = ProviderContainer(
    overrides: [
      rateLimitClockProvider.overrideWithValue(() => now),
      artworkRepositoryProvider.overrideWith((ref) => artworks),
      novelRepositoryProvider.overrideWith((ref) => novels),
      artworkAccountScopeProvider.overrideWith((ref) => scope),
      currentUserIdProvider.overrideWith((ref) => user),
      authSessionManagerProvider.overrideWithValue(null),
      discoveryRepositoryProvider.overrideWithValue(tags),
      networkAccessProvider.overrideWith((ref) => network.stream),
      imageCacheServiceProvider.overrideWithValue(images),
      contentControlsRepositoryProvider.overrideWithValue(controls),
      downloadManagerProvider.overrideWith((ref) => manager),
      downloadDisplayClockProvider.overrideWithValue(() => managementNow),
    ],
  );
  late GoRouter router;
  bool mountedRouter = false;

  Future<void> mount(
    WidgetTester t, {
    String route = '/home',
    bool dark = false,
    bool large = false,
    GlobalKey? captureKey,
    bool pending = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 700) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    await manager.initialize();
    router = GoRouter(
      initialLocation: route,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => AppShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, state) => HomePage(
                    category:
                        StartupDestination.values
                            .where(
                              (v) =>
                                  v.name ==
                                  state.uri.queryParameters['category'],
                            )
                            .firstOrNull ??
                        StartupDestination.recommended,
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/discover',
                  builder: (_, _) =>
                      const Center(child: Text('synthetic discover')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) =>
                      const Center(child: Text('synthetic profile')),
                ),
              ],
            ),
          ],
        ),
        GoRoute(path: '/novels', builder: (_, _) => const NovelBrowsePage()),
        GoRoute(
          path: '/novels/recommended',
          builder: (_, _) => const NovelRecommendationsPage(),
        ),
        GoRoute(
          path: '/downloads',
          builder: (_, state) => DownloadsPage(
            localOnly: state.uri.queryParameters['offline'] == 'true',
          ),
          routes: [
            GoRoute(
              path: ':id/view',
              builder: (_, state) => Scaffold(
                body: Text('synthetic offline ${state.pathParameters['id']}'),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/local-viewer/:id',
          builder: (_, state) => DownloadViewerPage(
            jobId: state.pathParameters['id']!,
            localOnly: true,
          ),
        ),
        GoRoute(
          path: '/search',
          builder: (_, _) => const Scaffold(body: Text('synthetic search')),
        ),
        GoRoute(
          path: '/rankings',
          builder: (_, _) => const Scaffold(body: Text('synthetic rankings')),
        ),
      ],
    );
    mountedRouter = true;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (pending) {
      await t.pump();
      await t.pump();
    } else {
      await settleImageWidgets(t);
    }
  }

  Future<void> connect(WidgetTester t, NetworkAccess access) async {
    network.add(access);
    await t.pump();
    await t.pump();
  }

  void changeScope() {
    scope = ArtworkAccountScope(
      accountScope: 'offline-fixture-replaced',
      accountEpoch: scope.accountEpoch + 1,
    );
    container.invalidate(artworkAccountScopeProvider);
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    if (mountedRouter) router.dispose();
    container.dispose();
    var closed = false;
    final closing = Future.wait([
      network.close(),
      downloads.manager.close(),
      for (final extra in downloads.extraManagers) extra.close(),
    ]).whenComplete(() => closed = true);
    for (var i = 0; i < 40 && !closed; i++) {
      await t.pump(const Duration(milliseconds: 1));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(closed, isTrue);
    await closing;
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    t.view.resetPadding();
    t.view.resetViewPadding();
  }
}

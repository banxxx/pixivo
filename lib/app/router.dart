import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../features/artworks/presentation/artwork_detail_page.dart';
import '../features/novels/presentation/novel_browse_page.dart';
import '../features/novels/presentation/novel_recommendations_page.dart';
import '../features/novels/domain/novel.dart';
import '../features/novels/presentation/novel_ranking_page.dart';
import '../features/novels/presentation/novel_bookmarks_page.dart';
import '../features/novels/presentation/novel_tags_page.dart';
import '../features/novels/presentation/novel_tag_create_page.dart';
import '../features/novels/presentation/novel_tag_progress_page.dart';
import '../features/novels/presentation/novel_detail_page.dart';
import '../features/novels/presentation/novel_reader_page.dart';
import '../features/novels/presentation/novel_series_page.dart';
import '../features/artworks/application/artwork_account_scope.dart';
import '../features/artworks/presentation/artwork_viewer_page.dart';
import '../features/artworks/presentation/bookmarks_page.dart';
import '../features/artworks/presentation/bookmark_tags_page.dart';
import '../features/artworks/presentation/bookmark_tag_detail_page.dart';
import '../features/artworks/presentation/bookmark_tag_create_page.dart';
import '../features/artworks/domain/bookmark_visibility.dart';
import '../features/artists/domain/artist_query.dart';
import '../features/artists/application/artist_browse_state.dart';
import '../features/artists/presentation/artist_page.dart';
import '../features/artists/presentation/artist_list_page.dart';
import '../features/artists/presentation/following_page.dart';
import '../features/content_control/application/blocking_scope.dart';
import '../features/content_control/presentation/blocking_add_page.dart';
import '../features/auth/presentation/account_page.dart';
import '../features/auth/presentation/account_theme.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/application/auth_providers.dart';
import '../features/auth/application/auth_state.dart';
import '../features/auth/application/login_recovery.dart';
import '../features/discover/presentation/discover_page.dart';
import '../features/discover/presentation/trending_tags_page.dart';
import '../features/discover/presentation/latest_page.dart';
import '../features/discover/presentation/ranking_page.dart';
import '../features/artworks/domain/feed_query.dart';
import '../features/home/presentation/home_page.dart';
import '../features/history/presentation/history_page.dart';
import '../features/history/presentation/history_settings_page.dart';
import '../features/downloads/presentation/downloads_page.dart';
import '../features/downloads/presentation/download_settings_page.dart';
import '../features/downloads/presentation/download_viewer_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/profile/presentation/profile_login_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/settings_scaffold.dart';
import '../features/translation/presentation/translation_settings_page.dart';
import '../features/search/presentation/search_page.dart';
import '../features/tags/presentation/tag_detail_page.dart';
import '../shared/widgets/page_header.dart';
import '../features/comments/domain/comment.dart';
import '../features/comments/presentation/comments_page.dart';
import '../features/content_control/presentation/content_preferences_page.dart';
import '../features/content_control/presentation/blocking_management_page.dart';
import '../features/manga/presentation/manga_reader_page.dart';
import '../features/manga/presentation/manga_series_page.dart';
import '../features/manga/presentation/manga_shelf_page.dart';
import '../features/reading_shelf/domain/shelf_entry.dart';
import '../features/ugoira/presentation/ugoira_player_page.dart';
import 'widgets/app_shell.dart';
import 'widgets/startup_page.dart';
import '../features/settings/application/interaction_preferences_provider.dart';
import '../features/settings/domain/interaction_preferences.dart';
import '../features/settings/presentation/interaction_page.dart';
import '../features/settings/presentation/bookmark_behavior_page.dart';
import '../features/settings/presentation/appearance_page.dart';
import '../features/settings/presentation/artwork_display_page.dart';
import '../features/settings/presentation/network_settings_page.dart';
import '../features/settings/presentation/image_source_editor_page.dart';
import '../features/settings/presentation/storage_settings_page.dart';
import '../features/settings/presentation/about_page.dart';
import '../features/settings/presentation/licenses_page.dart';
import '../features/profile/presentation/profile_edit_page.dart';
import '../features/spotlights/presentation/spotlight_page.dart';
import '../features/spotlights/domain/spotlight.dart';

const artworkDetailPath = '/artworks/:id';

final appRouterProvider = Provider<GoRouter>((ref) {
  final navigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/startup',
    routes: [
      GoRoute(
        path: '/startup',
        builder: (context, state) => const StartupPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) {
          final continuation = safeStartupContinuation(
            state.uri.queryParameters['next'],
          );
          return AccountTheme(
            child: continuation == '/profile'
                ? const ProfileLoginPage()
                : LoginPage(continueLocation: continuation),
          );
        },
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => _NovelAccountPage(
          builder: () => const AccountTheme(child: ProfileEditPage()),
        ),
      ),
      GoRoute(
        path: '/spotlights',
        builder: (context, state) => const SpotlightPage(),
      ),
      GoRoute(
        path: '/spotlights/:id',
        builder: (context, state) => _NovelAccountPage(
          builder: () => SpotlightDetailPage(
            id: state.pathParameters['id']!,
            article: state.extra is SpotlightArticle
                ? state.extra as SpotlightArticle
                : null,
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => _NovelAccountPage(
          builder: () => AppShell(navigationShell: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => HomePage(
                  category:
                      StartupDestination.fromRoot(state.uri) ??
                      StartupDestination.recommended,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (context, state) => const DiscoverPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) =>
                    const AccountTheme(child: Material(child: ProfilePage())),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/tags',
        builder: (context, state) => TagDetailPage(
          tag: state.uri.queryParameters['name'] ?? '',
          initialNovels: state.uri.queryParameters['type'] == 'novel',
        ),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => SearchPage(
          initialWord: state.uri.queryParameters['word'] ?? '',
          initialArtists: state.uri.queryParameters['type'] == 'artists',
          initialNovels: state.uri.queryParameters['type'] == 'novel',
          initialTarget:
              SearchTarget.values
                  .where(
                    (target) =>
                        target.name == state.uri.queryParameters['target'],
                  )
                  .firstOrNull ??
              SearchTarget.partialMatchForTags,
        ),
      ),
      GoRoute(
        path: '/rankings',
        builder: (context, state) => const RankingPage(),
      ),
      GoRoute(path: '/latest', builder: (context, state) => const LatestPage()),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryPage(),
      ),
      GoRoute(
        path: '/reading',
        builder: (context, state) => _NovelAccountPage(
          builder: () => MangaShelfPage(
            initialNovels: state.uri.queryParameters['type'] == 'novel',
            initialTab: switch (state.uri.queryParameters['tab']) {
              'manga' => ShelfTab.manga,
              'novels' => ShelfTab.novels,
              _ => ShelfTab.local,
            },
          ),
        ),
      ),
      GoRoute(
        path: '/novels',
        builder: (context, state) =>
            _NovelAccountPage(builder: () => const NovelBrowsePage()),
      ),
      GoRoute(
        path: '/novels/recommended',
        builder: (context, state) =>
            _NovelAccountPage(builder: () => const NovelRecommendationsPage()),
      ),
      GoRoute(
        path: '/novels/rankings',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelRankingPage(
            initialRanking: novelRankingFromRouteValue(
              state.uri.queryParameters['mode'],
            ),
            initialDate: state.uri.queryParameters['date'],
          ),
        ),
      ),
      GoRoute(
        path: '/novels/bookmarks',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelBookmarksPage(
            initialVisibility:
                state.uri.queryParameters['visibility'] == 'private'
                ? BookmarkVisibility.private
                : BookmarkVisibility.public,
            initialTag:
                state.uri.queryParameters['tag']?.trim().isNotEmpty == true
                ? state.uri.queryParameters['tag']!.trim()
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/novels/bookmarks/tags',
        builder: (_, state) => _NovelAccountPage(
          builder: () => NovelTagsPage(
            initialVisibility:
                state.uri.queryParameters['visibility'] == 'private'
                ? BookmarkVisibility.private
                : BookmarkVisibility.public,
          ),
        ),
      ),
      GoRoute(
        path: '/novels/bookmarks/tags/new',
        builder: (_, state) => _NovelAccountPage(
          builder: () => NovelTagCreatePage(
            initialVisibility:
                state.uri.queryParameters['visibility'] == 'private'
                ? BookmarkVisibility.private
                : BookmarkVisibility.public,
          ),
        ),
      ),
      GoRoute(
        path: '/novels/bookmarks/tags/progress',
        builder: (_, _) =>
            _NovelAccountPage(builder: () => const NovelTagProgressPage()),
      ),
      GoRoute(
        path: '/novel-series/:id',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelSeriesPage(id: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/novels/:id/read',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelReaderPage(
            id: state.pathParameters['id']!,
            fromStart: state.uri.queryParameters['start'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/novels/:id/comments',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelCommentsPage(id: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/novels/:id/comments/:commentId/replies',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelCommentsPage(
            id: state.pathParameters['id']!,
            parentId: state.pathParameters['commentId'],
          ),
        ),
      ),
      GoRoute(
        path: '/novels/:id/author',
        builder: (context, state) => _NovelAccountPage(
          builder: () => NovelAuthorNovelsPage(id: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/novels/:id',
        builder: (context, state) =>
            NovelDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/manga/series/:id',
        builder: (context, state) =>
            MangaSeriesPage(seriesId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/artworks/:id/read',
        builder: (context, state) => MangaReaderPage(
          artworkId: state.pathParameters['id']!,
          initialPage: state.uri.queryParameters.containsKey('page')
              ? int.tryParse(state.uri.queryParameters['page']!) ?? -1
              : null,
        ),
      ),
      GoRoute(
        path: '/downloads',
        builder: (context, state) => DownloadsPage(
          localOnly: state.uri.queryParameters['offline'] == 'true',
        ),
        routes: [
          GoRoute(
            path: ':id/view',
            builder: (context, state) => DownloadViewerPage(
              jobId: state.pathParameters['id']!,
              localOnly: state.uri.queryParameters['offline'] == 'true',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/bookmarks',
        builder: (context, state) => BookmarksPage(
          initialVisibility: _visibility(state),
          initialTag: state.uri.queryParameters['tag'],
        ),
        routes: [
          GoRoute(
            path: 'tags',
            builder: (context, state) =>
                BookmarkTagsPage(initialVisibility: _visibility(state)),
            routes: [
              GoRoute(
                path: 'view',
                builder: (context, state) => BookmarkTagDetailPage(
                  tag: state.uri.queryParameters['tag'] ?? '',
                  visibility: _visibility(state),
                ),
              ),
              GoRoute(
                path: 'new',
                builder: (context, state) => BookmarkTagCreatePage(
                  initialVisibility: _visibility(state),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/following',
        builder: (context, state) =>
            FollowingPage(initialVisibility: _visibility(state)),
      ),
      GoRoute(
        path: '/artists/recommended',
        builder: (context, state) => ArtistListPage(
          query: ArtistQuery.recommended(),
          title: context.l10n.recommendedArtists,
        ),
      ),
      GoRoute(
        path: '/trending-tags',
        builder: (context, state) => const TrendingTagsPage(),
      ),
      GoRoute(
        path: '/artists/:id',
        builder: (context, state) => ArtistPage(
          artistId: state.pathParameters['id']!,
          initialSection:
              ArtistSection.values
                  .where((s) => s.name == state.uri.queryParameters['section'])
                  .firstOrNull ??
              ArtistSection.illustration,
        ),
        routes: [
          GoRoute(
            path: 'series',
            builder: (context, state) =>
                ArtistMangaSeriesPage(artistId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'following',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.following(
                userId: state.pathParameters['id']!,
                visibility: _visibility(state),
              ),
              title: _visibility(state) == BookmarkVisibility.private
                  ? context.l10n.privateFollowing
                  : context.l10n.followedArtists,
            ),
          ),
          GoRoute(
            path: 'followers',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.followers(state.pathParameters['id']!),
              title: context.l10n.followers,
            ),
          ),
          GoRoute(
            path: 'mypixiv',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.myPixiv(state.pathParameters['id']!),
              title: context.l10n.friends,
            ),
          ),
        ],
      ),
      GoRoute(
        path: artworkDetailPath,
        builder: (context, state) =>
            ArtworkDetailPage(artworkId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'view',
            builder: (context, state) => ArtworkViewerPage(
              artworkId: state.pathParameters['id']!,
              initialPage: int.tryParse(
                state.uri.queryParameters['page'] ?? '0',
              ),
            ),
          ),
          GoRoute(
            path: 'ugoira',
            builder: (context, state) =>
                UgoiraPlayerPage(artworkId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'comments',
            builder: (context, state) =>
                CommentsPage(query: CommentQuery(state.pathParameters['id']!)),
            routes: [
              GoRoute(
                path: ':commentId/replies',
                builder: (context, state) => CommentsPage(
                  query: CommentQuery(
                    state.pathParameters['id']!,
                    parentId: state.pathParameters['commentId']!,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'translation',
            builder: (context, state) => const TranslationSettingsPage(),
          ),
          GoRoute(
            path: 'appearance',
            builder: (context, state) =>
                const SettingsTheme(child: AppearancePage()),
          ),
          GoRoute(
            path: 'display',
            builder: (context, state) =>
                const SettingsTheme(child: ArtworkDisplayPage()),
          ),
          GoRoute(
            path: 'language',
            builder: (context, state) => const LanguageSettingsPage(),
          ),
          GoRoute(
            path: 'interaction',
            builder: (context, state) =>
                const SettingsTheme(child: InteractionPage()),
          ),
          GoRoute(
            path: 'bookmark-behavior',
            builder: (context, state) => const BookmarkBehaviorPage(),
          ),
          GoRoute(
            path: 'network',
            builder: (context, state) => const NetworkSettingsPage(),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const ImageSourceEditorPage(),
              ),
              GoRoute(
                path: 'edit/:sourceId',
                builder: (context, state) => ImageSourceEditorPage(
                  sourceId: state.pathParameters['sourceId'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'storage',
            builder: (context, state) =>
                const SettingsTheme(child: StorageSettingsPage()),
          ),
          GoRoute(
            path: 'about',
            builder: (context, state) => const AboutPage(),
          ),
          GoRoute(
            path: 'update',
            builder: (context, state) => const UpdatePage(),
          ),
          GoRoute(
            path: 'licenses',
            builder: (context, state) => const LicensesPage(),
          ),
          for (final kind in ['privacy', 'terms', 'feedback'])
            GoRoute(
              path: kind,
              builder: (context, state) => InformationPage(kind: kind),
            ),
          GoRoute(
            path: 'content',
            builder: (context, state) =>
                const SettingsTheme(child: ContentPreferencesPage()),
            routes: [
              GoRoute(
                path: 'hidden',
                builder: (context, state) => BlockingManagementPage(
                  initialSection: _blockingSection(state),
                ),
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) =>
                        BlockingAddPage(section: _blockingSection(state)),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'account',
            builder: (context, state) =>
                const AccountTheme(child: AccountPage()),
          ),
          GoRoute(
            path: 'history',
            builder: (context, state) =>
                const SettingsTheme(child: HistorySettingsPage()),
          ),
          GoRoute(
            path: 'downloads',
            builder: (context, state) => const DownloadSettingsPage(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: PageMessage(
        title: context.l10n.routerTitle,
        action: TextButton(
          onPressed: () => context.go('/home'),
          child: Text(context.l10n.routerChild),
        ),
      ),
    ),
  );
  var resetScheduled = false;
  void rememberRoot() {
    final location = router.routerDelegate.currentConfiguration.uri.toString();
    if (StartupDestination.fromRoot(Uri.parse(location)) == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted) ref.read(lastHomeProvider.notifier).remember(location);
    });
  }

  router.routerDelegate.addListener(rememberRoot);
  ref.onDispose(() => router.routerDelegate.removeListener(rememberRoot));
  ref.listen(
    authStateProvider.select(
      (state) => (state.accountScope, state.accountEpoch, state.phase),
    ),
    (previous, next) {
      if (previous == null ||
          (previous.$1 == next.$1 && previous.$2 == next.$2) ||
          previous.$3 == AuthPhase.initializing ||
          (previous.$2 == 0 && next.$2 == 0)) {
        return;
      }
      if (resetScheduled) return;
      final currentUri = router.state.uri;
      final currentPath = currentUri.path;
      // Cancelling an unauthenticated authorization restores its prior state.
      // Keep the location the user chose; another root reset could race a pop
      // or a route replacement. There is no authenticated content to retain.
      if (previous.$1 == 'signed-out' &&
          next.$1 == 'signed-out' &&
          previous.$3 == AuthPhase.authorizing &&
          {AuthPhase.requiresLogin, AuthPhase.signedOut}.contains(next.$3)) {
        return;
      }
      if ({AuthPhase.signedIn, AuthPhase.refreshing}.contains(previous.$3) &&
          next.$3 == AuthPhase.requiresLogin &&
          (currentPath == '/profile' ||
              RegExp(r'^/novels/[^/]+$').hasMatch(currentPath))) {
        // The detail provider drops account data and re-reads this identifier.
        // This preserves only the route, never authenticated content or writes.
        return;
      }
      if (ref
          .read(loginRecoveryProvider.notifier)
          .retains(currentPath, ref.read(authStateProvider))) {
        return;
      }
      // An unfinished login must retain its source stack and safe continuation.
      // Account-bound pages below it already rebuild with the new epoch.
      final currentAccount = ref.read(authStateProvider);
      if (currentPath == '/login' &&
          !currentAccount.hasSession &&
          !currentAccount.isGuest) {
        return;
      }
      resetScheduled = true;
      final accountPage =
          router.routerDelegate.currentConfiguration.isNotEmpty &&
          router.routerDelegate.currentConfiguration.last.matchedLocation ==
              '/settings/account';
      final guestProfile =
          previous.$1 == 'signed-out' &&
          next.$1 == 'signed-out' &&
          router.routerDelegate.currentConfiguration.isNotEmpty &&
          router.routerDelegate.currentConfiguration.last.matchedLocation ==
              '/profile';
      final loginPage =
          router.routerDelegate.currentConfiguration.isNotEmpty &&
          router.routerDelegate.currentConfiguration.last.matchedLocation ==
              '/login';
      final continuation = safeStartupContinuation(
        currentUri.queryParameters['next'],
      );
      final startupPage =
          router.routerDelegate.currentConfiguration.uri.path == '/startup';
      if (startupPage) {
        resetScheduled = false;
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        resetScheduled = false;
        if (!ref.mounted) return;
        navigatorKey.currentState?.popUntil((route) => route.settings is Page);
        router.go(
          accountPage
              ? '/settings/account'
              : loginPage &&
                    !ref.read(authStateProvider).hasSession &&
                    !ref.read(authStateProvider).isGuest
              ? '/login'
              : guestProfile
              ? '/profile'
              : loginPage
              ? continuation
              : '/home',
        );
      });
    },
  );
  ref.onDispose(router.dispose);
  return router;
});

BookmarkVisibility _visibility(GoRouterState state) =>
    state.uri.queryParameters['visibility'] == 'private'
    ? BookmarkVisibility.private
    : BookmarkVisibility.public;

BlockingSection _blockingSection(GoRouterState state) =>
    BlockingSection.values
        .where((value) => value.name == state.uri.queryParameters['section'])
        .firstOrNull ??
    BlockingSection.local;

class _NovelAccountPage extends ConsumerWidget {
  const _NovelAccountPage({required this.builder});
  final Widget Function() builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyedSubtree(
    key: ValueKey(ref.watch(artworkAccountScopeProvider)),
    child: builder(),
  );
}

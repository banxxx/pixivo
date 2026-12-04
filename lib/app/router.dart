import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/artworks/presentation/artwork_detail_page.dart';
import '../features/artworks/presentation/artwork_viewer_page.dart';
import '../features/artworks/presentation/bookmarks_page.dart';
import '../features/artworks/presentation/bookmark_tags_page.dart';
import '../features/artworks/presentation/bookmark_tag_create_page.dart';
import '../features/artworks/domain/bookmark_visibility.dart';
import '../features/artists/domain/artist_query.dart';
import '../features/artists/presentation/artist_page.dart';
import '../features/artists/presentation/artist_list_page.dart';
import '../features/artists/presentation/following_page.dart';
import '../features/auth/presentation/account_page.dart';
import '../features/discover/presentation/discover_page.dart';
import '../features/discover/presentation/latest_page.dart';
import '../features/discover/presentation/ranking_page.dart';
import '../features/artworks/domain/feed_query.dart';
import '../features/home/presentation/home_page.dart';
import '../features/history/presentation/history_page.dart';
import '../features/history/presentation/history_settings_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/search/presentation/search_page.dart';
import '../shared/widgets/page_header.dart';
import 'widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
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
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => SearchPage(
          initialWord: state.uri.queryParameters['word'] ?? '',
          initialArtists: state.uri.queryParameters['type'] == 'artists',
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
        builder: (context, state) => const ArtistListPage(
          query: ArtistQuery.recommended(),
          title: '推荐作者',
        ),
      ),
      GoRoute(
        path: '/artists/:id',
        builder: (context, state) =>
            ArtistPage(artistId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'following',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.following(
                userId: state.pathParameters['id']!,
                visibility: _visibility(state),
              ),
              title: _visibility(state) == BookmarkVisibility.private
                  ? '私密关注'
                  : '关注作者',
            ),
          ),
          GoRoute(
            path: 'followers',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.followers(state.pathParameters['id']!),
              title: '粉丝',
            ),
          ),
          GoRoute(
            path: 'mypixiv',
            builder: (context, state) => ArtistListPage(
              query: ArtistQuery.myPixiv(state.pathParameters['id']!),
              title: '好 P 友',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/artworks/:id',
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
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'account',
            builder: (context, state) => const AccountPage(),
          ),
          GoRoute(
            path: 'history',
            builder: (context, state) => const HistorySettingsPage(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: PageMessage(
        title: '页面不存在',
        action: TextButton(
          onPressed: () => context.go('/home'),
          child: const Text('返回推荐'),
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

BookmarkVisibility _visibility(GoRouterState state) =>
    state.uri.queryParameters['visibility'] == 'private'
    ? BookmarkVisibility.private
    : BookmarkVisibility.public;

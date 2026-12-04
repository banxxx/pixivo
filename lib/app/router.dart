import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/artworks/presentation/artwork_detail_page.dart';
import '../features/artworks/presentation/artwork_viewer_page.dart';
import '../features/auth/presentation/account_page.dart';
import '../features/discover/presentation/discover_page.dart';
import '../features/discover/presentation/latest_page.dart';
import '../features/discover/presentation/ranking_page.dart';
import '../features/artworks/domain/feed_query.dart';
import '../features/home/presentation/home_page.dart';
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

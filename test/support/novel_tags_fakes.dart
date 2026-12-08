import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_bookmarks_page.dart';
import 'package:pixivo/features/novels/presentation/novel_tags_page.dart';
import 'package:pixivo/features/novels/presentation/novel_tag_create_page.dart';
import 'package:pixivo/features/novels/presentation/novel_tag_progress_page.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_favorites_fakes.dart';

class TagRemote extends FavoriteRemote {
  bool dynamicTags = false;
  final uncertainIds = <String>{};
  final tagRanges = <BookmarkVisibility>[];
  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    if (uncertainIds.contains(id) && writeIds.contains(id)) {
      verifyIds.add(id);
      verifySignals.add(cancellation);
      throw const AppFailure(AppFailureKind.network);
    }
    return super.bookmarkDetail(id, cancellation: cancellation);
  }

  @override
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    tagRanges.add(visibility);
    if (dynamicTags) {
      final counts = <String, int>{};
      for (final n in rows) {
        final d = saved(n.id);
        if (!d.isBookmarked || d.visibility != visibility) continue;
        for (final tag in d.tags.toSet()) {
          counts[tag] = (counts[tag] ?? 0) + 1;
        }
      }
      tags = [
        for (final e in counts.entries)
          BookmarkTag(name: e.key, count: e.value),
      ];
    }
    return super.bookmarkTags(
      userId,
      visibility,
      cursor: cursor,
      cancellation: cancellation,
    );
  }
}

class TagFixture extends FavoriteFixture {
  TagFixture() {
    remote = TagRemote();
  }
  String start = '/novels/bookmarks/tags';
  @override
  Future<void> mount(
    WidgetTester t, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    String? tag,
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
        localDataStoreProvider.overrideWithValue(MemoryLocalDataStore()),
        bookmarkPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
      ],
    );
    BookmarkVisibility range(GoRouterState s) =>
        s.uri.queryParameters['visibility'] == 'private'
        ? BookmarkVisibility.private
        : BookmarkVisibility.public;
    router = GoRouter(
      initialLocation: Uri(
        path: start,
        queryParameters: {'visibility': visibility.name, 'tag': ?tag},
      ).toString(),
      routes: [
        GoRoute(
          path: '/novels/bookmarks/tags',
          builder: (_, s) => NovelTagsPage(initialVisibility: range(s)),
        ),
        GoRoute(
          path: '/novels/bookmarks/tags/new',
          builder: (_, s) => NovelTagCreatePage(initialVisibility: range(s)),
        ),
        GoRoute(
          path: '/novels/bookmarks/tags/progress',
          builder: (_, _) => const NovelTagProgressPage(),
        ),
        GoRoute(
          path: '/novels/bookmarks',
          builder: (_, s) => NovelBookmarksPage(
            initialVisibility: range(s),
            initialTag: s.uri.queryParameters['tag'],
          ),
        ),
        for (final path in ['/profile', '/novels', '/novels/:id'])
          GoRoute(
            path: path,
            builder: (_, s) => Scaffold(body: Text('destination:${s.uri}')),
          ),
        GoRoute(
          path: '/login',
          builder: (_, s) =>
              Scaffold(body: Text('login:${s.uri.queryParameters['next']}')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (c, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(large ? 2 : 1),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (remote.tagGate != null || remote.feedGate != null) {
      await t.pump();
      await t.pump();
    } else {
      await settleImageWidgets(t);
    }
  }
}

Future<TagFixture> mountTags(
  WidgetTester t, {
  TagFixture? fixture,
  bool create = false,
  bool large = false,
  bool dark = false,
  BookmarkVisibility visibility = BookmarkVisibility.public,
}) async {
  final f = fixture ?? TagFixture();
  if (create) f.start = '/novels/bookmarks/tags/new';
  addTearDown(() => f.dispose(t));
  await f.mount(t, visibility: visibility, large: large, dark: dark);
  return f;
}

Future<void> tagDraft(
  WidgetTester t, {
  String name = '新标签',
  List<String> ids = const ['810001', '810002'],
}) async {
  await t.enterText(nf('nt-name'), name);
  for (final id in ids) {
    await favoriteTap(t, 'nf-row-$id');
  }
}

Future<void> tagSubmit(WidgetTester t) async {
  await favoriteTap(t, 'nt-save');
  await favoriteTap(t, 'nt-confirm');
}

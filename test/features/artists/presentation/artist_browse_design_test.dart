import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/application/artist_link_actions_provider.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/presentation/following_timeline.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/artists_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  Future<ArtistsFixture> mount(
    WidgetTester t, {
    String route = '/artists/910001',
    ArtistsFixture? fixture,
    Size size = const Size(390, 844),
    double scale = 1,
    bool dark = false,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final f = fixture ?? ArtistsFixture();
    if (dark) {
      f.container.read(appPreferencesProvider);
      await t.pump();
      await f.container
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark));
    }
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      f.dispose();
    });
    await f.mount(t, route: route);
    return f;
  }

  testWidgets(
    'five artist tabs keep distinct queries and public bookmark owner',
    (t) async {
      final f = await mount(t);
      expect(
        f.artworks.calls.last.$1,
        FeedQuery.artistWorks(artistId: artistsUserId),
      );
      await artistsTap(t, 'artist-works-manga');
      expect(
        f.artworks.calls.last.$1,
        FeedQuery.artistWorks(
          artistId: artistsUserId,
          contentType: ArtworkContentType.manga,
        ),
      );
      await artistsTap(t, 'artist-works-novels');
      expect(
        f.novels.calls.last.$1,
        const NovelQuery(kind: NovelFeedKind.artist, userId: artistsUserId),
      );
      expect(find.text('合成小说 0'), findsOneWidget);
      await artistsTap(t, 'artist-works-bookmarks');
      expect(
        f.artworks.calls.last.$1,
        FeedQuery.bookmarks(userId: artistsUserId),
      );
      await artistsTap(t, 'artist-works-about');
      expect(
        find.byKey(const ValueKey('artist-about-relations')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('artist-followers')), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'section deep link renders novels without requesting illustration results',
    (t) async {
      final f = await mount(t, route: '/artists/910001?section=novels');
      expect(f.novels.calls.single.$1.kind, NovelFeedKind.artist);
      expect(f.artworks.calls, isEmpty);
      expect(find.text('合成小说 0'), findsOneWidget);
    },
  );
  testWidgets(
    'missing public metadata remains explicit and links stay absent',
    (t) async {
      final f = ArtistsFixture()..artists.missing = true;
      await mount(t, fixture: f, route: '/artists/910001?section=about');
      expect(find.text('未提供账号名称'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      expect(
        find.byKey(
          const ValueKey(
            'artist-link-https://portfolio.example.invalid/artist',
          ),
        ),
        findsNothing,
      );
      expect(find.text('粉丝 0'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('novel failure retries without refreshing the profile', (
    t,
  ) async {
    final f = ArtistsFixture()..novels.fail = true;
    await mount(t, fixture: f, route: '/artists/910001?section=novels');
    expect(f.artists.detailCalls, hasLength(1));
    f.novels.fail = false;
    await t.tap(find.text('重试'));
    await settleViewer(t);
    expect(find.text('合成小说 0'), findsOneWidget);
    expect(f.artists.detailCalls, hasLength(1));
    expect(f.novels.calls, hasLength(2));
  });
  testWidgets(
    'relations switch following followers friends and search only loaded users',
    (t) async {
      final f = await mount(t, route: '/artists/910001/following');
      await t.enterText(
        find.byKey(const ValueKey('artist-relation-search')),
        'synthetic_1',
      );
      await t.pump();
      expect(find.text('合成作者 910002'), findsOneWidget);
      expect(find.text('合成作者 910003'), findsNothing);
      final before = f.artists.calls.length;
      await t.enterText(
        find.byKey(const ValueKey('artist-relation-search')),
        'synthetic_0',
      );
      await t.pump();
      expect(f.artists.calls, hasLength(before));
      await artistsTap(t, 'artist-relation-followers');
      expect(f.artists.calls.last.$1, ArtistQuery.followers(artistsUserId));
      await artistsTap(t, 'artist-relation-friends');
      expect(f.artists.calls.last.$1, ArtistQuery.myPixiv(artistsUserId));
    },
  );
  testWidgets(
    'empty relation projection retains manual cursor and append retry',
    (t) async {
      final f = ArtistsFixture()..artists.hasMore = true;
      await mount(t, fixture: f, route: '/artists/910001/following');
      await t.enterText(
        find.byKey(const ValueKey('artist-relation-search')),
        'synthetic_7',
      );
      await t.pump();
      expect(find.text('已加载内容中暂无匹配项'), findsOneWidget);
      f.artists.failAppend = true;
      await t.tap(find.text('继续加载'));
      await settleViewer(t);
      expect(find.text('更多作者加载失败'), findsOneWidget);
      f.artists.failAppend = false;
      await t.tap(find.text('重试'));
      await settleViewer(t);
      expect(find.text('合成作者 910008'), findsOneWidget);
    },
  );
  testWidgets('foreign private relations never fetch private list', (t) async {
    final f = await mount(
      t,
      route: '/artists/910001/following?visibility=private',
    );
    expect(find.text('仅可查看自己的私密关注'), findsOneWidget);
    expect(
      f.artists.calls.where((c) => c.$1 is FollowingArtistsQuery),
      isEmpty,
    );
  });
  testWidgets(
    'following projections reuse one source and show separate work kinds',
    (t) async {
      final f = await mount(t, route: '/following');
      expect(
        find.byKey(const ValueKey('following-work-920001')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('following-work-920002')), findsNothing);
      final before = f.artworks.calls.length;
      await artistsTap(t, 'following-tab-manga');
      expect(
        find.byKey(const ValueKey('following-work-920002')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('following-work-920001')), findsNothing);
      expect(f.artworks.calls, hasLength(before));
      await artistsTap(t, 'following-tab-novels');
      expect(
        f.novels.calls.single.$1,
        const NovelQuery(kind: NovelFeedKind.following),
      );
      expect(find.text('发布日期未提供'), findsOneWidget);
      expect(find.text('今天'), findsOneWidget);
      expect(find.text('昨天'), findsOneWidget);
    },
  );
  testWidgets(
    'following empty projection explicitly continues the source cursor',
    (t) async {
      final f = ArtistsFixture()..artworks.emptyFirst = true;
      await mount(t, fixture: f, route: '/following');
      final initialCalls = f.artworks.calls.length;
      expect(f.artworks.calls.every((call) => call.$2 == null), isTrue);
      await t.pump(const Duration(seconds: 1));
      expect(f.artworks.calls, hasLength(initialCalls));
      await t.tap(find.text('继续加载'));
      await settleViewer(t);
      expect(
        find.byKey(const ValueKey('following-work-920001')),
        findsOneWidget,
      );
      expect(f.artworks.calls, hasLength(initialCalls + 1));
    },
  );
  testWidgets('novel follows retain selected private visibility', (t) async {
    final f = await mount(t, route: '/following');
    await artistsTap(t, 'following-visibility');
    await t.tap(find.text('私密关注').last);
    await settleViewer(t);
    await artistsTap(t, 'following-tab-novels');
    expect(f.novels.calls.single.$1.visibility, BookmarkVisibility.private);
    expect(
      f.artworks.calls.last.$1,
      const FeedQuery.following(visibility: BookmarkVisibility.private),
    );
  });
  testWidgets('artist thumbnail and work thumbnail have independent routes', (
    t,
  ) async {
    final f = await mount(t, route: '/following');
    await artistsTap(t, 'following-author-/artworks/920001');
    expect(
      f.container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .last
          .matchedLocation,
      '/artists/910001',
    );
    f.container.read(appRouterProvider).pop();
    await settleViewer(t);
    await artistsTap(t, 'following-thumbnail-/artworks/920001');
    expect(
      f.container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .last
          .matchedLocation,
      '/artworks/920001',
    );
  });
  testWidgets(
    'recommendation failure does not remove loaded following entries',
    (t) async {
      final f = ArtistsFixture()..artists.failRecommended = true;
      await mount(t, fixture: f, route: '/following');
      expect(
        find.byKey(const ValueKey('following-work-920001')),
        findsOneWidget,
      );
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, -440));
      await settleViewer(t);
      expect(find.text('重试'), findsWidgets);
      final before = f.artworks.calls.length;
      f.artists.failRecommended = false;
      await t.tap(find.text('重试').last);
      await settleViewer(t);
      expect(f.artworks.calls, hasLength(before));
    },
  );
  testWidgets(
    'public author link requires explicit host confirmation and handles failure',
    (t) async {
      final f = await mount(t, route: '/artists/910001?section=about');
      await artistsTap(
        t,
        'artist-link-https://portfolio.example.invalid/artist',
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(f.links.calls, isEmpty);
      await t.tap(find.text('取消'));
      await settleViewer(t);
      expect(f.links.calls, isEmpty);
      f.links.opened = false;
      await artistsTap(
        t,
        'artist-link-https://portfolio.example.invalid/artist',
      );
      await t.tap(find.widgetWithText(TextButton, '打开作者外部链接'));
      await settleViewer(t);
      expect(f.links.calls, hasLength(1));
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
      f.links.opened = true;
      await artistsTap(
        t,
        'artist-link-https://portfolio.example.invalid/artist',
      );
      await t.tap(find.widgetWithText(TextButton, '打开作者外部链接'));
      await settleViewer(t);
      expect(find.text('已打开作者链接'), findsOneWidget);
    },
  );
  testWidgets('changed adapter closes link confirmation without launching', (
    t,
  ) async {
    final f = await mount(t, route: '/artists/910001?section=about');
    await artistsTap(t, 'artist-link-https://portfolio.example.invalid/artist');
    f.activeLinks = ArtistsLinks();
    f.container.invalidate(artistLinkActionsProvider);
    await settleViewer(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(f.links.calls, isEmpty);
    expect(f.activeLinks.calls, isEmpty);
    expect(t.takeException(), isNull);
  });
  testWidgets('late external result is ignored after account replacement', (
    t,
  ) async {
    final f = await mount(t, route: '/artists/910001?section=about');
    f.links.pending = Completer<bool>();
    await artistsTap(t, 'artist-link-https://portfolio.example.invalid/artist');
    await t.tap(find.widgetWithText(TextButton, '打开作者外部链接'));
    await settleViewer(t);
    expect(f.links.calls, hasLength(1));
    f.container.read(viewerScopeProvider.notifier).change();
    await settleViewer(t);
    f.links.pending!.complete(true);
    await settleViewer(t);
    expect(find.text('已打开作者链接'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'repository replacement resets artist tab and removes old dialog',
    (t) async {
      final f = await mount(t);
      await artistsTap(t, 'artist-works-about');
      await artistsTap(
        t,
        'artist-link-https://portfolio.example.invalid/artist',
      );
      f.activeArtists = ArtistsRepository()..missing = true;
      f.container.invalidate(artistRepositoryProvider);
      await settleViewer(t);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('未提供账号名称'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('artist-about-relations')),
        findsNothing,
      );
      expect(f.links.calls, isEmpty);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('relation visibility chooser closes when the viewer changes', (
    t,
  ) async {
    final f = ArtistsFixture()..viewerId = artistsUserId;
    await mount(t, fixture: f, route: '/artists/910001/following');
    await artistsTap(t, 'artist-relation-visibility');
    expect(find.byType(SimpleDialog), findsOneWidget);
    f.viewerId = artistsViewerId;
    f.container.invalidate(currentUserIdProvider);
    await settleViewer(t);
    expect(find.byType(SimpleDialog), findsNothing);
    expect(
      f.artists.calls.where(
        (c) =>
            c.$1 is FollowingArtistsQuery &&
            (c.$1 as FollowingArtistsQuery).visibility ==
                BookmarkVisibility.private,
      ),
      isEmpty,
    );
  });
  testWidgets('follow writes invalidate both public and private novel feeds', (
    t,
  ) async {
    final f = await mount(t, route: '/following');
    final subscriptions = [
      for (final v in BookmarkVisibility.values)
        f.container.listen(
          novelFeedProvider(
            NovelQuery(kind: NovelFeedKind.following, visibility: v),
          ),
          (_, _) {},
        ),
    ];
    addTearDown(() {
      for (final s in subscriptions) {
        s.close();
      }
    });
    await t.pumpAndSettle();
    final before = f.novels.calls.length;
    final c = f.container.read(artistFollowControllerProvider.notifier);
    c.seed(syntheticArtist());
    await c.setFollowed(
      artistsUserId,
      true,
      visibility: BookmarkVisibility.private,
    );
    await settleViewer(t);
    expect(f.novels.calls.length, before + 2);
  });
  testWidgets('sensitive following artwork and novel thumbnails stay gated', (
    t,
  ) async {
    final f = ArtistsFixture(
      works: ArtistsWorks(items: artistWorks(sensitive: true)),
    );
    f.novels.items = [
      Novel(
        id: '930001',
        title: 'sensitive synthetic',
        author: syntheticArtist(),
        cover: Uri.parse('https://images.example.invalid/gated'),
        xRestrict: 1,
      ),
    ];
    await mount(t, fixture: f, route: '/following');
    expect(find.byIcon(Icons.visibility_off_outlined), findsWidgets);
    await artistsTap(t, 'following-tab-novels');
    expect(find.textContaining('sensitive synthetic'), findsNothing);
    expect(
      f.images.requests.where((r) => r.$1.host == 'images.example.invalid'),
      isEmpty,
    );
  });
  testWidgets('artist manga cover keeps metadata ratio without clamping', (
    t,
  ) async {
    final f = await mount(t, route: '/artists/910001?section=manga');
    final image = find.byType(ArtworkImage).first;
    final size = t.getSize(image);
    final work = f.artworks.items.firstWhere((a) => a.id == '920002');
    expect(size.width / size.height, closeTo(work.size!.aspectRatio, 0.0001));
    expect(t.widget<ArtworkImage>(image).fit, BoxFit.contain);
  });
  testWidgets('large type keeps the initial selected About tab visible', (
    t,
  ) async {
    await mount(
      t,
      route: '/artists/910001?section=about',
      size: const Size(320, 640),
      scale: 2,
    );
    final tab = t.getRect(find.byKey(const ValueKey('artist-works-about')));
    expect(tab.left, greaterThanOrEqualTo(16));
    expect(tab.right, lessThanOrEqualTo(304));
    expect(t.getRect(find.byKey(const ValueKey('artist-profile-hero'))).top, 0);
  });
  for (final route in [
    '/artists/910001',
    '/artists/910001?section=novels',
    '/artists/910001?section=about',
    '/artists/910001/following',
    '/following',
  ]) {
    for (final landscape in [false, true]) {
      testWidgets('responsive artist route $route landscape=$landscape', (
        t,
      ) async {
        await mount(
          t,
          route: route,
          size: landscape ? const Size(844, 390) : const Size(320, 640),
          scale: landscape ? 1.3 : 2,
          dark: true,
        );
        expect(
          Theme.of(t.element(find.byType(Scaffold).first)).brightness,
          Brightness.dark,
        );
        final scroll = find.byType(CustomScrollView);
        if (scroll.evaluate().isNotEmpty) {
          await t.drag(scroll.last, const Offset(0, -360));
          await settleViewer(t);
        }
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets(
    'date grouping distinguishes unknown, previous day and future dates',
    (t) async {
      late BuildContext context;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final now = DateTime(2026, 12, 7, 0, 1);
      expect(followingDateLabel(context, null, now), '发布日期未提供');
      expect(
        followingDateLabel(context, DateTime(2026, 12, 6, 23, 59), now),
        '昨天',
      );
      expect(
        followingDateLabel(context, DateTime(2026, 12, 7, 23, 59), now),
        '今天',
      );
      expect(
        followingDateLabel(context, DateTime(2027, 1, 1), now),
        isNot('今天'),
      );
    },
  );
}

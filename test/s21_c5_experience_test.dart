import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/app/widgets/app_shell.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/network/pixiv_endpoint.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/artworks/presentation/artwork_viewer_page.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/presentation/comment_composer_sheet.dart';
import 'package:pixivo/features/comments/presentation/comments_page.dart';
import 'package:pixivo/features/comments/presentation/sample_comment_preview.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/discover/application/ranking_date.dart';
import 'package:pixivo/features/discover/presentation/discover_page.dart';
import 'package:pixivo/features/downloads/application/demo_queue.dart';
import 'package:pixivo/features/home/presentation/home_page.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_series_detail_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/novels/presentation/novel_ranking_page.dart';
import 'package:pixivo/features/novels/presentation/novel_series_page.dart';
import 'package:pixivo/features/search/application/demo_search_order.dart';
import 'package:pixivo/features/search/presentation/search_page.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';
import 'support/synthetic_metadata.dart';
import 'support/viewer_fakes.dart' show settleViewer;

Finder _key(String id) => find.byKey(ValueKey(id));

class _View {
  _View(this.t, {SyntheticMetadata? api, bool guest = false})
    : container = ProviderContainer(
        overrides: [
          rankingClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 14),
          ),
          if (api == null) ...[
            ...demoInteractionOverrides,
            artworkRepositoryOverride,
            artistRepositoryOverride,
            discoveryRepositoryOverride,
            demoCurrentUserIdOverride,
            allowImagePreloadProvider.overrideWithValue(true),
          ] else ...[
            appDataModeProvider.overrideWithValue(AppDataMode.online),
            currentUserIdProvider.overrideWithValue(guest ? null : '9001'),
            pixivApiClientProvider.overrideWithValue(api.client),
            remoteArtworkRepositoryOverride,
            remoteDiscoveryRepositoryOverride,
            remoteCommentRepositoryOverride,
            remoteNovelRepositoryOverride,
            remoteOfficialMuteOverride,
          ],
        ],
      );
  final WidgetTester t;
  final ProviderContainer container;
  final screen = GlobalKey();
  Future<void> open(
    Widget page, {
    bool shell = false,
    bool narrow = false,
  }) async {
    await prepareCloseoutView(t, narrow: narrow);
    final router = GoRouter(
      routes: [
        if (shell)
          StatefulShellRoute.indexedStack(
            builder: (_, _, navigation) =>
                AppShell(navigationShell: navigation),
            branches: [
              for (final (path, body) in [
                ('/', page),
                ('/discover', const DiscoverPage()),
                ('/profile', const SizedBox.shrink()),
              ])
                StatefulShellBranch(
                  routes: [GoRoute(path: path, builder: (_, _) => body)],
                ),
            ],
          )
        else
          GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, s) =>
              ArtworkDetailPage(artworkId: s.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'comments',
              builder: (_, s) =>
                  CommentsPage(query: CommentQuery(s.pathParameters['id']!)),
            ),
          ],
        ),
        GoRoute(
          path: '/novels/:id/comments',
          builder: (_, s) => NovelCommentsPage(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: narrow ? AppTheme.dark : AppTheme.light,
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (_, child) => RepaintBoundary(key: screen, child: child),
        ),
      ),
    );
    if (page is ArtworkViewerPage) {
      await settleViewer(t);
    } else {
      await settleImageWidgets(t);
    }
  }

  Future<void> tap(String id) async {
    final f = _key(id);
    expect(f, findsOneWidget, reason: id);
    if (f.hitTestable().evaluate().isEmpty) {
      await t.ensureVisible(f);
      await settleImageWidgets(t);
    }
    await t.tap(f);
    await t.pump();
    if (id.startsWith('viewer-')) {
      await settleViewer(t);
    } else {
      await settleImageWidgets(t);
    }
  }

  Future<void> capture(String name, List<String> ids) async {
    await closeoutShot(t, screen, 's21-c5-117-$name');
    for (final id in ids) {
      debugPrint('117 $name $id ${t.getRect(_key(id))}');
    }
  }
}

SyntheticMetadata _api() {
  final api = SyntheticMetadata();
  addTearDown(api.client.close);
  return api;
}

const _mutes = {
  'muted_users': [
    {
      'user': {'id': 480, 'name': '屏蔽示例'},
    },
  ],
  'muted_tags': [],
  'mute_limit_count': 20,
  'muted_count': 1,
};
Map<String, Object> _chapter(int id) => {
  'id': id,
  'series': {'id': 77},
  'title': '第 $id 章 · 路上的风',
  'text_length': id * 1100,
  'create_date': '2026-11-0${id}T12:00:00Z',
};

void main() {
  testWidgets('home and discovery align inside real navigation shell', (
    t,
  ) async {
    final v = _View(t);
    await v.open(const HomePage(), shell: true);
    await v.capture('home', [
      'home-header',
      'home-trending',
      'night',
      'main-navigation-0',
    ]);
    expect(t.getRect(_key('home-header')), const Rect.fromLTWH(0, 44, 390, 48));
    expect(t.getRect(_key('home-trending')).bottom, 125);
    expect(t.getRect(_key('night')).top, 133);
    for (final e
        in find
            .descendant(
              of: _key('home-header'),
              matching: find.byType(IconButton),
            )
            .evaluate()) {
      expect(e.size, const Size(48, 48));
    }
    await v.tap('main-navigation-1');
    await v.capture('discover', [
      'discover-header',
      'discover-feature',
      'discover-shortcuts',
      'discover-following-header',
      'main-navigation-1',
    ]);
    expect(t.getRect(_key('discover-header')).bottom, 138);
    expect(t.getRect(_key('discover-shortcuts')).top, 342);
    expect(t.getRect(_key('discover-following-header')).top, 422);
    expect(
      t.getSize(_key('discover-filter-true')).height,
      greaterThanOrEqualTo(48),
    );
  });
  testWidgets('ranking uses one issue for label calendar and results', (
    t,
  ) async {
    final v = _View(t);
    await v.open(const NovelRankingPage());
    expect(find.text('2026年12月2日'), findsOneWidget);
    await v.capture('rank', [
      'nr-tabs',
      'nr-date-wrap',
      'nr-hero-810001',
      'nr-footer',
    ]);
    await v.tap('nr-date');
    expect(_key('nr-day-2026-12-02'), findsOneWidget);
    expect(t.widget<TextButton>(_key('nr-day-2026-12-30')).onPressed, isNull);
    await v.tap('nr-day-2026-12-03');
    await v.tap('nr-date-apply');
    expect(_key('nr-hero-810002'), findsOneWidget);
    expect(find.text('2026年12月3日'), findsOneWidget);
  });
  testWidgets('compact dark ranking and calendar support double text size', (
    t,
  ) async {
    final v = _View(t);
    await v.open(const NovelRankingPage(), narrow: true);
    await v.tap('nr-mode-week');
    await v.capture('rank-dark', ['nr-tabs', 'nr-date-wrap', 'nr-hero-810002']);
    await v.tap('nr-date');
    await v.capture('calendar-dark', ['nr-date-cancel', 'nr-date-apply']);
    await t.ensureVisible(_key('nr-date-latest'));
    await t.pumpAndSettle();
    expect(_key('nr-date-latest').hitTestable(), findsOneWidget);
  });
  testWidgets('search applying filters clears local popularity', (t) async {
    final v = _View(t);
    await v.open(const SearchPage(initialWord: '人物'));
    final order = demoSearchOrderProvider(SearchFeedQuery(word: '人物'));
    await v.tap('search-sort');
    await v.tap('search-sort-popular');
    expect(v.container.read(order), DemoSearchOrder.popular);
    await v.tap('search-filter');
    await v.tap('search-filter-apply');
    expect(v.container.read(order), isNull);
  });
  testWidgets('stamp and inline picker keep the selected text range', (
    t,
  ) async {
    final v = _View(t);
    await v.open(const NovelCommentsPage(id: '810001'));
    await v.tap('comment-open-composer');
    await t.enterText(_key('comment-input'), '月亮光');
    final text = t.widget<TextField>(_key('comment-input')).controller!;
    text.selection = const TextSelection(baseOffset: 1, extentOffset: 2);
    await v.tap('nc-expression-picker');
    await v.tap('nc-stamp-tab');
    await v.tap('nc-stamp-101');
    final submission = commentSubmissionProvider(
      const CommentQuery.novel('810001'),
    );
    expect(v.container.read(submission).draft.stampId, '101');
    await v.tap('nc-emoji-tab');
    await v.tap('demo-inline-0');
    expect(v.container.read(submission).draft.text, '月♡光');
    expect(text.selection, const TextSelection.collapsed(offset: 2));
    await v.capture('composer', ['comment-input-box', 'nc-expression-picker']);
  });
  testWidgets('artwork stamp picker restores the selection before insertion', (
    t,
  ) async {
    const query = CommentQuery('night');
    final v = _View(t);
    await v.open(
      const Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: CommentComposerSheet(query: query),
        ),
      ),
    );
    await t.enterText(_key('comment-input'), '月亮光');
    final text = t.widget<TextField>(_key('comment-input')).controller!;
    text.selection = const TextSelection(baseOffset: 1, extentOffset: 2);
    await v.tap('comment-stamp-picker');
    await v.tap('nc-stamp-tab');
    await v.tap('comment-stamp-101');
    expect(
      v.container.read(commentSubmissionProvider(query)).draft.stampId,
      '101',
    );
    await v.tap('comment-stamp-picker');
    await v.tap('nc-emoji-tab');
    await v.tap('demo-inline-0');
    expect(text.text, '月♡光');
    expect(
      v.container.read(commentSubmissionProvider(query)).draft.text,
      text.text,
    );
  });
  testWidgets(
    'viewer shows a decoded frame and delayed action opens finished job',
    (t) async {
      final v = _View(t);
      await v.open(const ArtworkViewerPage(artworkId: 'lace'));
      await v.tap('viewer-original');
      final ready = find.text('原图已就绪');
      expect(ready, findsOneWidget);
      final label = t.widget<RichText>(
        find.descendant(of: ready, matching: find.byType(RichText)),
      );
      expect(label.text.style?.fontFamily, 'Noto Sans SC');
      await v.tap('viewer-original');
      expect(ready, findsNothing);
      await v.tap('save-original-lace');
      await t.pump(const Duration(milliseconds: 1000));
      expect(
        v.container.read(demoQueueProvider).jobs.first.tab,
        SampleTab.done,
      );
      await t.tap(find.text('下载演示'));
      await settleImageWidgets(t);
      expect(_key('demo-view-lace'), findsOneWidget);
    },
  );
  testWidgets(
    'remote detail shows only eligible text and removes it on failed mute refresh',
    (t) async {
      final api = _api();
      var fail = false;
      api.respond = (r) {
        if (r.uri.path == PixivEndpoint.muteList.path) {
          return syntheticJson(fail ? {} : _mutes);
        }
        if (r.uri.path == PixivEndpoint.novelDetail.path) {
          return syntheticJson({
            'novel': {
              'id': 501,
              'title': '穿过山谷的列车',
              'caption': '一段合成的故事。',
              'text_length': 840,
              'total_bookmarks': 8,
            },
          });
        }
        if (r.uri.path == PixivEndpoint.novelComments.path) {
          return syntheticJson({
            'comments': [
              {
                'id': 1,
                'user': {'id': 480, 'name': '被屏蔽'},
                'comment': '隐藏内容',
              },
              {
                'id': 2,
                'user': {'id': 481},
                'comment': '不展示回复',
                'parent_comment': {'id': 1},
              },
              {
                'id': 3,
                'user': {'id': 482},
                'stamp': {'stamp_id': 3},
              },
              {
                'id': 4,
                'user': {'id': 483, 'name': '合成读者'},
                'comment': '列车穿过山谷，远处是晨雾中的原野。' * 12,
              },
            ],
          });
        }
        return syntheticJson({}, status: 404);
      };
      final v = _View(t, api: api);
      await v.open(const NovelDetailPage(id: '501'));
      final preview = _key('novel-comment-preview');
      expect(preview, findsOneWidget);
      expect(t.widget<Text>(preview).maxLines, 2);
      expect(find.textContaining('合成读者 · 列车'), findsOneWidget);
      expect(t.getRect(_key('novel-detail-bottom')).top, 758);
      await v.capture('detail', [
        'novel-detail-bottom',
        'novel-comment-preview',
      ]);
      expect(
        api.requests
            .where((r) => r.uri.path == PixivEndpoint.novelComments.path)
            .single
            .uri
            .queryParameters['novel_id'],
        '501',
      );
      fail = true;
      v.container.invalidate(officialMuteProvider);
      await t.pumpAndSettle();
      expect(v.container.read(officialMuteProvider).failure, isNotNull);
      expect(preview, findsNothing);
      expect(_key('demo-novel-preview'), findsNothing);
    },
  );
  testWidgets('guest preview sends no requests', (t) async {
    final api = _api();
    final v = _View(t, api: api, guest: true);
    await v.open(const Scaffold(body: NovelCommentPreview(id: '501')));
    expect(api.requests, isEmpty);
    expect(_key('novel-comment-preview'), findsNothing);
  });
  testWidgets(
    'remote series requires all pages and rejects overlapping or skipped rows',
    (t) async {
      final api = _api();
      var duplicate = false, malformed = false, muteUnavailable = false;
      api.respond = (r) {
        if (r.uri.path == PixivEndpoint.muteList.path) {
          return syntheticJson(muteUnavailable ? {} : _mutes);
        }
        if (r.uri.path != PixivEndpoint.novelSeries.path) {
          return syntheticJson({}, status: 404);
        }
        final first = !r.uri.queryParameters.containsKey('offset');
        return syntheticJson({
          'novel_series_detail': {
            'id': 77,
            'content_count': 2,
            'title': '沿途的晨光',
            'caption': '来自两站之间的旅途记录。',
          },
          'novels': first
              ? [
                  _chapter(1),
                  if (malformed) {'id': null},
                ]
              : [if (duplicate) _chapter(1), _chapter(2)],
          if (first) 'next_url': 'https://api.example.invalid/v2/novel/series?series_id=77&offset=1',
        });
      };
      final v = _View(t, api: api);
      await v.open(const NovelSeriesPage(id: '77'));
      expect(find.text('3300'), findsNothing);
      await v.tap('ns-load-more');
      expect(find.text('3300'), findsOneWidget);
      expect(find.text('最近投稿'), findsOneWidget);
      expect(find.text('章节合计（字）'), findsOneWidget);
      expect(t.getRect(_key('ns-order')).top, 422);
      await v.capture('series', [
        'ns-hero',
        'ns-stats',
        'ns-actions',
        'ns-caption',
        'ns-order',
      ]);
      muteUnavailable = true;
      v.container.invalidate(officialMuteProvider);
      await t.pumpAndSettle();
      expect(find.text('3300'), findsNothing);
      muteUnavailable = false;
      v.container.invalidate(officialMuteProvider);
      await t.pumpAndSettle();
      expect(find.text('3300'), findsOneWidget);
      final controller = v.container.read(
        novelSeriesDetailProvider('77').notifier,
      );
      for (final overlap in [true, false]) {
        duplicate = overlap;
        malformed = !overlap;
        final refresh = controller.refresh();
        await t.pumpAndSettle();
        expect(
          v.container.read(novelSeriesDetailProvider('77')).loading,
          isFalse,
        );
        await refresh;
        await v.tap('ns-load-more');
        await t.pumpAndSettle();
        expect(find.text('3300'), findsNothing);
        expect(find.textContaining('完整目录'), findsNothing);
        expect(_key('ns-chapter-2'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'online novel search paginates, writes once and resolves a stale readback',
    (t) async {
      final api = _api();
      var confirmed = false;
      const next =
          'https://api.example.invalid/v1/search/novel?word=rain&search_target=partial_match_for_tags&sort=date_desc&cursor=a%2Bb';
      api.respond = (r) {
        final path = r.uri.path;
        if (path == PixivEndpoint.muteList.path) {
          return syntheticJson(_mutes);
        }
        if (path == PixivEndpoint.novelSearch.path) {
          final second = r.uri.queryParameters.containsKey('cursor');
          return syntheticJson({
            'novels': [
              {
                'id': second ? 502 : 501,
                'title': second ? '下过雨的街道' : '雨停了',
                'is_bookmarked': false,
              },
            ],
            if (!second) 'next_url': next,
          });
        }
        if (path == PixivEndpoint.novelBookmarkDetail.path) {
          return syntheticJson({
            'bookmark_detail': {
              'is_bookmarked': confirmed,
              'restrict': 'public',
              'tags': [],
            },
          });
        }
        if (path == PixivEndpoint.addNovelBookmark.path) {
          return syntheticJson({});
        }
        return syntheticJson({}, status: 404);
      };
      final v = _View(t, api: api);
      await v.open(const SearchPage(initialWord: 'rain', initialNovels: true));
      expect(_key('novel-501'), findsOneWidget);
      await v.tap('nf-more');
      expect(_key('novel-502'), findsOneWidget);
      expect(
        api.requests
            .where((r) => r.uri.path == PixivEndpoint.novelSearch.path)
            .last
            .uri
            .toString(),
        next,
      );
      await v.tap('search-novel-bookmark-502');
      final provider = novelActionProvider((
        kind: NovelActionKind.bookmark,
        id: '502',
      ));
      expect(v.container.read(provider).uncertain, isTrue);
      confirmed = true;
      await v.tap('search-novel-bookmark-502');
      expect(v.container.read(provider).uncertain, isFalse);
      expect(v.container.read(provider).value, isTrue);
      final post = api.requests.where((r) => r.options.method == 'POST').single;
      expect(post.uri.path, PixivEndpoint.addNovelBookmark.path);
      expect(post.form['novel_id'], '502');
      expect(post.form['restrict'], 'public');
      expect(
        api.requests.where(
          (r) => r.uri.path == PixivEndpoint.novelBookmarkDetail.path,
        ),
        hasLength(3),
      );
    },
  );

  testWidgets(
    'online transitions from recommendations to artwork and discussion',
    (t) async {
      final api = _api();
      const art = {
        'id': 705,
        'title': '站台上的雨',
        'type': 'illust',
        'user': {'id': 61, 'name': '画师示例'},
        'width': 640,
        'height': 480,
        'is_bookmarked': false,
        'total_comments': 1,
      };
      api.respond = (r) {
        final path = r.uri.path;
        if (path == PixivEndpoint.muteList.path) {
          return syntheticJson(_mutes);
        }
        if (path == PixivEndpoint.trendingTags.path) {
          return syntheticJson({'trend_tags': []});
        }
        if (path == PixivEndpoint.recommended.path) {
          return syntheticJson({
            'illusts': [art],
          });
        }
        if (path == PixivEndpoint.detail.path) {
          return syntheticJson({'illust': art});
        }
        if (path == PixivEndpoint.related.path) {
          return syntheticJson({'illusts': []});
        }
        if (path == PixivEndpoint.artworkComments.path) {
          return syntheticJson({
            'comments': [
              {
                'id': 92,
                'user': {'id': 42, 'name': '合成读者'},
                'comment': '雨中车站',
              },
            ],
          });
        }
        return syntheticJson({}, status: 404);
      };
      final v = _View(t, api: api);
      await v.open(const Scaffold(body: HomePage()));
      await v.tap('artwork-open-705');
      expect(_key('detail-title'), findsOneWidget);
      await v.tap('artwork-comments-705');
      expect(_key('comment-92'), findsOneWidget);
      for (final endpoint in [
        PixivEndpoint.detail,
        PixivEndpoint.related,
        PixivEndpoint.artworkComments,
      ]) {
        final requests = api.requests.where((r) => r.uri.path == endpoint.path);
        expect(requests, isNotEmpty);
        expect(
          requests.every((r) => r.uri.queryParameters['illust_id'] == '705'),
          isTrue,
        );
      }
      expect(api.requests.every((r) => r.options.method == 'GET'), isTrue);
    },
  );
  testWidgets('online transitions keep novel preview in sync after posting', (
    t,
  ) async {
    final api = _api();
    var posted = false;
    const latest = {
      'id': 111,
      'user': {'id': 9001, 'name': '合成读者'},
      'comment': '送出后的新预览',
    };
    api.respond = (r) {
      final path = r.uri.path;
      if (path == PixivEndpoint.muteList.path) {
        return syntheticJson(_mutes);
      }
      if (path == PixivEndpoint.novelDetail.path) {
        return syntheticJson({
          'novel': {'id': 501, 'title': '雨天纪事'},
        });
      }
      if (path == PixivEndpoint.novelComments.path) {
        return syntheticJson({
          'comments': [
            if (posted) latest,
            {
              'id': 110,
              'user': {'id': 62, 'name': '示例'},
              'comment': '原来的预览',
            },
          ],
        });
      }
      if (path == PixivEndpoint.addNovelComment.path) {
        posted = true;
        return syntheticJson({'comment': latest});
      }
      return syntheticJson({}, status: 404);
    };
    final v = _View(t, api: api);
    await v.open(const NovelDetailPage(id: '501'));
    expect(find.text('示例 · 原来的预览'), findsOneWidget);
    await v.tap('novel-comments');
    await v.tap('comment-open-composer');
    await t.enterText(_key('comment-input'), '送出后的新预览');
    await t.pump();
    await v.tap('comment-submit');
    expect(_key('comment-111'), findsOneWidget);
    final post = api.requests.where((r) => r.options.method == 'POST').single;
    expect(post.uri.path, PixivEndpoint.addNovelComment.path);
    expect(post.form, {'novel_id': '501', 'comment': '送出后的新预览'});
    GoRouter.of(t.element(_key('comment-111'))).pop();
    await settleImageWidgets(t);
    expect(find.text('合成读者 · 送出后的新预览'), findsOneWidget);
    expect(find.text('示例 · 原来的预览'), findsNothing);
  });
}

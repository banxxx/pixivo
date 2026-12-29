import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/config/demo_ranking.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/presentation/artist_page.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/artworks/presentation/artwork_viewer_page.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/content_control/application/demo_social.dart';
import 'package:pixivo/features/downloads/application/demo_queue.dart';
import 'package:pixivo/features/downloads/presentation/demo_queue_page.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/novels/application/novel_series_detail_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/novels/presentation/novel_ranking_page.dart';
import 'package:pixivo/features/novels/presentation/novel_series_page.dart';
import 'package:pixivo/features/search/application/demo_search_order.dart';
import 'package:pixivo/features/search/presentation/search_page.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/tags/presentation/tag_detail_page.dart';
import 'package:pixivo/features/ugoira/data/demo_ugoira_repository.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';
import 'package:pixivo/features/ugoira/presentation/demo_export_sheet.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';
import 'support/viewer_fakes.dart' show settleViewer;

Finder k(String value) => find.byKey(ValueKey(value));

class _View {
  _View(this.t);
  final WidgetTester t;
  final screen = GlobalKey();
  final c = ProviderContainer(
    overrides: [
      ...demoInteractionOverrides,
      artworkRepositoryOverride,
      artistRepositoryOverride,
      discoveryRepositoryOverride,
      demoCurrentUserIdOverride,
      allowImagePreloadProvider.overrideWithValue(true),
    ],
  );
  late final GoRouter router;
  Future<void> open(Widget page, {bool narrow = false}) async {
    await prepareCloseoutView(t, narrow: narrow);
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/view',
          builder: (_, _) => const ArtworkViewerPage(artworkId: 'night'),
        ),
      ],
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      router.dispose();
      c.dispose();
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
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
    await settleImageWidgets(t);
  }

  Future<void> tap(String key, {bool wait = true}) async {
    final f = k(key);
    expect(f, findsOneWidget, reason: key);
    if (f.hitTestable().evaluate().isEmpty) {
      await t.ensureVisible(f);
      await settleImageWidgets(t);
    }
    await t.tap(f);
    await t.pump();
    if (wait) {
      if (key.startsWith('viewer-')) {
        await settleViewer(t);
        return;
      }
      await settleImageWidgets(t);
    }
  }

  Future<void> shot(String name, List<String> keys) async {
    await closeoutShot(t, screen, 's21-sro-$name');
    for (final key in keys) {
      final r = t.getRect(
        key.endsWith('-dialog')
            ? find.descendant(
                of: k(key),
                matching: find.byType(AppFrostedModalSurface),
              )
            : k(key),
      );
      debugPrint('RECT $name $key ${r.left} ${r.top} ${r.width} ${r.height}');
    }
  }
}

void main() {
  test('online defaults exclude synthetic actions and sample queue', () {
    final c = ProviderContainer(
      overrides: [
        appDataModeProvider.overrideWithValue(AppDataMode.online),
        ...demoInteractionOverrides,
        demoCurrentUserIdOverride,
      ],
    );
    addTearDown(c.dispose);
    c.read(demoSocialProvider.notifier).toggle((SampleAction.like, 'night'));
    expect(c.read(demoSocialProvider), isEmpty);
    expect(c.read(demoQueueProvider).jobs, isEmpty);
    expect(c.read(sampleArtworkInfoProvider('night')), isNull);
    expect(demoPeriod('week', '2026-12-02'), '2026-11-30 – 12-06');
    expect(demoPeriod('month', null), '2026-12');
  });
  testWidgets('tag follow report timeout retry and receipt', (t) async {
    final p = _View(t);
    await p.open(const TagDetailPage(tag: '人物'));
    await p.tap('tag-follow-demo');
    expect(
      p.c.read(demoSocialProvider),
      contains((SampleAction.followTag, '人物')),
    );
    await p.tap('tag-more');
    await p.shot('tag-final', ['tag-more-sheet', 'tag-menu-report']);
    await p.tap('tag-menu-report');
    await p.tap('social-option-1');
    await p.tap('social-submit');
    expect(find.textContaining('选择已保留'), findsOneWidget);
    await p.tap('social-submit');
    expect(find.text('已模拟举报'), findsOneWidget);
  });
  testWidgets('artist message and public mutual sample edges', (t) async {
    final p = _View(t);
    await p.open(const ArtistPage(artistId: 'demo-artist-ann'));
    expect(p.c.read(demoMutualProvider('demo-artist-ann'))?.length, 2);
    await p.tap('artist-message-demo');
    await p.tap('social-option-0');
    await p.tap('social-submit');
    await p.shot('message', ['social-submit']);
    await p.tap('social-submit');
    expect(find.text('已模拟发送'), findsOneWidget);
  });
  testWidgets('author threads inline expressions and comment report', (
    t,
  ) async {
    final p = _View(t);
    await p.open(const NovelCommentsPage(id: '810001'));
    await p.tap('comment-filter-author');
    expect(k('comment-920002'), findsOneWidget);
    expect(k('comment-920001'), findsNothing);
    await p.tap('comment-filter-stamps');
    expect(k('comment-920008'), findsOneWidget);
    expect(k('comment-920009'), findsOneWidget);
    await p.tap('comment-more-920008');
    await p.shot('comment-final', ['comment-more-sheet']);
    await p.tap('comment-menu-report');
    await p.tap('social-option-0');
    await p.tap('social-submit');
    await p.tap('social-submit');
    expect(find.text('已模拟举报'), findsOneWidget);
    await t.tap(find.text('完成').last);
    await t.pumpAndSettle();
    await p.tap('comment-open-composer');
    await t.enterText(k('comment-input'), '月光');
    final field = t.widget<TextField>(k('comment-input'));
    field.controller!.selection = const TextSelection.collapsed(offset: 1);
    await p.tap('nc-expression-picker');
    await p.tap('demo-inline-0');
    expect(
      p.c
          .read(commentSubmissionProvider(const CommentQuery.novel('810001')))
          .draft
          .text,
      '月♡光',
    );
    await p.shot('emoji-final', ['nc-composer', 'comment-input-box']);
  });
  testWidgets('ranking period and complete series directory', (t) async {
    final p = _View(t);
    await p.open(const NovelRankingPage());
    expect(k('nr-hero-810001'), findsOneWidget);
    await p.tap('nr-mode-week');
    expect(k('nr-hero-810002'), findsOneWidget);
    await p.shot('rank', ['nr-tabs', 'nr-date-wrap', 'nr-hero-810002']);
  });
  testWidgets('series totals and reverse chapters', (t) async {
    final p = _View(t);
    await p.open(const NovelSeriesPage(id: '810200'));
    final chapters = p.c.read(novelSeriesDetailProvider('810200')).chapters;
    expect(chapters.length, 12);
    final total = find.descendant(
      of: k('ns-stats'),
      matching: find.text('14.8万'),
    );
    expect(total, findsOneWidget);
    expect(t.widget<Text>(total).semanticsLabel, '148000');
    await p.tap('ns-reverse');
    expect(k('ns-chapter-810012'), findsOneWidget);
    await p.shot('series-final', [
      'ns-hero',
      'ns-stats',
      'ns-actions',
      'ns-order',
    ]);
  });
  testWidgets('search local popularity and date reset', (t) async {
    final p = _View(t);
    await p.open(const SearchPage(initialWord: '人物'));
    await p.tap('search-sort');
    await p.shot('sort', ['search-sort-menu']);
    await p.tap('search-sort-popular');
    final query = SearchFeedQuery(word: '人物');
    expect(p.c.read(demoSearchOrderProvider(query)), DemoSearchOrder.popular);
    await p.tap('search-sort');
    await p.tap('search-sort-latest');
    expect(p.c.read(demoSearchOrderProvider(query)), isNull);
  });
  testWidgets('detail likes translation and adjacent viewer page', (t) async {
    final p = _View(t);
    await p.open(const ArtworkDetailPage(artworkId: 'night'));
    await t.drag(k('detail-main-image'), const Offset(0, -490));
    await settleImageWidgets(t);
    await p.tap('detail-translate-demo');
    await p.tap('detail-like');
    expect(find.text('末班电车驶过一片城市灯海。'), findsOneWidget);
    expect(
      p.c.read(demoSocialProvider),
      contains((SampleAction.like, 'night')),
    );
    await p.shot('detail-final', ['detail-statistics']);
    p.router.push('/view');
    await settleViewer(t);
    await p.tap('viewer-thumb-1');
    await p.tap('viewer-original');
    expect(p.c.read(samplePagesProvider)['night'], 1);
    await p.shot('viewer', ['viewer-topbar', 'viewer-thumbnails']);
    await p.tap('viewer-original');
    await p.tap('save-original-night');
    expect(p.c.read(demoQueueProvider).jobs.first.issue, isNull);
    p.c.read(demoQueueProvider.notifier).setOffline(true);
  });
  testWidgets('download queue offline resume permission and missing page', (
    t,
  ) async {
    final p = _View(t);
    await p.open(const Scaffold(body: SizedBox.expand()));
    openSampleQueue(t.element(find.byType(Scaffold)));
    await settleImageWidgets(t);
    await p.shot('failed-final', ['demo-storage', 'demo-tabs']);
    await p.tap('demo-offline');
    await p.tap('demo-view-night');
    expect(find.text('1 / 5'), findsOneWidget);
    await p.tap('demo-saved-back');
    await settleImageWidgets(t);
    await p.tap('demo-retry-night');
    await p.tap('demo-pause-night');
    await p.tap('demo-offline');
    await t.pump(const Duration(seconds: 1));
    expect(p.c.read(demoQueueProvider).jobs.first.saved.length, 2);
    await p.tap('demo-pause-night');
    await t.pump(const Duration(seconds: 3));
    await settleImageWidgets(t);
    expect(p.c.read(demoQueueProvider).jobs.first.saved.length, 5);
    await p.tap('demo-album-night');
    await p.shot('permission', ['demo-permission-dialog']);
    await p.tap('demo-allow');
    await p.tap('demo-allow');
    expect(find.text('已模拟保存到相册'), findsOneWidget);
    await p.tap('demo-lose-night');
    await p.tap('demo-retry-night');
    await p.shot('missing', ['demo-missing-dialog']);
    await p.tap('demo-fix');
    await t.pump(const Duration(seconds: 1));
    await settleImageWidgets(t);
    expect(p.c.read(demoQueueProvider).jobs.first.saved.length, 5);
  });
  testWidgets('compact dark queue disk recovery', (t) async {
    final p = _View(t);
    await p.open(const DemoQueuePage(), narrow: true);
    await p.tap('demo-retry-window');
    await p.shot('compact', ['demo-space-dialog']);
    await p.tap('demo-fix');
    await t.pump(const Duration(seconds: 1));
    expect(p.c.read(demoQueueProvider).jobs[1].tab, SampleTab.done);
  });
  testWidgets('export format cancel space recovery and simulated save', (
    t,
  ) async {
    final p = _View(t);
    await p.open(const Scaffold(body: SizedBox.expand()));
    final clip = UgoiraClip(
      metadata: DemoUgoiraRepository.metadata,
      frames: List.generate(12, (_) => Uint8List(0)),
      width: 160,
      height: 160,
    );
    showAppBottomSheet<void>(
      context: t.element(find.byType(Scaffold)),
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => DemoExportSheet(clip: clip),
    );
    await t.pumpAndSettle();
    await p.tap('demo-format-WebP');
    await p.tap('demo-format-MP4');
    await p.shot('export-final', ['demo-export-sheet']);
    await p.tap('demo-export-start', wait: false);
    await p.tap('demo-export-cancel');
    await p.tap('ugoira-confirm-cancel');
    await p.tap('demo-export-start', wait: false);
    await t.pump(const Duration(seconds: 2));
    await p.shot('space-final', ['demo-export-sheet']);
    await p.tap('demo-export-retry', wait: false);
    await t.pump(const Duration(seconds: 2));
    await p.tap('demo-export-album');
    await p.tap('demo-allow');
    await p.tap('demo-allow');
    expect(find.text('已模拟保存到相册'), findsOneWidget);
  });
}

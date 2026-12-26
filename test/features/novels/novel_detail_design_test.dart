import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_editor_controls.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_link_actions.dart';
import 'package:pixivo/features/novels/presentation/novel_bookmark_sheet.dart';

import '../../support/novel_detail_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<void> editor(WidgetTester t) => detailTap(t, 'novel-top-bookmark');
  Future<void> input(WidgetTester t, String text) async {
    await t.ensureVisible(detailKey('novel-bookmark-tags'));
    await t.enterText(detailKey('novel-bookmark-tags'), text);
  }

  testWidgets(
    'T1 caption expands in place and read preserves actual novel identity',
    (t) async {
      final f = await mountDetail(t);
      expect(f.remote.documentCalls, 0);
      final image = t.element(detailKey('novel-detail-cover'));
      expect(t.widget<Text>(detailKey('novel-caption')).maxLines, 2);
      await detailTap(t, 'novel-caption-toggle');
      expect(t.widget<Text>(detailKey('novel-caption')).maxLines, isNull);
      expect(
        identical(image, t.element(detailKey('novel-detail-cover'))),
        true,
      );
      await detailTap(t, 'novel-caption-toggle');
      expect(t.widget<Text>(detailKey('novel-caption')).maxLines, 2);
      expect(find.text('在读'), findsNothing);
      await detailTap(t, 'novel-read');
      expect(
        f.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/novels/810001/read',
      );
    },
  );
  testWidgets(
    'T1 detail network failure retries without creating reading records',
    (t) async {
      final repo = DetailRemote()
        ..detailError = const AppFailure(AppFailureKind.network);
      final f = await mountDetail(t, remote: repo);
      expect(find.text('小说详情加载失败'), findsOneWidget);
      expect(detailKey('novel-read'), findsNothing);
      repo.detailError = null;
      await detailTap(t, 'novel-detail-recovery');
      expect(detailKey('novel-read'), findsOneWidget);
      expect(repo.detailCalls, 2);
      expect(f.local.library.entries, isEmpty);
    },
  );
  for (final kind in [
    AppFailureKind.notFound,
    AppFailureKind.permissionDenied,
  ]) {
    testWidgets(
      'T1 unavailable ${kind.name} offers recommendations without retry',
      (t) async {
        final repo = DetailRemote()..detailError = AppFailure(kind);
        final f = await mountDetail(t, remote: repo);
        expect(find.text('当前账号无法查看此内容'), findsOneWidget);
        expect(f.images.loaded, isEmpty);
        await detailTap(t, 'novel-detail-recovery');
        expect(
          f.router.routerDelegate.currentConfiguration.last.matchedLocation,
          '/novels',
        );
        expect(repo.detailCalls, 1);
      },
    );
  }
  testWidgets(
    'T1 hidden detail does not construct cover or request related modules',
    (t) async {
      final f = await mountDetail(
        t,
        remote: DetailRemote()..detailValue = detailSample(visible: false),
      );
      expect(f.images.loaded, isEmpty);
      expect(f.remote.seriesCalls, 0);
      expect(f.remote.feedCalls, 0);
      expect(detailKey('novel-read'), findsNothing);
    },
  );
  testWidgets(
    'T1 missing optional metadata does not fabricate series or other works',
    (t) async {
      final f = await mountDetail(
        t,
        remote: DetailRemote()
          ..detailValue = Novel(id: '810001', title: '只有标题'),
      );
      expect(detailKey('novel-series'), findsNothing);
      expect(detailKey('novel-author-others'), findsNothing);
      expect(f.remote.feedCalls, 0);
      expect(f.remote.seriesCalls, 0);
      expect(find.textContaining('128'), findsNothing);
      expect(find.text('在读'), findsNothing);
    },
  );
  testWidgets(
    'T1 failed series module retries independently while detail stays readable',
    (t) async {
      final repo = DetailRemote()..failSeries = true;
      await mountDetail(t, remote: repo);
      expect(detailKey('novel-read'), findsOneWidget);
      repo.failSeries = false;
      await detailTap(t, 'novel-series-retry');
      expect(detailKey('novel-chapter-810002'), findsOneWidget);
      expect(repo.detailCalls, 1);
      expect(repo.seriesCalls, 2);
      await detailTap(t, 'novel-chapter-810002');
      expect(find.text('read:810002'), findsOneWidget);
    },
  );
  testWidgets(
    'T1 author module retry and all route retain author query and pagination',
    (t) async {
      final repo = DetailRemote()..failFeed = true;
      final f = await mountDetail(t, remote: repo);
      repo.failFeed = false;
      await detailTap(t, 'novel-others-retry');
      expect(
        repo.queries.every(
          (q) => q.kind == NovelFeedKind.artist && q.userId == '810100',
        ),
        true,
      );
      await detailTap(t, 'novel-author-others');
      expect(
        f.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/novels/810001/author',
      );
      expect(detailKey('novel-810001'), findsOneWidget);
      repo.failMore = true;
      final query = const NovelQuery(
        kind: NovelFeedKind.artist,
        userId: '810100',
      );
      await f.container.read(novelFeedProvider(query).notifier).loadMore();
      await settleImageWidgets(t);
      expect(detailKey('novel-810001'), findsOneWidget);
      repo.failMore = false;
      await f.container.read(novelFeedProvider(query).notifier).loadMore();
      await settleImageWidgets(t);
      expect(detailKey('novel-810005'), findsOneWidget);
      expect(f.container.read(novelFeedProvider(query)).items.length, 5);
    },
  );
  testWidgets('T1 masked series hides chapter count and actions', (t) async {
    await mountDetail(t, remote: DetailRemote()..maskedSeries = true);
    expect(detailKey('novel-chapter-810002'), findsNothing);
    expect(detailKey('novel-series-watch'), findsNothing);
    expect(find.textContaining('共 5'), findsNothing);
    expect(find.textContaining('所属系列 ·'), findsNothing);
    expect(detailKey('novel-read'), findsOneWidget);
  });
  for (final watching in [false, true]) {
    testWidgets('T1 series watching $watching label opens actual series', (
      t,
    ) async {
      final f = await mountDetail(
        t,
        remote: DetailRemote()..watching = watching,
      );
      expect(
        find.descendant(
          of: detailKey('novel-series-watch'),
          matching: find.text(watching ? '已追更' : '加入追更'),
        ),
        findsOneWidget,
      );
      await detailTap(t, 'novel-series-watch');
      expect(find.text('series:810200'), findsOneWidget);
      expect(f.remote.writes, 0);
    });
  }
  testWidgets(
    'T1 hidden author route hides source name and skips related fetch',
    (t) async {
      final f = await mountDetail(
        t,
        remote: DetailRemote()..detailValue = detailSample(visible: false),
      );
      f.router.go('/novels/810001/author');
      await settleImageWidgets(t);
      expect(find.textContaining('合成作者'), findsNothing);
      expect(f.remote.feedCalls, 0);
      expect(f.images.loaded, isEmpty);
    },
  );
  testWidgets('T1 author route gate change clears visible author metadata', (
    t,
  ) async {
    final f = await mountDetail(t);
    await detailTap(t, 'novel-author-others');
    expect(find.text('合成作者 · 小说'), findsOneWidget);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artist, value: '810100'),
        );
    await settleImageWidgets(t);
    expect(find.textContaining('合成作者'), findsNothing);
    expect(detailKey('novel-810001'), findsNothing);
  });
  testWidgets(
    'T1 shared author bookmark rechecks gate after read-only verification',
    (t) async {
      final remote = DetailRemote();
      remote.novels[1] = Novel(id: '810002', title: '待验证条目', tags: ['仅此条目']);
      final f = await mountDetail(t, remote: remote);
      await detailTap(t, 'novel-author-others');
      final gate = Completer<BookmarkDetail>();
      f.remote.bookmarkGate = gate;
      await t.tap(find.byTooltip('收藏').at(1));
      await t.pump();
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(kind: HiddenContentKind.tag, value: '仅此条目'),
          );
      gate.complete(BookmarkDetail(isBookmarked: false));
      await settleImageWidgets(t);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'T1 guest cancel preserves readable detail and login carries exact return path',
    (t) async {
      final f = await mountDetail(t, user: null);
      await detailTap(t, 'novel-bookmark');
      expect(detailKey('novel-login-dialog'), findsOneWidget);
      await detailTap(t, 'novel-login-cancel');
      expect(detailKey('novel-read'), findsOneWidget);
      expect(f.remote.writes, 0);
      await detailTap(t, 'novel-bookmark');
      await detailTap(t, 'novel-login-confirm');
      expect(
        f.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/login',
      );
      expect(find.text('login:/novels/810001'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets('T1 custom bookmark cancellation discards only draft', (t) async {
    final f = await mountDetail(t);
    await editor(t);
    await input(t, '奇幻 银月');
    await t.tap(find.text('私密'));
    await t.pump();
    await detailTap(t, 'novel-sheet-close');
    expect(f.remote.writes, 0);
    await editor(t);
    expect(find.byType(InputChip), findsNothing);
  });
  testWidgets(
    'T1 private bookmark commits exact deduplicated tags and updates detail',
    (t) async {
      final f = await mountDetail(t);
      await editor(t);
      await input(t, '奇幻 银月 奇幻');
      await t.tap(find.text('私密'));
      await t.pump();
      await detailTap(t, 'novel-bookmark-save');
      final detail = await f.remote.bookmarkDetail('810001');
      expect(detail.isBookmarked, true);
      expect(detail.visibility, BookmarkVisibility.private);
      expect(detail.tags.toSet(), {'奇幻', '银月'});
      expect(f.remote.writes, 1);
      expect(find.byType(NovelBookmarkSheet), findsNothing);
      expect(find.text('已私密收藏'), findsOneWidget);
    },
  );
  testWidgets('T1 failed bookmark retains scope and tags and retries once', (
    t,
  ) async {
    final repo = DetailRemote()..failWrite = true;
    await mountDetail(t, remote: repo);
    await editor(t);
    await input(t, '奇幻 银月');
    await t.tap(find.text('私密'));
    await t.pump();
    await detailTap(t, 'novel-bookmark-save');
    expect(find.text('保存失败，范围和标签已保留'), findsOneWidget);
    expect(find.byType(InputChip), findsNWidgets(2));
    expect(
      t
          .widget<BookmarkVisibilitySelector>(
            find.byType(BookmarkVisibilitySelector),
          )
          .selected,
      BookmarkVisibility.private,
    );
    repo.failWrite = false;
    await detailTap(t, 'novel-bookmark-retry');
    expect(repo.writes, 2);
    expect((await repo.bookmarkDetail('810001')).tags.toSet(), {'奇幻', '银月'});
  });
  testWidgets(
    'T1 uncertain save only verifies and closes matching draft without another write',
    (t) async {
      final repo = DetailRemote()..confirmAfterWrite = true;
      await mountDetail(t, remote: repo);
      await editor(t);
      await input(t, '奇幻');
      await detailTap(t, 'novel-bookmark-save');
      expect(detailKey('novel-bookmark-save'), findsNothing);
      expect(detailKey('novel-bookmark-verify'), findsOneWidget);
      expect(repo.writes, 1);
      repo.failConfirm = false;
      repo.confirmAfterWrite = false;
      await detailTap(t, 'novel-bookmark-verify');
      expect(repo.writes, 1);
      expect(find.byType(NovelBookmarkSheet), findsNothing);
      expect(find.text('已公开收藏'), findsNothing);
    },
  );
  testWidgets('T1 over ten tags stays editable without a write', (t) async {
    final f = await mountDetail(t);
    await editor(t);
    await input(t, List.generate(11, (i) => 'tag$i').join(' '));
    await detailTap(t, 'novel-bookmark-save');
    expect(f.remote.writes, 0);
    expect(find.byType(NovelBookmarkSheet), findsOneWidget);
    expect(
      t.widget<TextField>(detailKey('novel-bookmark-tags')).controller!.text,
      contains('tag10'),
    );
  });
  testWidgets(
    'T1 confirmed bookmark retries failed local preference without resubmission',
    (t) async {
      final prefs = DetailPreferenceStore()..fail = true;
      final f = await mountDetail(t, preferences: prefs);
      await editor(t);
      await input(t, '奇幻');
      await detailTap(t, 'novel-bookmark-save');
      expect(f.remote.writes, 1);
      expect(find.byType(NovelBookmarkSheet), findsOneWidget);
      prefs.fail = false;
      await detailTap(t, 'novel-bookmark-retry');
      expect(f.remote.writes, 1);
      expect(prefs.writes, 2);
      expect(find.byType(NovelBookmarkSheet), findsNothing);
    },
  );
  for (final kind in ['account', 'user', 'repository', 'preferences']) {
    testWidgets('T1 $kind replacement closes draft and ignores late save', (
      t,
    ) async {
      final repo = DetailRemote();
      final f = await mountDetail(t, remote: repo);
      await editor(t);
      repo.writeGate = Completer<void>();
      await t.tap(detailKey('novel-bookmark-save'));
      await t.pump();
      f.change(kind);
      await t.pump();
      await t.pumpAndSettle();
      expect(find.byType(NovelBookmarkSheet), findsNothing);
      repo.writeGate!.complete();
      await settleImageWidgets(t);
      expect(find.text('已公开收藏'), findsNothing);
      expect(f.preferences.writes, 0);
    });
  }
  testWidgets('T1 content gate change closes bookmark before stale write', (
    t,
  ) async {
    final f = await mountDetail(t);
    await editor(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artist, value: '810100'),
        );
    await settleImageWidgets(t);
    expect(find.byType(NovelBookmarkSheet), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'T1 share dismissal is quiet and failure permits explicit retry',
    (t) async {
      final f = await mountDetail(t);
      await detailTap(t, 'novel-share');
      expect(f.links.shares, 1);
      expect(detailKey('novel-detail-notice'), findsNothing);
      f.links.fail = true;
      await detailTap(t, 'novel-share');
      expect(find.text('操作未完成，请重试'), findsOneWidget);
      f.links.fail = false;
      await detailTap(t, 'novel-share');
      expect(f.links.shares, 3);
    },
  );
  testWidgets(
    'T1 stale share response cannot report into replacement adapter',
    (t) async {
      final links = DetailLinks()..gate = Completer<NovelShareOutcome>();
      final f = await mountDetail(t, links: links);
      await t.tap(detailKey('novel-share'));
      await t.pump();
      f.change('links');
      await t.pump();
      links.gate!.complete(NovelShareOutcome.unavailable);
      await settleImageWidgets(t);
      expect(find.text('操作未完成，请重试'), findsNothing);
      await detailTap(t, 'novel-share');
      expect(f.links.shares, 1);
    },
  );
  testWidgets('T1 more copy and official actions use current novel only', (
    t,
  ) async {
    final f = await mountDetail(t);
    await detailTap(t, 'novel-more');
    await t.tap(find.text('复制链接'));
    await settleImageWidgets(t);
    expect(f.links.copies, 1);
    expect(f.links.lastId, '810001');
    await detailTap(t, 'novel-more');
    await t.tap(find.text('在浏览器打开'));
    await settleImageWidgets(t);
    expect(f.links.opens, 1);
    expect(f.links.lastId, '810001');
  });
  testWidgets('T1 large text and keyboard keep save and close reachable', (
    t,
  ) async {
    final f = await mountDetail(
      t,
      size: const Size(320, 640),
      scale: 2,
      keyboard: 180,
    );
    await editor(t);
    expect(t.takeException(), isNull);
    await input(t, '奇幻');
    await detailTap(t, 'novel-bookmark-save');
    expect(f.remote.writes, 1);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'T1 user replacement cancels late detail and drops earlier author data',
    (t) async {
      final repo = DetailRemote()..detailGate = Completer<Novel>();
      final f = await mountDetail(t, remote: repo);
      final gate = repo.detailGate!, cancel = repo.lastCancellation;
      repo.detailGate = null;
      repo.detailValue = detailSample(title: '新范围');
      f.change('user');
      await settleImageWidgets(t);
      expect(cancel!.isCancelled, true);
      gate.complete(detailSample(title: '过期内容'));
      await settleImageWidgets(t);
      expect(find.text('过期内容'), findsNothing);
      expect(find.text('新范围'), findsOneWidget);
    },
  );
}

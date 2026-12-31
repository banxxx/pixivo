import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/novels/application/novel_favorites_providers.dart';
import 'package:pixivo/features/novels/application/novel_tag_job.dart';

import '../../support/image_loading.dart';
import '../../support/novel_detail_fakes.dart';
import '../../support/novel_favorites_fakes.dart';
import '../../support/novel_tags_fakes.dart';

void main() {
  testWidgets(
    'W2 finish known failures returns to manager and permits new creation',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.failedIds.add('810001');
      await tagDraft(t, ids: ['810001']);
      await tagSubmit(t);
      await favoriteTap(t, 'nt-dismiss-known');
      await favoriteTap(t, 'nt-add');
      expect(nf('nt-name'), findsOneWidget);
      expect(f.remote.writes, 1);
    },
  );
  testWidgets('W2 range and exact encoded tag route use current scope', (
    t,
  ) async {
    final f = TagFixture();
    f.remote.tags = [const BookmarkTag(name: '合成 & /?')];
    await mountTags(t, fixture: f);
    await favoriteTap(t, 'nt-range-private');
    expect((f.remote as TagRemote).tagRanges.last, BookmarkVisibility.private);
    await favoriteTap(t, 'nt-tag-合成 & /?');
    expect(f.remote.queries.last.visibility, BookmarkVisibility.private);
    expect(f.remote.queries.last.tag, '合成 & /?');
  });
  testWidgets(
    'W2 W1 tag-sheet manager entry preserves private range and closes sheet',
    (t) async {
      final f = TagFixture()..start = '/novels/bookmarks';
      f.remote.privateRows();
      await mountTags(t, fixture: f, visibility: BookmarkVisibility.private);
      await favoriteTap(t, 'nf-tag');
      await favoriteTap(t, 'nf-manage-tags');
      expect(nf('nt-search'), findsOneWidget);
      expect(nf('nf-tag-sheet'), findsNothing);
      expect(
        f
            .router
            .routeInformationProvider
            .value
            .uri
            .queryParameters['visibility'],
        'private',
      );
    },
  );
  testWidgets(
    'W2 local search retains manual next page and stops a looping cursor',
    (t) async {
      final f = TagFixture();
      f.remote.tagNext = const FavoriteCursor();
      f.remote.tagLaterNext = f.remote.tagNext;
      f.remote.laterTags = [
        const BookmarkTag(name: '合成', count: 3),
        const BookmarkTag(name: '下一页', count: 1),
      ];
      await mountTags(t, fixture: f);
      await t.enterText(nf('nt-search'), '下一');
      await t.pumpAndSettle();
      expect(f.remote.tagCursors.length, 1);
      expect(find.text('没有匹配的标签'), findsOneWidget);
      await favoriteTap(t, 'nt-more');
      expect(nf('nt-tag-下一页'), findsOneWidget);
      expect(nf('nt-more'), findsNothing);
      expect(f.remote.tagCursors.length, 2);
      await favoriteTap(t, 'nt-clear');
      expect(nf('nt-tag-合成'), findsOneWidget);
    },
  );
  testWidgets(
    'W2 unknown tag count is not zero and empty first page may continue',
    (t) async {
      final f = TagFixture();
      f.remote.tags = [];
      f.remote.tagNext = const FavoriteCursor();
      f.remote.laterTags = [const BookmarkTag(name: '未知')];
      await mountTags(t, fixture: f);
      await favoriteTap(t, 'nt-more');
      expect(nf('nt-tag-未知'), findsOneWidget);
      expect(find.textContaining('0 个收藏'), findsNothing);
    },
  );
  testWidgets(
    'W2 failed tag page retries and denied refresh clears old tag metadata',
    (t) async {
      final f = TagFixture();
      f.remote.tagError = const AppFailure(AppFailureKind.network);
      await mountTags(t, fixture: f);
      expect(nf('nt-tag-合成'), findsNothing);
      f.remote.tagError = null;
      await favoriteTap(t, 'nf-status-action');
      expect(nf('nt-tag-合成'), findsOneWidget);
      f.remote.tagError = const AppFailure(AppFailureKind.permissionDenied);
      await f.container
          .read(novelFavoriteTagsProvider(BookmarkVisibility.public).notifier)
          .refresh();
      await settleImageWidgets(t);
      expect(nf('nt-tag-合成'), findsNothing);
    },
  );
  testWidgets('W2 tag timeout cancels request and ignores late list', (
    t,
  ) async {
    final f = TagFixture();
    f.remote.tagGate = Completer<PageResult<BookmarkTag>>();
    await mountTags(t, fixture: f);
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(f.remote.tagSignals.last!.isCancelled, true);
    f.remote.tagGate!.complete(
      PageResult(items: [const BookmarkTag(name: '迟到')]),
    );
    await settleImageWidgets(t);
    expect(nf('nt-tag-迟到'), findsNothing);
    f.remote.tagGate = null;
    await favoriteTap(t, 'nf-status-action');
    expect(nf('nt-tag-合成'), findsOneWidget);
  });
  testWidgets(
    'W2 global actions remain disabled and menu closes without writes',
    (t) async {
      final f = await mountTags(t);
      await t.longPress(nf('nt-tag-合成'));
      await t.pumpAndSettle();
      expect(t.widget<ListTile>(nf('nt-rename')).enabled, false);
      expect(t.widget<ListTile>(nf('nt-delete')).enabled, false);
      expect(find.textContaining('当前连接不支持全局'), findsOneWidget);
      await favoriteTap(t, 'nt-menu-close');
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'W2 name and selection errors precede preflight and cancel retains draft',
    (t) async {
      final f = await mountTags(t, create: true);
      await favoriteTap(t, 'nt-save');
      expect(find.textContaining('标签名称不能为空'), findsOneWidget);
      await t.enterText(nf('nt-name'), '有 空格');
      await favoriteTap(t, 'nt-save');
      expect(find.text('单个标签不能包含空白字符。'), findsOneWidget);
      await t.enterText(nf('nt-name'), '新标签');
      await favoriteTap(t, 'nt-save');
      expect(find.text('请至少选择 1 篇已收藏小说。'), findsOneWidget);
      expect(f.remote.readIds, isEmpty);
      await favoriteTap(t, 'nf-row-810001');
      await favoriteTap(t, 'nt-save');
      await favoriteTap(t, 'nt-confirm-cancel');
      expect(find.text('新标签'), findsOneWidget);
      expect(t.widget<Checkbox>(nf('nf-check-810001')).value, true);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'W2 same-name confirmation is idempotent and reports actual completed count',
    (t) async {
      final f = await mountTags(t, create: true);
      await tagDraft(t, name: '合成', ids: ['810001']);
      await favoriteTap(t, 'nt-save');
      expect(find.text('已存在同名标签'), findsOneWidget);
      await favoriteTap(t, 'nt-confirm');
      expect(nf('nt-job-result'), findsOneWidget);
      expect(find.text('已为 1 篇小说确认标签。'), findsOneWidget);
      expect(f.remote.writes, 0);
      await favoriteTap(t, 'nt-job-done');
      expect(nf('nt-success'), findsOneWidget);
    },
  );
  testWidgets(
    'W2 successful creation refreshes real tags and does not fabricate counts',
    (t) async {
      final f = TagFixture();
      (f.remote as TagRemote).dynamicTags = true;
      await mountTags(t, fixture: f, create: true);
      await tagDraft(t);
      await tagSubmit(t);
      await favoriteTap(t, 'nt-job-done');
      expect(nf('nt-tag-新标签'), findsOneWidget);
      expect(
        f.container
            .read(novelFavoriteTagsProvider(BookmarkVisibility.public))
            .items
            .singleWhere((tag) => tag.name == '新标签')
            .count,
        2,
      );
    },
  );
  testWidgets(
    'W2 full item exclusion updates selection and writes only eligible novel',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.details['810001'] = BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.public,
        tags: [for (var i = 0; i < 10; i++) 't$i'],
      );
      await tagDraft(t);
      await favoriteTap(t, 'nt-save');
      expect(nf('nt-limit-dialog'), findsOneWidget);
      await favoriteTap(t, 'nt-confirm');
      expect(nf('nt-confirm-dialog'), findsOneWidget);
      await favoriteTap(t, 'nt-confirm');
      expect(f.remote.writeIds, ['810002']);
    },
  );
  testWidgets(
    'W2 pending result survives navigation and add reopens verification',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.confirmAfterWrite = true;
      await tagDraft(t, ids: ['810001']);
      await tagSubmit(t);
      expect(f.container.read(novelTagJobProvider).uncertain, true);
      await favoriteTap(t, 'nt-job-done');
      expect(nf('nt-pending'), findsOneWidget);
      await favoriteTap(t, 'nt-add');
      expect(nf('nt-job-retry'), findsOneWidget);
      f.remote.confirmAfterWrite = false;
      await favoriteTap(t, 'nt-job-retry');
      expect(f.remote.writes, 1);
    },
  );
  testWidgets('W2 scope replacement dismisses confirmation and clears draft', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    await tagDraft(t);
    await favoriteTap(t, 'nt-save');
    f.change('user');
    await settleImageWidgets(t);
    expect(nf('nt-confirm-dialog'), findsNothing);
    expect(find.text('新标签'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets('W2 gate change closes confirmation and prevents write', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    await tagDraft(t);
    await favoriteTap(t, 'nt-save');
    f.container.invalidate(contentControlsProvider);
    await t.pump();
    await settleImageWidgets(t);
    expect(nf('nt-confirm-dialog'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'W2 hidden candidates reveal no metadata or image and cannot be selected',
    (t) async {
      final f = TagFixture();
      f.remote.rows = [detailSample(visible: false)];
      await mountTags(t, fixture: f, create: true);
      expect(find.text('银月纪事'), findsNothing);
      expect(f.images.loaded, isEmpty);
      expect(t.widget<Checkbox>(nf('nf-check-810001')).onChanged, isNull);
    },
  );
  for (final create in [false, true]) {
    testWidgets(
      'W2 guest $create preserves login return and performs no source reads',
      (t) async {
        final f = await mountTags(
          t,
          fixture: TagFixture()..user = null,
          create: create,
          visibility: BookmarkVisibility.private,
        );
        await favoriteTap(t, 'nf-status-action');
        expect(
          find.textContaining(
            'login:/novels/bookmarks/tags${create ? '/new' : ''}?visibility=private',
          ),
          findsOneWidget,
        );
        expect(f.remote.queries, isEmpty);
        expect(f.remote.tagCursors, isEmpty);
        expect(f.remote.writes, 0);
      },
    );
  }
  testWidgets(
    'W2 large dark manager create confirmation and result stay usable',
    (t) async {
      final f = await mountTags(t, large: true, dark: true);
      await t.longPress(nf('nt-tag-合成'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await favoriteTap(t, 'nt-menu-close');
      await favoriteTap(t, 'nt-add');
      await tagDraft(t, ids: ['810001']);
      await favoriteTap(t, 'nt-save');
      expect(t.takeException(), isNull);
      await favoriteTap(t, 'nt-confirm');
      expect(t.takeException(), isNull);
      expect(f.remote.writes, 1);
    },
  );
  testWidgets(
    'W2 empty manager can add and candidate pagination stays manual',
    (t) async {
      final f = TagFixture();
      f.remote.tags = [];
      f.remote.rows = [];
      f.remote.next = const FavoriteCursor();
      await mountTags(t, fixture: f);
      await favoriteTap(t, 'nt-add');
      expect(find.text('当前范围没有已收藏小说'), findsNothing);
      expect(find.text('本页没有可显示的收藏，可以继续加载下一页。'), findsOneWidget);
      expect(f.remote.queries.length, 1);
      await favoriteTap(t, 'nt-pick-more');
      expect(nf('nf-row-810004'), findsOneWidget);
    },
  );
}

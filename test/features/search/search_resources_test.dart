import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../../support/image_loading.dart';
import '../../support/search_fakes.dart';
import '../../support/rankings_fakes.dart' show rankingsScopeProvider;
import 'search_design_test.dart' show mount, tap, k;

void main() {
  for (final large in [false, true]) {
    testWidgets(
      'F1 keeps the check and disabled status in one column (large: $large)',
      (t) async {
        await mount(t, word: '夜景', large: large);
        await tap(t, 'search-sort');
        final menu = t.getRect(k('search-sort-menu'));
        if (!large) expect(menu, const Rect.fromLTWH(228, 180, 146, 170));
        final rows = [
          for (final name in ['combined', 'latest', 'oldest', 'popular'])
            k('search-sort-$name'),
        ];
        final height = t.getSize(rows.first).height;
        for (final row in rows) {
          expect(t.getSize(row).height, height);
        }
        final check = find.descendant(
          of: rows[1],
          matching: find.byWidgetPredicate(
            (w) => w is AppGlyphIcon && w.glyph == AppGlyph.check,
          ),
        );
        for (final row in [rows.first, rows.last]) {
          final status = find.descendant(of: row, matching: find.text('暂不可用'));
          expect(t.getCenter(status).dy, closeTo(t.getCenter(row).dy, 1));
          expect(t.getTopRight(status).dx, closeTo(t.getTopRight(check).dx, 1));
        }
      },
    );
  }

  testWidgets(
    'snapshot projection keeps provenance and does not claim exhaustive no-results',
    (t) async {
      final f = SearchFixture();
      f.artworks.onSearch = (q, c, s) async => PageResult(
        items: [searchDetail(0).artwork],
        snapshotSavedAt: DateTime.utc(2026, 12, 1),
      );
      await mount(t, fixture: f, word: '夜景');
      await tap(t, 'search-kind-manga');
      expect(find.text('正在显示本地快照'), findsOneWidget);
      expect(find.text('已加载结果中暂无匹配'), findsNWidgets(2));
      expect(find.text('没有结果'), findsNothing);
      expect(find.text('继续加载'), findsNothing);
      expect(find.text('当前快照中暂无匹配。可以刷新获取新结果，或调整关键词与筛选条件。'), findsOneWidget);
    },
  );
  testWidgets(
    'unknown novel statistics stay absent and long metadata stays bounded',
    (t) async {
      final f = SearchFixture();
      f.novels.onFetch = (q, c, s) async => PageResult(
        items: [
          Novel(
            id: 'unknown',
            title: '很长的合成标题' * 10,
            author: const Artist(),
            tags: ['很长的合成标签' * 10],
          ),
        ],
      );
      await mount(t, fixture: f, word: '夜景', large: true);
      await tap(t, 'search-kind-novels');
      expect(find.text('字数未知'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.text('0 字'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'sort popup keeps unsupported choices disabled and preserves filters',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-target-SearchTarget.titleAndCaption');
      await tap(t, 'search-filter-period-SearchPeriod.week');
      await tap(t, 'search-filter-apply');
      final count = f.artworks.searches.length;
      await tap(t, 'search-sort');
      expect(k('search-filter-sheet'), findsNothing);
      expect(t.widget<InkWell>(k('search-sort-combined')).onTap, isNull);
      expect(t.widget<InkWell>(k('search-sort-popular')).onTap, isNull);
      await t.tap(k('search-sort-combined'));
      await t.pump();
      expect(k('search-sort-menu'), findsOneWidget);
      expect(f.artworks.searches.length, count);
      await tap(t, 'search-sort-oldest');
      expect(k('search-sort-menu'), findsNothing);
      final q = f.artworks.searches.last.$1;
      expect(q.sort, SearchSort.dateAscending);
      expect(q.target, SearchTarget.titleAndCaption);
      expect(q.startDate, '2026-12-01');
      expect(q.endDate, '2026-12-07');
      expect(q.word, '夜景');
    },
  );
  testWidgets('dismissing sort does not issue a query', (t) async {
    final f = await mount(t, word: '夜景');
    await tap(t, 'search-sort');
    await t.tapAt(const Offset(10, 400));
    await settleImageWidgets(t);
    expect(k('search-sort-menu'), findsNothing);
    expect(f.artworks.searches, hasLength(1));
  });
  testWidgets('sort popup closes on account and repository invalidation', (
    t,
  ) async {
    final f = await mount(t, word: '夜景');
    await tap(t, 'search-sort');
    f.replaceArtworks(SearchArtworks());
    await settleImageWidgets(t);
    expect(k('search-sort-menu'), findsNothing);
    await tap(t, 'search-sort');
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(t);
    expect(k('search-sort-menu'), findsNothing);
    expect(t.widget<TextField>(k('search-input')).controller!.text, isEmpty);
  });
  testWidgets('empty view resets all filters for the same word', (t) async {
    final f = SearchFixture();
    f.artworks.onSearch = (q, c, s) async => PageResult(items: []);
    await mount(t, fixture: f, word: '合成空结果');
    await tap(t, 'search-filter');
    await tap(t, 'search-filter-target-SearchTarget.titleAndCaption');
    await tap(t, 'search-filter-period-SearchPeriod.week');
    await tap(t, 'search-filter-apply');
    expect(find.text('筛选 2'), findsOneWidget);
    expect(k('search-related-artists'), findsNothing);
    await tap(t, 'search-empty-reset');
    final q = f.artworks.searches.last.$1;
    expect(q.word, '合成空结果');
    expect(q.target, SearchTarget.partialMatchForTags);
    expect(q.startDate, isNull);
    expect(q.sort, SearchSort.dateDescending);
    expect(k('search-empty-reset'), findsNothing);
    await tap(t, 'search-empty-edit');
    final field = t.widget<TextField>(k('search-input'));
    expect(field.focusNode!.hasFocus, isTrue);
    expect(
      field.controller!.selection,
      const TextSelection(baseOffset: 0, extentOffset: 5),
    );
  });
  testWidgets(
    'empty suggestions retry independently then issue an exact tag query',
    (t) async {
      final f = SearchFixture();
      f.tags.fail = true;
      f.artworks.onSearch = (q, c, s) async => PageResult(items: []);
      await mount(t, fixture: f, word: '合成空结果');
      expect(k('search-empty'), findsOneWidget);
      f.tags.fail = false;
      await tap(t, 'search-empty-tags-retry');
      expect(f.artworks.searches, hasLength(1));
      await tap(t, 'search-empty-tag-夜景');
      expect(f.artworks.searches.last.$1.word, '夜景');
      expect(
        f.artworks.searches.last.$1.target,
        SearchTarget.exactMatchForTags,
      );
    },
  );
  testWidgets('request failure is not shown as no results', (t) async {
    final f = SearchFixture();
    f.artworks.onSearch = (q, c, s) async =>
        throw const AppFailure(AppFailureKind.network);
    await mount(t, fixture: f, word: '夜景');
    expect(k('search-empty'), findsNothing);
    expect(find.text('没有结果'), findsNothing);
    expect(find.text('重试'), findsOneWidget);
  });
  testWidgets('novel sort and target are independent from artwork filters', (
    t,
  ) async {
    final f = await mount(t, word: '夜景');
    await tap(t, 'search-filter');
    await tap(t, 'search-filter-period-SearchPeriod.week');
    await tap(t, 'search-filter-apply');
    await tap(t, 'search-kind-novels');
    expect(find.text('「夜景」的相关小说'), findsOneWidget);
    await tap(t, 'search-sort');
    await tap(t, 'search-sort-oldest');
    await tap(t, 'search-novel-filter');
    await tap(t, 'search-novel-target-text');
    await tap(t, 'nd-filter-apply');
    expect(f.novels.queries.last.oldestFirst, isTrue);
    expect(f.novels.queries.last.target, NovelSearchTarget.text);
    expect(f.novels.queries.last.date, isNull);
    await tap(t, 'search-kind-artworks');
    expect(f.artworks.searches.last.$1.startDate, '2026-12-01');
    expect(f.artworks.searches.last.$1.sort, SearchSort.dateDescending);
  });
  testWidgets(
    'novel options cancel and disappear when repository is replaced',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-kind-novels');
      await tap(t, 'search-novel-filter');
      await t.tap(find.text('取消'));
      await settleImageWidgets(t);
      expect(f.novels.queries, hasLength(1));
      await tap(t, 'search-novel-filter');
      final next = SearchNovels();
      f.replaceNovels(next);
      await settleImageWidgets(t);
      expect(k('search-novel-target-sheet'), findsNothing);
      expect(next.queries.last.target, NovelSearchTarget.partialMatchForTags);
      await tap(t, 'search-sort');
      f.replaceNovels(SearchNovels());
      await settleImageWidgets(t);
      expect(k('search-sort-menu'), findsNothing);
    },
  );
  testWidgets('novel bookmark remains shared through detail and return', (
    t,
  ) async {
    final f = await mount(
      t,
      word: '夜景',
      fixture: SearchFixture(userId: 'synthetic-user'),
    );
    await tap(t, 'search-kind-novels');
    await tap(t, 'search-novel-bookmark-810001');
    final p = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: '810001',
    ));
    expect(f.container.read(p).value, isTrue);
    expect(f.novels.writes, 1);
    await tap(t, 'novel-810001');
    expect(
      find.descendant(of: k('novel-bookmark'), matching: find.text('已收藏')),
      findsOneWidget,
    );
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(f.container.read(p).value, isTrue);
    expect(k('search-novel-bookmark-810001'), findsOneWidget);
  });
  testWidgets('novel failed verification retries without a duplicate write', (
    t,
  ) async {
    final f = await mount(
      t,
      word: '夜景',
      fixture: SearchFixture(userId: 'synthetic-user'),
    );
    await tap(t, 'search-kind-novels');
    f.novels.failConfirm = true;
    await tap(t, 'search-novel-bookmark-810001');
    expect(f.novels.writes, 0);
    expect(find.text('加载失败，请检查网络后重试'), findsWidgets);
    f.novels.failConfirm = false;
    await tap(t, 'search-novel-bookmark-810001');
    expect(f.novels.writes, 0);
    await tap(t, 'search-novel-bookmark-810001');
    expect(f.novels.writes, 1);
  });
  testWidgets('novel gate hides cover title and tags before rendering', (
    t,
  ) async {
    final f = SearchFixture();
    f.controls.value = LocalContentControls(
      rules: [HiddenContentRule(kind: HiddenContentKind.tag, value: '保密合成标签')],
    );
    f.novels.onFetch = (q, c, s) async => PageResult(
      items: [
        Novel(
          id: 'gated',
          title: '不应显示的合成标题',
          author: const Artist(name: '合成作者'),
          tags: ['保密合成标签'],
          cover: Uri.parse('asset:///assets/demo/night.webp'),
        ),
      ],
    );
    await mount(t, fixture: f, word: '夜景');
    await tap(t, 'search-kind-novels');
    expect(find.text('不应显示的合成标题'), findsNothing);
    expect(find.text('保密合成标签'), findsNothing);
    expect(
      find.descendant(
        of: k('search-novel-row-gated'),
        matching: find.byType(AppImage),
      ),
      findsNothing,
    );
    expect(k('search-novel-bookmark-gated'), findsNothing);
  });
  testWidgets(
    'novel empty page keeps manual continuation and failed-page retry',
    (t) async {
      final f = SearchFixture();
      var fail = true;
      f.novels.onFetch = (q, c, s) async {
        if (c == null) {
          return PageResult(items: [], nextCursor: const SearchCursor(2));
        }
        if (fail) throw const AppFailure(AppFailureKind.network);
        return PageResult(items: f.novels.demo.samples.take(1).toList());
      };
      await mount(t, fixture: f, word: '夜景');
      await tap(t, 'search-kind-novels');
      expect(find.text('已加载结果中暂无匹配'), findsOneWidget);
      expect(f.novels.calls, hasLength(1));
      await t.ensureVisible(find.text('加载更多小说'));
      await t.tap(find.text('加载更多小说'));
      await settleImageWidgets(t);
      expect(f.novels.calls, hasLength(2));
      fail = false;
      expect(find.text('重试加载更多'), findsOneWidget);
      await tap(t, 'nf-more');
      await settleImageWidgets(t);
      expect(k('novel-810001'), findsOneWidget);
      expect((f.novels.calls.last.$2 as SearchCursor).page, 2);
    },
  );
  testWidgets('late novel response cannot restore old account results', (
    t,
  ) async {
    final f = await mount(t, word: '夜景');
    final pending = Completer<PageResult<Novel>>();
    f.novels.onFetch = (q, c, s) => pending.future;
    await t.tap(k('search-kind-novels'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    final request = f.novels.calls.single;
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(t);
    pending.complete(PageResult(items: f.novels.demo.samples));
    await settleImageWidgets(t);
    expect(request.$3!.isCancelled, isTrue);
    expect(k('novel-810001'), findsNothing);
    expect(t.widget<TextField>(k('search-input')).controller!.text, isEmpty);
  });
  testWidgets(
    'user result follows privately then removes through shared state',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-kind-artists');
      const id = 'synthetic-search-author-0';
      expect(k('search-user-$id'), findsOneWidget);
      await tap(t, 'artist-follow-$id');
      await t.tap(find.text('私密关注'));
      await settleImageWidgets(t);
      expect(f.container.read(artistFollowProvider(id)).isFollowed, isTrue);
      expect(
        f.container.read(artistFollowProvider(id)).visibility,
        BookmarkVisibility.private,
      );
      await tap(t, 'artist-follow-$id');
      await t.tap(find.text('取消关注'));
      await settleImageWidgets(t);
      expect(f.container.read(artistFollowProvider(id)).isFollowed, isFalse);
      expect(k('search-sort'), findsNothing);
    },
  );
  testWidgets('user empty pagination and errors keep other resources usable', (
    t,
  ) async {
    final f = SearchFixture();
    var fail = true;
    f.artists.onFetch = (q, c, s) async {
      if (c == null) {
        return PageResult(items: [], nextCursor: const SearchCursor(2));
      }
      if (fail) throw const AppFailure(AppFailureKind.network);
      return PageResult(
        items: [
          ArtistPreview(
            artist: const Artist(
              id: 'synthetic-user',
              name: '合成用户',
              isFollowed: false,
            ),
          ),
        ],
      );
    };
    await mount(t, fixture: f, word: '夜景');
    await tap(t, 'search-kind-artists');
    expect(find.text('已加载结果中暂无匹配'), findsOneWidget);
    await t.ensureVisible(find.text('继续加载'));
    await t.tap(find.text('继续加载'));
    await settleImageWidgets(t);
    fail = false;
    await t.ensureVisible(find.text('重试'));
    await t.tap(find.text('重试'));
    await settleImageWidgets(t);
    expect(k('search-user-synthetic-user'), findsOneWidget);
    expect(find.text('0 作品'), findsNothing);
    await tap(t, 'search-kind-artworks');
    expect(k('artwork-open-synthetic-search-0'), findsOneWidget);
  });
  testWidgets(
    'dark narrow large text keeps sort novel user and empty actions reachable',
    (t) async {
      final f = SearchFixture();
      f.preferences.value = const AppPreferences(
        appearance: AppAppearance.dark,
      );
      await mount(t, fixture: f, word: '夜景', large: true);
      await tap(t, 'search-sort');
      await tap(t, 'search-sort-oldest');
      await tap(t, 'search-kind-novels');
      expect(t.takeException(), isNull);
      await tap(t, 'search-novel-filter');
      await tap(t, 'search-novel-target-keyword');
      await tap(t, 'nd-filter-apply');
      await tap(t, 'search-kind-artists');
      expect(t.takeException(), isNull);
      f.artworks.onSearch = (q, c, s) async => PageResult(items: []);
      await t.enterText(k('search-input'), '合成空结果');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await settleImageWidgets(t);
      await tap(t, 'search-kind-artworks');
      await tap(t, 'search-empty-edit');
      t.view.viewInsets = const FakeViewPadding(bottom: 220);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(
        t.widget<TextField>(k('search-input')).focusNode!.hasFocus,
        isTrue,
      );
    },
  );
}

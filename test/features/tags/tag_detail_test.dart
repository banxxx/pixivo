import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/tags/domain/tag_actions.dart';

import '../../support/image_loading.dart';
import '../../support/content_fakes.dart';
import '../../support/search_fakes.dart';
import '../../support/rankings_fakes.dart' show rankingsScopeProvider;

class MemoryTagActions implements TagActions {
  final copied = <String>[], opened = <String>[], shared = <String>[];
  TagShareOrigin? origin;
  TagShareOutcome outcome = TagShareOutcome.shared;
  Future<TagShareOutcome> Function()? onShare;
  bool openResult = true, failCopy = false;
  @override
  Future<TagShareOutcome> share(
    String tag, {
    required TagShareOrigin origin,
  }) async {
    shared.add(tag);
    this.origin = origin;
    return onShare == null ? outcome : onShare!();
  }

  @override
  Future<void> copyLink(String tag) async {
    if (failCopy) throw StateError('synthetic');
    copied.add(tag);
  }

  @override
  Future<bool> open(String tag) async {
    opened.add(tag);
    return openResult;
  }
}

Finder k(String key) => find.byKey(ValueKey(key));
Future<void> tap(WidgetTester t, String key) async {
  await t.ensureVisible(k(key));
  await t.pumpAndSettle();
  await t.tap(k(key));
  await settleImageWidgets(t);
}

Future<SearchFixture> mount(
  WidgetTester t, {
  SearchFixture? fixture,
  String tag = '夜景',
  bool large = false,
}) async {
  final f =
      fixture ??
      SearchFixture(userId: 'synthetic-user', tagActions: MemoryTagActions());
  t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
  t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
  t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(f.dispose);
  await t.pumpWidget(f.app());
  await settleImageWidgets(t);
  f.go(tagDetailLocation(tag));
  await settleImageWidgets(t);
  return f;
}

void main() {
  testWidgets(
    'tag route keeps raw text and exact query; grid/list retains source',
    (t) async {
      final f = await mount(t, tag: 'a & b/#');
      expect(f.artworks.searches.last.$1.word, 'a & b/#');
      expect(
        f.artworks.searches.last.$1.target,
        SearchTarget.exactMatchForTags,
      );
      expect(f.artworks.searches.last.$1.sort, SearchSort.dateDescending);
      expect(find.text('#a & b/#'), findsOneWidget);
      expect(find.text('热门作品'), findsNothing);
      final calls = f.artworks.searches.length;
      await tap(t, 'tag-view-toggle');
      expect(k('tag-row-synthetic-search-0'), findsOneWidget);
      await tap(t, 'tag-kind-manga');
      expect(k('tag-row-synthetic-search-1'), findsOneWidget);
      expect(k('tag-row-synthetic-search-0'), findsNothing);
      await tap(t, 'tag-kind-artworks');
      expect(f.artworks.searches.length, calls);
    },
  );
  testWidgets('novels use exact tags; users explicitly use keyword search', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'tag-kind-novels');
    expect(f.novels.queries.last.target, NovelSearchTarget.exactMatchForTags);
    expect(f.novels.queries.last.word, '夜景');
    expect(t.widget<IconButton>(k('tag-view-toggle')).onPressed, isNull);
    await tap(t, 'tag-kind-artists');
    expect((f.artists.queries.last as SearchArtistsQuery).word, '夜景');
    expect(find.text('按此关键词搜索用户；不代表该标签的创作者列表。'), findsOneWidget);
  });
  testWidgets(
    'empty local projection keeps cursor and needs explicit continuation',
    (t) async {
      final f = SearchFixture();
      f.artworks.onSearch = (q, c, s) async => c == null
          ? PageResult(
              items: [searchDetail(0).artwork],
              nextCursor: const SearchCursor(1),
            )
          : PageResult(
              items: [searchDetail(1, kind: ArtworkKind.manga).artwork],
            );
      await mount(t, fixture: f);
      await tap(t, 'tag-kind-manga');
      expect(find.text('已加载结果中暂无此分类；可继续加载下一页。'), findsOneWidget);
      expect(f.artworks.searches.length, 1);
      await t.tap(find.text('继续加载'));
      await settleImageWidgets(t);
      expect(f.artworks.searches.length, 2);
      expect(find.text('夜景作品 2'), findsOneWidget);
    },
  );
  testWidgets(
    'snapshot with an empty projection offers refresh without old cursor',
    (t) async {
      final f = SearchFixture();
      f.artworks.onSearch = (q, c, s) async => PageResult(
        items: [searchDetail(0).artwork],
        snapshotSavedAt: DateTime.utc(2026, 12, 1),
      );
      await mount(t, fixture: f);
      await tap(t, 'tag-kind-manga');
      expect(find.text('当前快照中暂无此分类，可刷新获取新结果。'), findsOneWidget);
      expect(find.text('继续加载'), findsNothing);
    },
  );
  testWidgets('initial network failure can retry without changing the tag', (
    t,
  ) async {
    final f = SearchFixture();
    f.artworks.onSearch = (q, c, s) async =>
        throw const AppFailure(AppFailureKind.network);
    await mount(t, fixture: f);
    expect(
      find.text('加载失败'),
      findsNothing,
    ); // Uses the shared artwork error copy.
    f.artworks.onSearch = null;
    await t.tap(find.text('重试'));
    await settleImageWidgets(t);
    expect(find.text('夜景作品 1'), findsOneWidget);
    expect(f.artworks.searches.last.$1.word, '夜景');
  });
  testWidgets('list bookmark shares state with detail and back navigation', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'tag-view-toggle');
    await tap(t, 'bookmark-synthetic-search-0');
    expect(
      f.container.read(bookmarkProvider('synthetic-search-0')).isBookmarked,
      isTrue,
    );
    await tap(t, 'artwork-open-synthetic-search-0');
    expect(find.byTooltip('看图设置'), findsOneWidget);
    f.container.read(appRouterProvider).pop();
    await settleImageWidgets(t);
    expect(k('tag-row-synthetic-search-0'), findsOneWidget);
    expect(
      f.container.read(bookmarkProvider('synthetic-search-0')).isBookmarked,
      isTrue,
    );
  });
  testWidgets('detail tags open tag detail and return to the same artwork', (
    t,
  ) async {
    final f = await mount(t);
    await tap(t, 'tag-view-toggle');
    await tap(t, 'artwork-open-synthetic-search-0');
    await t.ensureVisible(find.text('#夜景'));
    await t.tap(find.text('#夜景'));
    await settleImageWidgets(t);
    expect(k('tag-name'), findsOneWidget);
    await tap(t, 'tag-back');
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(f.container.read(appRouterProvider).canPop(), isTrue);
  });
  testWidgets(
    'copy and open actions use only the chosen tag with failure recovery',
    (t) async {
      final a = MemoryTagActions()..openResult = false;
      await mount(t, fixture: SearchFixture(tagActions: a));
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-copy');
      expect(a.copied, ['夜景']);
      expect(find.text('已复制标签链接'), findsOneWidget);
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-open');
      expect(a.opened, ['夜景']);
      expect(find.text('无法打开标签页，可从更多菜单复制链接'), findsOneWidget);
      a.failCopy = true;
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-copy');
      expect(find.text('操作未完成，请重试或复制标签链接'), findsOneWidget);
      a.failCopy = false;
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-copy');
      expect(a.copied.length, 2);
    },
  );
  testWidgets(
    'share is anchored; duplicates and dismissed success are suppressed',
    (t) async {
      final a = MemoryTagActions();
      final pending = Completer<TagShareOutcome>();
      a.onShare = () => pending.future;
      await mount(t, fixture: SearchFixture(tagActions: a));
      await tap(t, 'tag-share');
      await t.tap(k('tag-share'));
      await t.pump();
      expect(a.shared, ['夜景']);
      expect(a.origin!.isValid, isTrue);
      pending.complete(TagShareOutcome.dismissed);
      await t.pumpAndSettle();
      expect(find.text('已交给系统分享'), findsNothing);
      a.onShare = null;
      a.outcome = TagShareOutcome.unavailable;
      await tap(t, 'tag-share');
      expect(find.text('系统分享不可用，可从更多菜单复制标签链接'), findsOneWidget);
    },
  );
  testWidgets('follow and tag reporting have explicit unavailable states', (
    t,
  ) async {
    final f = await mount(t);
    expect(
      t.widget<FilledButton>(k('tag-follow-unavailable')).onPressed,
      isNull,
    );
    await tap(t, 'tag-more');
    expect(t.widget<InkWell>(k('tag-menu-report')).onTap, isNull);
    expect(find.text('标签举报暂未开放'), findsOneWidget);
    expect(f.controls.writes, 0);
  });
  testWidgets(
    'hide requires confirmation and can be reversed through the same menu',
    (t) async {
      final f = await mount(t);
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
      expect(f.controls.writes, 0);
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      await tap(t, 'tag-visibility-apply');
      expect(f.controls.value.rules.single.value, '夜景');
      expect(find.text('夜景作品 1'), findsNothing);
      await tap(t, 'tag-more');
      expect(find.text('取消隐藏此标签'), findsOneWidget);
      await tap(t, 'tag-menu-visibility');
      await tap(t, 'tag-visibility-apply');
      expect(f.controls.value.rules, isEmpty);
      expect(find.text('夜景作品 1'), findsOneWidget);
    },
  );
  testWidgets(
    'rule save failure does not change visibility and retry succeeds',
    (t) async {
      final f = await mount(t);
      f.controls.failWrite = true;
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      await tap(t, 'tag-visibility-apply');
      expect(f.controls.value.rules, isEmpty);
      expect(find.text('夜景作品 1'), findsOneWidget);
      f.controls.failWrite = false;
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      await tap(t, 'tag-visibility-apply');
      expect(f.controls.value.rules, isNotEmpty);
    },
  );
  testWidgets('failed rules restore exposes recovery without blind overwrite', (
    t,
  ) async {
    final f = SearchFixture()..controls.failRead = true;
    await mount(t, fixture: f);
    await tap(t, 'tag-more');
    expect(find.text('重新加载隐藏规则'), findsOneWidget);
    f.controls.failRead = false;
    await tap(t, 'tag-menu-visibility');
    expect(f.controls.writes, 0);
    await tap(t, 'tag-more');
    expect(find.text('隐藏此标签作品'), findsOneWidget);
  });
  testWidgets(
    'account and repository replacement dismiss pending confirmation',
    (t) async {
      final f = await mount(t);
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      f.container.read(rankingsScopeProvider.notifier).change();
      await settleImageWidgets(t);
      expect(k('tag-visibility-confirm'), findsNothing);
      expect(f.controls.writes, 0);
      f.go(tagDetailLocation('夜景'));
      await settleImageWidgets(t);
      await tap(t, 'tag-more');
      await tap(t, 'tag-menu-visibility');
      f.replaceControls(SyntheticContentControls());
      await settleImageWidgets(t);
      expect(k('tag-visibility-confirm'), findsNothing);
      expect(f.controls.writes, 0);
    },
  );
  testWidgets(
    'late native response after scope change cannot show stale success',
    (t) async {
      final a = MemoryTagActions(), pending = Completer<TagShareOutcome>();
      a.onShare = () => pending.future;
      final f = await mount(t, fixture: SearchFixture(tagActions: a));
      await tap(t, 'tag-share');
      f.container.read(rankingsScopeProvider.notifier).change();
      await settleImageWidgets(t);
      pending.complete(TagShareOutcome.shared);
      await t.pumpAndSettle();
      expect(find.text('已交给系统分享'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'restricted content list omits title author and bookmark actions',
    (t) async {
      final f = SearchFixture();
      f.controls.value = LocalContentControls(confirmSensitive: true);
      final original = searchDetail(0).artwork;
      f.artworks.onSearch = (q, c, s) async => PageResult(
        items: [
          Artwork(
            id: original.id,
            title: 'protected title',
            artist: original.artist,
            images: original.images,
            kind: original.kind,
            ageRestriction: 1,
          ),
        ],
      );
      await mount(t, fixture: f);
      await tap(t, 'tag-view-toggle');
      expect(find.text('protected title'), findsNothing);
      expect(k('tag-artist-${original.id}'), findsNothing);
      expect(k('bookmark-${original.id}'), findsNothing);
    },
  );
  testWidgets(
    'narrow double text scale supports four modes and a scrollable menu',
    (t) async {
      await mount(t, large: true, tag: '很长的合成标签名称夜景夜景');
      await tap(t, 'tag-view-toggle');
      expect(t.takeException(), isNull);
      for (final kind in ['manga', 'novels', 'artists', 'artworks']) {
        await tap(t, 'tag-kind-$kind');
        expect(t.takeException(), isNull);
      }
      await tap(t, 'tag-more');
      await t.ensureVisible(k('tag-menu-open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}

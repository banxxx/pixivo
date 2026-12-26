import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_chip_label.dart';

import '../../support/image_loading.dart';
import '../../support/search_fakes.dart';
import '../../support/rankings_fakes.dart' show rankingsScopeProvider;

Finder k(String value) => find.byKey(ValueKey(value));
Future<void> tap(WidgetTester t, String key) async {
  await t.ensureVisible(k(key));
  await t.pumpAndSettle();
  await t.tap(k(key));
  await settleImageWidgets(t);
}

Future<SearchFixture> mount(
  WidgetTester t, {
  SearchFixture? fixture,
  String word = '',
  bool large = false,
}) async {
  final f = fixture ?? SearchFixture();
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
  f.go('/search${word.isEmpty ? '' : '?word=${Uri.encodeComponent(word)}'}');
  await settleImageWidgets(t);
  return f;
}

Future<void> submit(WidgetTester t, String word) async {
  await t.enterText(k('search-input'), word);
  await t.testTextInput.receiveAction(TextInputAction.search);
  await settleImageWidgets(t);
}

void main() {
  testWidgets(
    'E1 and E2 change the field visual without shrinking the tap area',
    (t) async {
      await mount(t);
      final field = k('search-field-surface');
      BorderRadiusGeometry? radius() =>
          (t.widget<DecoratedBox>(field).decoration as BoxDecoration)
              .borderRadius;
      expect(t.getRect(field), const Rect.fromLTWH(48, 52, 289, 40));
      expect(radius(), BorderRadius.circular(12));
      expect(t.getSize(k('search-input')).height, greaterThanOrEqualTo(48));
      expect(
        t.getSize(k('search-kind-artworks')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await submit(t, '夜景');
      expect(t.getRect(field), const Rect.fromLTWH(48, 53, 296, 38));
      expect(radius(), BorderRadius.circular(999));
      expect(t.getSize(k('search-filter')), const Size.square(48));
      final clear = find.descendant(
        of: k('search-input'),
        matching: find.byType(IconButton),
      );
      expect(t.getSize(clear), const Size.square(48));
      await t.tap(clear);
      await settleImageWidgets(t);
      expect(radius(), BorderRadius.circular(12));
      expect(k('search-cancel'), findsOneWidget);
    },
  );

  testWidgets('E3 filter visuals and footer match the standard inset', (
    t,
  ) async {
    await mount(t, word: '夜景');
    await tap(t, 'search-filter');
    expect(
      t.getRect(k('search-filter-sheet')),
      const Rect.fromLTWH(0, 320, 390, 524),
    );
    expect(t.getSize(k('search-filter-close')), const Size.square(48));
    expect(t.getSize(k('sheet-close-visual')), const Size.square(36));
    final memberHint = find.text('热门为会员功能');
    expect(find.text('热门排序与部分筛选需要 Pixiv Premium'), findsOneWidget);
    expect(find.text('近 1 月'), findsOneWidget);
    expect(
      t.getCenter(memberHint).dy,
      closeTo(t.getCenter(find.text('排序')).dy, 1),
    );
    final sort = k('search-filter-sort-SearchSort.dateAscending');
    final chip = find.descendant(of: sort, matching: find.byType(AppChipLabel));
    expect(t.getSize(chip).height, 24);
    expect(t.getSize(sort).height, 48);
    await tap(t, 'search-filter-sort-SearchSort.dateAscending');
    expect(t.widget<AppChipLabel>(chip).selected, isTrue);
    expect(t.getSize(k('search-min-bookmarks')).width, 168);
    expect(
      t.getRect(k('search-filter-cancel')),
      const Rect.fromLTWH(16, 762, 92, 48),
    );
    expect(
      t.getRect(k('search-filter-apply')),
      const Rect.fromLTWH(118, 762, 256, 48),
    );
  });

  testWidgets(
    'search bookmark state survives detail and back with filters intact',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-sort-SearchSort.dateAscending');
      await tap(t, 'search-filter-apply');
      await tap(t, 'bookmark-synthetic-search-0');
      expect(
        f.container.read(bookmarkProvider('synthetic-search-0')).isBookmarked,
        isTrue,
      );
      await t.ensureVisible(find.text('夜景作品 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('夜景作品 1'));
      await settleImageWidgets(t);
      expect(find.byTooltip('看图设置'), findsOneWidget);
      await t.tap(find.byTooltip('返回'));
      await settleImageWidgets(t);
      expect(
        f.container.read(bookmarkProvider('synthetic-search-0')).isBookmarked,
        isTrue,
      );
      expect(f.artworks.searches.last.$1.sort, SearchSort.dateAscending);
      expect(t.widget<TextField>(k('search-input')).controller!.text, '夜景');
    },
  );
  testWidgets('landing modules fail independently and retry without a search', (
    t,
  ) async {
    final f = SearchFixture();
    f.tags.fail = true;
    await mount(t, fixture: f);
    expect(find.text('标签加载失败'), findsOneWidget);
    expect(k('search-popular-synthetic-search-0'), findsOneWidget);
    expect(f.artworks.searches, isEmpty);
    f.tags.fail = false;
    await tap(t, 'search-refresh-tags');
    expect(f.tags.calls, 2);
    expect(k('search-trend-夜景'), findsOneWidget);
    await tap(t, 'search-trend-夜景');
    expect(f.artworks.searches.last.$1.target, SearchTarget.exactMatchForTags);
    expect(
      f.container.read(historyControllerProvider).searches.single.word,
      '夜景',
    );
  });
  testWidgets('ranking failure retries while tags remain usable', (t) async {
    final f = SearchFixture();
    f.artworks.failRanking = true;
    await mount(t, fixture: f);
    expect(k('search-trend-夜景'), findsOneWidget);
    await t.ensureVisible(find.text('热门作品加载失败'));
    f.artworks.failRanking = false;
    await t.tap(find.text('重试'));
    await settleImageWidgets(t);
    expect(k('search-popular-synthetic-search-0'), findsOneWidget);
    expect(f.artworks.searches, isEmpty);
  });
  testWidgets('E1 rotates loaded tags and reloads after the last batch', (
    t,
  ) async {
    final f = await mount(t);
    expect(find.text('换一批'), findsOneWidget);
    expect(find.text('热门作品'), findsOneWidget);
    expect(k('search-trend-动物'), findsNothing);
    await tap(t, 'search-refresh-tags');
    expect(k('search-trend-动物'), findsOneWidget);
    expect(f.tags.calls, 1);
    await tap(t, 'search-refresh-tags');
    expect(k('search-trend-夜景'), findsOneWidget);
    expect(f.tags.calls, 2);
  });
  testWidgets(
    'all four resource tabs retain typed history and separate queries',
    (t) async {
      final f = await mount(t, word: '夜景');
      expect(k('artwork-open-synthetic-search-1'), findsNothing);
      await tap(t, 'search-kind-manga');
      expect(k('artwork-open-synthetic-search-1'), findsOneWidget);
      expect(k('artwork-open-synthetic-search-0'), findsNothing);
      await submit(t, '夜景');
      expect(
        f.container.read(historyControllerProvider).searches.first.kind,
        SearchHistoryKind.manga,
      );
      await tap(t, 'search-kind-novels');
      await submit(t, '夜景');
      expect(f.novels.queries.last.kind, NovelFeedKind.search);
      expect(f.novels.queries.last.word, '夜景');
      expect(k('search-filter'), findsNothing);
      await tap(t, 'search-kind-artists');
      await submit(t, '夜景');
      expect(f.artists.queries.last, ArtistQuery.search('夜景'));
      expect(
        f.container
            .read(historyControllerProvider)
            .searches
            .map((e) => e.kind)
            .toSet(),
        SearchHistoryKind.values.toSet(),
      );
      await t.tap(find.byTooltip('清空搜索'));
      await settleImageWidgets(t);
      final chip = find.byKey(
        const ValueKey(('search-history', SearchHistoryKind.novels, '夜景')),
      );
      final button = find.descendant(
        of: chip,
        matching: find.byType(TextButton),
      );
      expect(t.getSize(button).height, greaterThanOrEqualTo(48));
      expect(
        find.descendant(of: chip, matching: find.byType(IconButton)),
        findsNothing,
      );
      expect(
        t
            .getSize(
              find.descendant(of: button, matching: find.byType(DecoratedBox)),
            )
            .height,
        24,
      );
      await t.tap(find.descendant(of: chip, matching: find.text('夜景')));
      await settleImageWidgets(t);
      expect(
        t.widget<Semantics>(k('search-kind-state-novels')).properties.selected,
        isTrue,
      );
    },
  );
  testWidgets('related tags respect content rules and select an exact query', (
    t,
  ) async {
    final f = SearchFixture();
    f.controls.value = LocalContentControls(
      rules: [HiddenContentRule(kind: HiddenContentKind.tag, value: '合成标签2')],
    );
    await mount(t, fixture: f, word: '夜景');
    expect(k('search-result-tag-合成标签2'), findsNothing);
    final selected = k('search-result-tag-夜景');
    final label = find.descendant(
      of: selected,
      matching: find.byType(AppChipLabel),
    );
    expect(t.getSize(selected).height, greaterThanOrEqualTo(48));
    expect(t.getSize(label).height, 22);
    expect(t.widget<AppChipLabel>(label).selected, isTrue);
    expect(t.getTopLeft(k('search-related-artists')).dx, 20);
    await tap(t, 'search-result-tag-夜景');
    expect(f.artworks.searches.last.$1.target, SearchTarget.exactMatchForTags);
    expect(f.artworks.searches.last.$1.word, '夜景');
  });
  testWidgets('independent user failure does not replace artwork results', (
    t,
  ) async {
    final f = SearchFixture();
    f.artists.fail = true;
    await mount(t, fixture: f, word: '夜景');
    expect(k('artwork-open-synthetic-search-0'), findsOneWidget);
    f.artists.fail = false;
    await t.tap(find.text('重试'));
    await settleImageWidgets(t);
    expect(k('search-related-artists'), findsOneWidget);
    expect(f.artworks.searches, hasLength(1));
    await tap(t, 'search-all-artists');
    expect(
      t.widget<Semantics>(k('search-kind-state-artists')).properties.selected,
      isTrue,
    );
  });
  testWidgets('late user responses cannot restore a cleared word', (t) async {
    final pending = Completer<PageResult<ArtistPreview>>();
    final f = SearchFixture();
    f.artists.onSearch = (q, c) => pending.future;
    // Pending module deliberately uses bounded pumps instead of settling.
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(f.dispose);
    await t.pumpWidget(f.app());
    await settleImageWidgets(t);
    f.go('/search?word=夜景');
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await waitForRenderedImages(t);
    await t.tap(find.byTooltip('清空搜索'));
    await settleImageWidgets(t);
    pending.complete(
      PageResult(
        items: [
          ArtistPreview(
            artist: const Artist(id: 'late', name: '迟到用户'),
          ),
        ],
      ),
    );
    await settleImageWidgets(t);
    expect(find.text('迟到用户'), findsNothing);
    expect(k('search-trending-header'), findsOneWidget);
  });
  testWidgets(
    'filtered empty results wait for explicit continuation and retry failed page',
    (t) async {
      final f = SearchFixture();
      var fail = true;
      f.artworks.onSearch = (q, c, s) async {
        if (c == null) {
          return PageResult(
            items: [searchDetail(0).artwork],
            nextCursor: const SearchCursor(2),
          );
        }
        if (fail) throw const AppFailure(AppFailureKind.network);
        return PageResult(
          items: [searchDetail(1, kind: ArtworkKind.manga).artwork],
        );
      };
      await mount(t, fixture: f, word: '夜景');
      await tap(t, 'search-kind-manga');
      await t.drag(find.byType(CustomScrollView).last, const Offset(0, -250));
      await settleImageWidgets(t);
      expect(f.artworks.searches, hasLength(1));
      await t.ensureVisible(find.text('继续加载'));
      await t.tap(find.text('继续加载'));
      await settleImageWidgets(t);
      expect(f.artworks.searches, hasLength(2));
      fail = false;
      await t.ensureVisible(find.text('重试加载更多'));
      await t.tap(find.text('重试加载更多'));
      await settleImageWidgets(t);
      expect(k('artwork-open-synthetic-search-1'), findsOneWidget);
      expect(f.artworks.searches, hasLength(3));
    },
  );
  testWidgets(
    'AI and bookmark filters apply locally while preserving server query',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-ai-SearchAi.generated');
      await t.ensureVisible(k('search-min-bookmarks'));
      await t.enterText(k('search-min-bookmarks'), '300');
      await t.enterText(k('search-max-bookmarks'), '300');
      await tap(t, 'search-filter-apply');
      expect(f.artworks.searches.last.$1.showAi, isTrue);
      expect(k('artwork-open-synthetic-search-2'), findsOneWidget);
      expect(k('artwork-open-synthetic-search-3'), findsNothing);
      expect(k('artwork-open-synthetic-search-0'), findsNothing);
      final requests = f.artworks.searches.length;
      await tap(t, 'search-filter');
      await t.ensureVisible(k('search-min-bookmarks'));
      await t.enterText(k('search-min-bookmarks'), '301');
      await t.enterText(k('search-max-bookmarks'), '');
      await tap(t, 'search-filter-apply');
      expect(f.artworks.searches.length, requests);
      expect(find.text('没有找到相关作品'), findsOneWidget);
    },
  );
  testWidgets('invalid count ranges stay in draft and reset clears errors', (
    t,
  ) async {
    final f = await mount(t, word: '夜景');
    await tap(t, 'search-filter');
    await t.ensureVisible(k('search-min-bookmarks'));
    await t.enterText(k('search-min-bookmarks'), '-1');
    await tap(t, 'search-filter-apply');
    expect(find.text('请输入非负整数'), findsOneWidget);
    await t.enterText(k('search-min-bookmarks'), '20');
    await t.enterText(k('search-max-bookmarks'), '10');
    await tap(t, 'search-filter-apply');
    expect(find.text('最多收藏不能少于最少收藏'), findsOneWidget);
    expect(f.artworks.searches, hasLength(1));
    await tap(t, 'search-filter-reset');
    expect(find.text('最多收藏不能少于最少收藏'), findsNothing);
    await tap(t, 'search-filter-apply');
    expect(f.artworks.searches, hasLength(1));
  });
  testWidgets(
    'period preset uses inclusive Japanese dates and cancel discards draft',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-period-SearchPeriod.week');
      await tap(t, 'search-filter-close');
      expect(f.artworks.searches.last.$1.startDate, isNull);
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-period-SearchPeriod.week');
      await tap(t, 'search-filter-apply');
      expect(f.artworks.searches.last.$1.startDate, '2026-12-01');
      expect(f.artworks.searches.last.$1.endDate, '2026-12-07');
    },
  );
  testWidgets('account change closes filter draft and clears word history', (
    t,
  ) async {
    final f = await mount(t, word: '夜景');
    await tap(t, 'search-filter');
    await tap(t, 'search-filter-sort-SearchSort.dateAscending');
    f.container.read(rankingsScopeProvider.notifier).change();
    await settleImageWidgets(t);
    expect(k('search-filter-sheet'), findsNothing);
    expect(t.widget<TextField>(k('search-input')).controller!.text, isEmpty);
    expect(f.container.read(historyControllerProvider).searches, isEmpty);
    expect(
      f.artworks.searches.where((c) => c.$1.sort == SearchSort.dateAscending),
      isEmpty,
    );
  });
  testWidgets(
    'repository replacement closes a stale filter without applying it',
    (t) async {
      final f = await mount(t, word: '夜景');
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-sort-SearchSort.dateAscending');
      final replacement = SearchArtworks();
      f.replaceArtworks(replacement);
      await settleImageWidgets(t);
      expect(k('search-filter-sheet'), findsNothing);
      expect(replacement.searches.last.$1.sort, SearchSort.dateDescending);
    },
  );
  testWidgets(
    'dark narrow large text and keyboard keep apply and cancel reachable',
    (t) async {
      final f = SearchFixture();
      f.preferences.value = const AppPreferences(
        appearance: AppAppearance.dark,
      );
      await mount(t, fixture: f, word: '夜景', large: true);
      f.go('/search');
      await settleImageWidgets(t);
      expect(t.getSize(find.text('01')).height, lessThan(40));
      f.go('/search?word=夜景');
      await settleImageWidgets(t);
      await tap(t, 'search-filter');
      await tap(t, 'search-filter-period-SearchPeriod.custom');
      t.view.viewInsets = const FakeViewPadding(bottom: 220);
      await t.pump();
      await t.ensureVisible(k('search-start-date'));
      await t.enterText(k('search-start-date'), '2026-02-30');
      await tap(t, 'search-filter-apply');
      expect(k('search-filter-sheet'), findsOneWidget);
      expect(t.takeException(), isNull);
      await tap(t, 'search-filter-reset');
      await tap(t, 'search-filter-close');
      expect(k('search-filter-sheet'), findsNothing);
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
  ]) {
    testWidgets('filter choices and footer respect safe bounds on $size', (
      t,
    ) async {
      await mount(t, word: '夜景');
      t.view.physicalSize = size;
      final landscape = size.width > size.height;
      final padding = landscape
          ? const FakeViewPadding(left: 44, right: 44, bottom: 21)
          : const FakeViewPadding(top: 44, bottom: 34);
      t.view.padding = padding;
      t.view.viewPadding = padding;
      await settleImageWidgets(t);
      await tap(t, 'search-filter');
      final sheet = t.getRect(k('search-filter-sheet'));
      expect(sheet.left, greaterThanOrEqualTo(padding.left));
      expect(sheet.right, lessThanOrEqualTo(size.width - padding.right));
      expect(sheet.top, greaterThanOrEqualTo(padding.top));
      final choice = k('search-filter-sort-SearchSort.dateAscending');
      await t.ensureVisible(choice);
      await t.pumpAndSettle();
      expect(choice.hitTestable(), findsOneWidget);
      expect(t.getSize(choice).height, greaterThanOrEqualTo(48));
      expect(
        t.getRect(k('search-filter-apply')).bottom,
        lessThanOrEqualTo(size.height - padding.bottom),
      );
      await tap(t, 'search-filter-cancel');
      expect(k('search-filter-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'short landscape keyboard leaves fields and filter actions reachable',
    (t) async {
      await mount(t, word: '夜景', large: true);
      t.view.physicalSize = const Size(640, 320);
      t.view.padding = const FakeViewPadding(left: 28, right: 28);
      t.view.viewPadding = const FakeViewPadding(
        left: 28,
        right: 28,
        bottom: 12,
      );
      await settleImageWidgets(t);
      await tap(t, 'search-filter');
      final min = k('search-min-bookmarks');
      await t.ensureVisible(min);
      await t.enterText(min, '10');
      t.view.viewInsets = const FakeViewPadding(bottom: 210);
      await t.pumpAndSettle();
      await t.ensureVisible(min);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(min.hitTestable(), findsOneWidget);
      expect(k('search-filter-apply').hitTestable(), findsOneWidget);
      await tap(t, 'search-filter-apply');
      expect(k('search-filter-sheet'), findsNothing);
      t.view.viewInsets = const FakeViewPadding();
      await t.pumpAndSettle();
      expect(k('search-tabs'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('snapshot retains notice and forbids cursor continuation', (
    t,
  ) async {
    final f = SearchFixture();
    f.artworks.onSearch = (q, c, s) async => PageResult(
      items: [searchDetail(0).artwork],
      nextCursor: const SearchCursor(2),
      snapshotSavedAt: DateTime.utc(2026, 12, 1),
    );
    await mount(t, fixture: f, word: '夜景');
    expect(find.text('正在显示本地快照'), findsOneWidget);
    expect(find.text('加载更多'), findsNothing);
    expect(find.text('继续加载'), findsNothing);
    expect(f.artworks.searches, hasLength(1));
  });
}

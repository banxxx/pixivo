import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';

import '../../../support/favorites_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  testWidgets('large selection footer and cancel remain reachable', (t) async {
    await mountFavorites(t, large: true);
    await favoriteSelectAll(t);
    final cancelLabel = t.renderObject<RenderParagraph>(
      find.descendant(
        of: favoriteKey('favorites-cancel-selection'),
        matching: find.byType(RichText),
      ),
    );
    expect(cancelLabel.didExceedMaxLines, isFalse);
    expect(
      favoriteKey('bookmarks-remove-selected').hitTestable(),
      findsOneWidget,
    );
    await favoriteTap(t, 'favorites-cancel-selection');
    expect(favoriteKey('bookmarks-select'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('landscape tag sheet can reach clear and management', (t) async {
    final f = FavoritesFixture();
    await f.mount(t, dark: true, size: const Size(844, 390), tag: '夜景');
    addTearDown(() => f.dispose(t));
    await favoriteTap(t, 'bookmark-tags-filter');
    await favoriteTap(t, 'favorites-all-tags');
    expect(
      f.repository.calls.last.$1,
      FeedQuery.bookmarks(userId: favoritesUser),
    );
    await favoriteTap(t, 'bookmark-tags-filter');
    await favoriteTap(t, 'favorites-manage-tags');
    expect(find.text('合成标签管理 public'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'public collection keeps real query and has no invented total or sort action',
    (t) async {
      final f = await mountFavorites(t);
      expect(
        f.repository.calls.last.$1,
        FeedQuery.bookmarks(userId: favoritesUser),
      );
      expect(find.text('按收藏时间'), findsOneWidget);
      expect(favoriteKey('favorites-header'), findsOneWidget);
      expect(favoriteKey('bookmark-favorite-0'), findsOneWidget);
      expect(find.textContaining('总计'), findsNothing);
    },
  );
  testWidgets(
    'private switch resets selection and tag and requests private scope',
    (t) async {
      final f = await mountFavorites(t, tag: '夜景');
      await favoriteTap(t, 'bookmarks-select');
      await favoriteTap(t, 'bookmark-select-favorite-0');
      await favoriteTap(t, 'bookmarks-visibility-private');
      expect(
        f.repository.calls.last.$1,
        FeedQuery.bookmarks(
          userId: favoritesUser,
          visibility: BookmarkVisibility.private,
        ),
      );
      expect(favoriteKey('bookmarks-remove-selected'), findsNothing);
      await favoriteTap(t, 'bookmark-tags-filter');
      expect(
        f.repository.tagCalls.last.$1.visibility,
        BookmarkVisibility.private,
      );
      expect(find.textContaining('私密收藏 · 已加载'), findsOneWidget);
    },
  );
  testWidgets('selection hides hearts and toggles ids without navigating', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteTap(t, 'bookmarks-select');
    expect(favoriteKey('bookmark-favorite-0'), findsNothing);
    await favoriteTap(t, 'bookmark-select-favorite-0');
    expect(find.text('已选 1 项'), findsOneWidget);
    await favoriteTap(t, 'bookmark-select-favorite-0');
    expect(find.text('已选 0 项'), findsOneWidget);
    expect(f.router.routeInformationProvider.value.uri.path, '/bookmarks');
  });
  testWidgets(
    'select all uses only loaded items and does not fetch another page',
    (t) async {
      final f = await mountFavorites(
        t,
        works: FavoritesRepository(count: 20, size: 4),
      );
      final requests = f.repository.calls.length;
      await favoriteSelectAll(t);
      expect(find.text('已选 4 项'), findsOneWidget);
      expect(f.repository.calls.length, requests);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await settleImageWidgets(t);
      expect(f.repository.calls.length, requests);
    },
  );
  testWidgets('system back exits selection before leaving collection', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteSelectAll(t);
    await t.binding.handlePopRoute();
    await settleImageWidgets(t);
    expect(favoriteKey('bookmarks-remove-selected'), findsNothing);
    expect(f.router.routeInformationProvider.value.uri.path, '/bookmarks');
  });
  testWidgets('cancel removal performs no write and keeps selection', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteSelectAll(t);
    await favoriteTap(t, 'bookmarks-remove-selected');
    await t.tap(find.text('返回'));
    await settleImageWidgets(t);
    expect(f.repository.removes, isEmpty);
    expect(find.text('已选 4 项'), findsOneWidget);
  });
  testWidgets(
    'partial removal retains only failed selection and retries only failure',
    (t) async {
      final r = FavoritesRepository()..failed.add('favorite-1');
      await mountFavorites(t, works: r);
      await favoriteSelectAll(t);
      await favoriteConfirm(t);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.text('合成收藏 0'), findsNothing);
      expect(find.text('合成收藏 1'), findsOneWidget);
      r.failed.clear();
      await favoriteConfirm(t);
      expect(r.removes.where((id) => id == 'favorite-1'), hasLength(2));
      expect(r.removes.where((id) => id == 'favorite-0'), hasLength(1));
      expect(favoriteKey('bookmarks-remove-selected'), findsNothing);
    },
  );
  testWidgets(
    'unknown removal keeps snapshot through empty refresh and reconciles without rewriting',
    (t) async {
      final r = FavoritesRepository()
        ..uncertain.add('favorite-0')
        ..failDetail = true
        ..emptyAfterWrite = true;
      final f = await mountFavorites(t, works: r);
      await favoriteTap(t, 'bookmarks-select');
      await favoriteTap(t, 'bookmark-select-favorite-0');
      await favoriteConfirm(t);
      expect(
        f.container.read(bookmarkProvider('favorite-0')).needsConfirmation,
        isTrue,
      );
      expect(find.text('合成收藏 0'), findsOneWidget);
      expect(favoriteKey('favorites-unknown-result'), findsOneWidget);
      final action = t.widget<FilledButton>(
        favoriteKey('bookmarks-remove-selected'),
      );
      expect(action.onPressed, isNull);
      final writes = r.removes.length;
      r.failDetail = false;
      await favoriteTap(t, 'favorites-reconcile');
      expect(r.removes.length, writes);
      expect(find.text('合成收藏 0'), findsNothing);
      expect(favoriteKey('favorites-unknown-result'), findsNothing);
    },
  );
  testWidgets('failed reconciliation stays read only and selection remains', (
    t,
  ) async {
    final r = FavoritesRepository()
      ..uncertain.add('favorite-0')
      ..failDetail = true;
    await mountFavorites(t, works: r);
    await favoriteTap(t, 'bookmarks-select');
    await favoriteTap(t, 'bookmark-select-favorite-0');
    await favoriteConfirm(t);
    await favoriteTap(t, 'favorites-reconcile');
    expect(r.removes, ['favorite-0']);
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(
      t
          .widget<FilledButton>(favoriteKey('bookmarks-remove-selected'))
          .onPressed,
      isNull,
    );
  });
  testWidgets(
    'repository replacement closes confirmation without stale writes',
    (t) async {
      final f = await mountFavorites(t);
      final old = f.repository;
      await favoriteSelectAll(t);
      await favoriteTap(t, 'bookmarks-remove-selected');
      final next = FavoritesRepository();
      await next.seed();
      f.changeRepository(next);
      await settleImageWidgets(t);
      expect(favoriteKey('favorites-confirm-remove'), findsNothing);
      expect(old.removes, isEmpty);
      expect(next.removes, isEmpty);
    },
  );
  testWidgets('account change closes tag sheet and ignores late tag response', (
    t,
  ) async {
    final f = await mountFavorites(t);
    final gate = Completer<PageResult<BookmarkTag>>();
    f.repository.tagsGate = gate;
    await t.tap(favoriteKey('bookmark-tags-filter'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    f.changeAccount();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    gate.complete(PageResult(items: [const BookmarkTag(name: '迟到标签')]));
    await settleImageWidgets(t);
    expect(favoriteKey('favorites-tags-sheet'), findsNothing);
    expect(find.text('迟到标签'), findsNothing);
  });
  testWidgets('late removal stops old batch after account change', (t) async {
    final r = FavoritesRepository();
    final f = await mountFavorites(t, works: r);
    await favoriteSelectAll(t);
    await favoriteTap(t, 'bookmarks-remove-selected');
    r.removeGate = Completer<void>();
    await t.tap(favoriteKey('favorites-confirm-remove'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(r.removes, hasLength(1));
    f.changeAccount();
    await t.pump();
    r.removeGate!.complete();
    await settleImageWidgets(t);
    expect(r.removes, hasLength(1));
    expect(favoriteKey('bookmarks-remove-selected'), findsNothing);
  });
  testWidgets(
    'tag search is local to loaded pages and explicit load adds matching tag',
    (t) async {
      final r = FavoritesRepository()..pagedTags = true;
      await mountFavorites(t, works: r);
      await favoriteTap(t, 'bookmark-tags-filter');
      final reads = r.tagCalls.length;
      await t.enterText(favoriteKey('favorites-tags-search'), '练习');
      await settleImageWidgets(t);
      expect(r.tagCalls.length, reads);
      expect(favoriteKey('bookmark-filter-tag-夜景'), findsNothing);
      expect(find.textContaining('已加载标签中没有匹配项'), findsOneWidget);
      await favoriteTap(t, 'favorites-tags-load-more');
      expect(favoriteKey('bookmark-filter-tag-练习'), findsOneWidget);
      expect(r.tagCalls.length, reads + 1);
    },
  );
  testWidgets(
    'tag append failure keeps first page and retry uses same cursor',
    (t) async {
      final r = FavoritesRepository()
        ..pagedTags = true
        ..failTagAppend = true;
      await mountFavorites(t, works: r);
      await favoriteTap(t, 'bookmark-tags-filter');
      await t.enterText(favoriteKey('favorites-tags-search'), '夜');
      await settleImageWidgets(t);
      await favoriteTap(t, 'favorites-tags-load-more');
      expect(favoriteKey('bookmark-filter-tag-夜景'), findsOneWidget);
      final cursor = r.tagCalls.last.$2;
      r.failTagAppend = false;
      await favoriteTap(t, 'favorites-tags-load-more');
      expect(r.tagCalls.last.$2, cursor);
      expect(r.tagCalls.length, 3);
    },
  );
  testWidgets('initial tag failure retries independently of artwork feed', (
    t,
  ) async {
    final r = FavoritesRepository()..failTags = true;
    await mountFavorites(t, works: r);
    final feeds = r.calls.length;
    await favoriteTap(t, 'bookmark-tags-filter');
    r.failTags = false;
    await favoriteTap(t, 'favorites-tags-refresh');
    expect(favoriteKey('bookmark-filter-tag-月光'), findsOneWidget);
    expect(r.calls.length, feeds);
  });
  testWidgets('choosing tag applies exact query and exits selection', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteSelectAll(t);
    await favoriteTap(t, 'bookmark-tags-filter');
    await favoriteTap(t, 'bookmark-filter-tag-夜景');
    expect(
      f.repository.calls.last.$1,
      FeedQuery.bookmarks(userId: favoritesUser, tag: '夜景'),
    );
    expect(favoriteKey('bookmarks-remove-selected'), findsNothing);
    expect(favoriteKey('favorites-tags-sheet'), findsNothing);
  });
  testWidgets('all tags clears filter and unknown tag count stays absent', (
    t,
  ) async {
    final f = await mountFavorites(t, tag: '夜景');
    await favoriteTap(t, 'bookmark-tags-filter');
    expect(
      find.descendant(
        of: favoriteKey('bookmark-filter-tag-未知计数'),
        matching: find.text('0'),
      ),
      findsNothing,
    );
    await favoriteTap(t, 'favorites-all-tags');
    expect(
      f.repository.calls.last.$1,
      FeedQuery.bookmarks(userId: favoritesUser),
    );
  });
  testWidgets('closing tag sheet preserves original query', (t) async {
    final f = await mountFavorites(t, tag: '夜景');
    final requests = f.repository.calls.length;
    await favoriteTap(t, 'bookmark-tags-filter');
    await favoriteTap(t, 'favorites-tags-close');
    expect(f.repository.calls.length, requests);
    expect(find.text('夜景'), findsOneWidget);
  });
  testWidgets('manage tags preserves private visibility and closes filter', (
    t,
  ) async {
    await mountFavorites(t, private: true);
    await favoriteTap(t, 'bookmark-tags-filter');
    await favoriteTap(t, 'favorites-manage-tags');
    expect(favoriteKey('favorites-tags-sheet'), findsNothing);
    expect(find.text('合成标签管理 private'), findsOneWidget);
  });
  testWidgets(
    'large dark keyboard tags can reach management without overflow',
    (t) async {
      await mountFavorites(t, large: true, keyboard: 180);
      await favoriteTap(t, 'bookmark-tags-filter');
      await t.enterText(favoriteKey('favorites-tags-search'), '不存在');
      await settleImageWidgets(t);
      expect(find.textContaining('请尝试其他关键词'), findsOneWidget);
      expect(find.textContaining('可继续加载'), findsNothing);
      expect(favoriteKey('favorites-tags-load-more'), findsNothing);
      await favoriteTap(t, 'favorites-manage-tags');
      expect(find.text('合成标签管理 public'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'hidden card stays selectable without revealing protected image',
    (t) async {
      final f = FavoritesFixture();
      f.local.value = LocalContentControls(
        rules: [
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: 'synthetic-artist',
            label: '合成作者',
          ),
        ],
      );
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await favoriteSelectAll(t);
      expect(find.text('已选 4 项'), findsOneWidget);
      expect(find.text('合成收藏 0'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('refresh failure keeps existing favorites and selection', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteSelectAll(t);
    f.repository.failFeed = true;
    await f.container
        .read(
          artworkFeedProvider(FeedQuery.bookmarks(userId: favoritesUser))
              .notifier,
        )
        .refresh();
    await settleImageWidgets(t);
    expect(find.text('合成收藏 0'), findsOneWidget);
    expect(find.text('已选 4 项'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

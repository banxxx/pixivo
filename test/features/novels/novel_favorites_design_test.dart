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
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/image_loading.dart';
import '../../support/novel_detail_fakes.dart';
import '../../support/novel_favorites_fakes.dart';

void main() {
  testWidgets(
    'W1 editor timeout exposes retry and discards late permission result',
    (t) async {
      final f = await mountFavorites(t);
      f.remote.detailGate = Completer<Novel>();
      await t.tap(nf('nf-edit-810001'));
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await t.pump();
      expect(f.remote.detailSignals.single!.isCancelled, true);
      expect(nf('nf-retry-edit'), findsOneWidget);
      f.remote.detailGate!.complete(detailSample());
      await settleImageWidgets(t);
      expect(nf('novel-bookmark-sheet'), findsNothing);
      expect(f.remote.verifyIds, isEmpty);
    },
  );
  testWidgets('W1 editor account replacement cancels old preparation', (
    t,
  ) async {
    final f = await mountFavorites(t);
    f.remote.detailGate = Completer<Novel>();
    await t.tap(nf('nf-edit-810001'));
    await t.pump();
    f.change('account');
    await settleImageWidgets(t);
    expect(f.remote.detailSignals.single!.isCancelled, true);
    f.remote.detailGate!.complete(detailSample());
    await settleImageWidgets(t);
    expect(nf('novel-bookmark-sheet'), findsNothing);
    expect(nf('nf-retry-edit'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets('W1 scope and exact tag queries reset selection', (t) async {
    final f = await mountFavorites(t);
    await favoriteSelect(t);
    await favoriteTap(t, 'nf-range-private');
    expect(nf('nf-cancel-selection'), findsNothing);
    expect(f.remote.queries.last.visibility, BookmarkVisibility.private);
    await favoriteTap(t, 'nf-range-public');
    expect(nf('nf-cancel-selection'), findsNothing);
    await favoriteSelect(t);
    await favoriteTap(t, 'nf-tag');
    await favoriteTap(t, 'nf-tag-合成');
    expect(f.remote.queries.last.tag, '合成');
    expect(nf('nf-cancel-selection'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets('W1 all selects only loaded and cancellation never writes', (
    t,
  ) async {
    final f = FavoriteFixture()..remote.next = const FavoriteCursor();
    await mountFavorites(t, fixture: f);
    await favoriteSelect(t);
    expect(
      t
          .widgetList<Checkbox>(find.byType(Checkbox))
          .where((x) => x.value!)
          .length,
      3,
    );
    await favoriteTap(t, 'nf-remove');
    expect(find.text('正在保存收藏'), findsNothing);
    await favoriteTap(t, 'nf-confirm-cancel');
    expect(f.remote.cursors, [null]);
    expect(f.remote.writes, 0);
    expect(nf('nf-row-810004'), findsNothing);
  });
  testWidgets('W1 partial removal keeps failures and retries only unfinished', (
    t,
  ) async {
    final f = FavoriteFixture()..remote.failedIds.add('810002');
    await mountFavorites(t, fixture: f);
    await favoriteRemove(t);
    expect(f.remote.writeIds, ['810001', '810002', '810003']);
    expect(nf('nf-row-810001'), findsNothing);
    expect(t.widget<Checkbox>(nf('nf-check-810002')).value, true);
    f.remote.failedIds.clear();
    await favoriteTap(t, 'nf-retry-failed');
    expect(f.remote.writeIds, ['810001', '810002', '810003', '810002']);
    expect(
      f.container.read(novelFavoriteBatchProvider(f.query())).remaining,
      isEmpty,
    );
  });
  testWidgets('W1 uncertain result restores after return and only verifies', (
    t,
  ) async {
    final f = FavoriteFixture()..remote.confirmAfterWrite = true;
    f.remote.rows = [detailSample()];
    await mountFavorites(t, fixture: f);
    await favoriteRemove(t);
    expect(
      f.container.read(novelFavoriteBatchProvider(f.query())).results['810001'],
      NovelFavoriteResult.uncertain,
    );
    f.router.go('/profile');
    await settleImageWidgets(t);
    f.router.go('/novels/bookmarks');
    await settleImageWidgets(t);
    expect(nf('nf-row-810001'), findsOneWidget);
    f.remote.confirmAfterWrite = false;
    await favoriteTap(t, 'nf-retry-failed');
    expect(f.remote.writes, 1);
    expect(nf('nf-row-810001'), findsNothing);
  });
  testWidgets('W1 revoked feed never resurrects pending row metadata', (
    t,
  ) async {
    final f = FavoriteFixture()..remote.failedIds.add('810001');
    f.remote.rows = [detailSample()];
    await mountFavorites(t, fixture: f);
    await favoriteRemove(t);
    f.remote.listError = const AppFailure(AppFailureKind.permissionDenied);
    await f.container
        .read(novelFavoritesFeedProvider(f.query()).notifier)
        .refresh();
    await settleImageWidgets(t);
    expect(nf('nf-row-810001'), findsNothing);
    expect(find.text('银月纪事'), findsNothing);
    expect(nf('nf-retry-failed'), findsNothing);
    expect(nf('nf-status-action'), findsOneWidget);
    f.remote.feedGate = Completer<PageResult<Novel>>();
    final retry = f.container
        .read(novelFavoritesFeedProvider(f.query()).notifier)
        .refresh();
    await t.pump();
    expect(nf('nf-row-810001'), findsNothing);
    f.remote.feedGate!.complete(PageResult(items: const []));
    await retry;
  });
  for (final invalid in ['visibility', 'tag', 'identity', 'hidden']) {
    testWidgets('W1 preflight rejects changed $invalid without write', (
      t,
    ) async {
      final f = await mountFavorites(t, tag: invalid == 'tag' ? '合成' : null);
      switch (invalid) {
        case 'visibility':
          f.remote.privateRows();
        case 'tag':
          f.remote.details['810001'] = BookmarkDetail(
            isBookmarked: true,
            visibility: BookmarkVisibility.public,
            tags: ['other'],
          );
        case 'identity':
          f.remote.badIdentity = true;
        case 'hidden':
          f.remote.hiddenFresh = true;
      }
      final query = f.query(tag: invalid == 'tag' ? '合成' : null);
      await f.container.read(novelFavoriteBatchProvider(query).notifier).remove(
        [detailSample()],
      );
      expect(f.remote.writes, 0);
      expect(f.container.read(novelFavoriteBatchProvider(query)).remaining, {
        '810001',
      });
    });
  }
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets(
      'W1 $kind replacement cancels preflight and drops late result',
      (t) async {
        final f = await mountFavorites(t);
        final old = f.remote..detailGate = Completer<Novel>();
        final q = f.query();
        final pending = f.container
            .read(novelFavoriteBatchProvider(q).notifier)
            .remove([detailSample()]);
        await t.pump();
        f.change(kind);
        await settleImageWidgets(t);
        expect(old.detailSignals.single!.isCancelled, true);
        old.detailGate!.complete(detailSample());
        await pending;
        await t.pump();
        expect(old.writes, 0);
        expect(
          f.container.read(novelFavoriteBatchProvider(f.query())).results,
          isEmpty,
        );
      },
    );
  }
  testWidgets('W1 preflight timeout cancels and cannot late-write', (t) async {
    final f = await mountFavorites(t);
    f.remote.detailGate = Completer<Novel>();
    final p = f.container
        .read(novelFavoriteBatchProvider(f.query()).notifier)
        .remove([detailSample()]);
    await t.pump(const Duration(seconds: 21));
    await p;
    expect(f.remote.detailSignals.single!.isCancelled, true);
    expect(
      f.container
          .read(novelFavoriteBatchProvider(f.query()))
          .errors['810001']!
          .kind,
      AppFailureKind.timeout,
    );
    f.remote.detailGate!.complete(detailSample());
    await t.pump();
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'W1 write timeout stays uncertain across query and needs read-only resolution',
    (t) async {
      final f = await mountFavorites(t);
      f.remote.writeGate = Completer<void>();
      final bp = novelFavoriteBatchProvider(f.query());
      final p = f.container.read(bp.notifier).remove([detailSample()]);
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await p;
      expect(f.remote.writeSignals.single!.isCancelled, true);
      expect(
        f.container.read(bp).results['810001'],
        NovelFavoriteResult.uncertain,
      );
      // Same ID through another query cannot issue a second write.
      final other = novelFavoriteBatchProvider(f.query(tag: '合成'));
      final reads = f.remote.verifyIds.length;
      await f.container.read(other.notifier).remove([detailSample()]);
      expect(f.remote.writes, 1);
      expect(f.remote.verifyIds.skip(reads), ['810001']);
      // A stale read still showing the bookmark cannot settle a timed-out write.
      expect(
        f.container.read(other).results['810001'],
        NovelFavoriteResult.uncertain,
      );
      f.remote.writeGate!.complete();
      await t.pump();
      expect(f.remote.saved('810001').isBookmarked, true);
      f.remote.details['810001'] = BookmarkDetail(isBookmarked: false);
      await f.container.read(other.notifier).remove([
        detailSample(),
      ], retry: true);
      expect(f.remote.writes, 1);
      expect(f.remote.verifyIds.length, reads + 2);
      expect(
        f.container.read(other).results['810001'],
        NovelFavoriteResult.removed,
      );
    },
  );
  testWidgets('W1 verification timeout retains unknown and cancels', (t) async {
    final f = await mountFavorites(t);
    f.remote.confirmAfterWrite = true;
    final bp = novelFavoriteBatchProvider(f.query());
    await f.container.read(bp.notifier).remove([detailSample()]);
    f.remote.verifyGate = Completer<BookmarkDetail>();
    final p = f.container.read(bp.notifier).remove([
      detailSample(),
    ], retry: true);
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    await p;
    expect(f.remote.verifySignals.last!.isCancelled, true);
    expect(
      f.container.read(bp).results['810001'],
      NovelFavoriteResult.uncertain,
    );
    expect(f.remote.writes, 1);
    f.remote.verifyGate!.complete(f.remote.saved('810001'));
    await t.pump();
    expect(
      f.container.read(bp).results['810001'],
      NovelFavoriteResult.uncertain,
    );
  });
  testWidgets('W1 concurrent batch requests coalesce', (t) async {
    final f = await mountFavorites(t);
    f.remote.detailGate = Completer<Novel>();
    final batch = f.container.read(
      novelFavoriteBatchProvider(f.query()).notifier,
    );
    final first = batch.remove([detailSample()]);
    await batch.remove([detailSample(id: '810002')]);
    f.remote.detailGate!.complete(detailSample());
    await first;
    expect(f.remote.writeIds, ['810001']);
  });
  testWidgets(
    'W1 network refresh preserves rows but permission refresh clears',
    (t) async {
      final f = await mountFavorites(t);
      final p = novelFavoritesFeedProvider(f.query()), c = f.container;
      f.remote.listError = const AppFailure(AppFailureKind.network);
      await c.read(p.notifier).refresh();
      expect(c.read(p).items.length, 3);
      f.remote.listError = const AppFailure(
        AppFailureKind.authenticationRequired,
      );
      await c.read(p.notifier).refresh();
      expect(c.read(p).items, isEmpty);
      f.remote.listError = null;
      await c.read(p.notifier).refresh();
      await settleImageWidgets(t);
      expect(c.read(p).items.length, 3);
    },
  );
  testWidgets('W1 feed deduplicates and stops looping cursor', (t) async {
    final f = FavoriteFixture()..remote.next = const FavoriteCursor();
    f.remote.later = [detailSample(), detailSample(id: '810004')];
    f.remote.nextLater = const FavoriteCursor();
    await mountFavorites(t, fixture: f);
    final p = novelFavoritesFeedProvider(f.query());
    await f.container.read(p.notifier).loadMore();
    expect(f.container.read(p).items.length, 4);
    expect(f.container.read(p).cursorLoopDetected, true);
    await f.container.read(p.notifier).loadMore();
    expect(f.remote.cursors.length, 2);
  });
  testWidgets('W1 empty page retains manual continuation and append retry', (
    t,
  ) async {
    final f = FavoriteFixture()..remote.rows = [];
    f.remote.next = const FavoriteCursor();
    await mountFavorites(t, fixture: f);
    expect(nf('nf-more'), findsOneWidget);
    f.remote.failAppend = true;
    await favoriteTap(t, 'nf-more');
    expect(
      f.container.read(novelFavoritesFeedProvider(f.query())).loadMoreError,
      isNotNull,
    );
    f.remote.failAppend = false;
    await favoriteTap(t, 'nf-more');
    expect(nf('nf-row-810004'), findsOneWidget);
  });
  testWidgets('W1 feed timeout and late data remain isolated', (t) async {
    final f = FavoriteFixture()
      ..remote.feedGate = Completer<PageResult<Novel>>();
    await mountFavorites(t, fixture: f);
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(f.remote.listSignals.single!.isCancelled, true);
    expect(nf('nf-status-action'), findsOneWidget);
    f.remote.feedGate!.complete(PageResult(items: [detailSample()]));
    await settleImageWidgets(t);
    expect(nf('nf-row-810001'), findsNothing);
  });
  testWidgets(
    'W1 tags search is loaded-only with real counts and manual paging',
    (t) async {
      final f = FavoriteFixture()..remote.tagNext = const FavoriteCursor();
      await mountFavorites(t, fixture: f);
      await favoriteTap(t, 'nf-tag');
      expect(find.text('3'), findsOneWidget);
      expect(nf('nf-tag-无计数'), findsOneWidget);
      await t.enterText(nf('nf-tag-search'), '下一');
      await t.pump();
      expect(f.remote.tagCursors.length, 1);
      await favoriteTap(t, 'nf-tag-more');
      expect(nf('nf-tag-下一页'), findsOneWidget);
      await favoriteTap(t, 'nf-tag-下一页');
      expect(f.remote.queries.last.tag, '下一页');
    },
  );
  testWidgets(
    'W1 tag pagination deduplicates and permission failure clears old tags',
    (t) async {
      final f = FavoriteFixture()..remote.tagNext = const FavoriteCursor();
      f.remote.laterTags = [const BookmarkTag(name: '合成', count: 3)];
      f.remote.tagLaterNext = const FavoriteCursor();
      await mountFavorites(t, fixture: f);
      await favoriteTap(t, 'nf-tag');
      final p = novelFavoriteTagsProvider(BookmarkVisibility.public);
      await f.container.read(p.notifier).loadMore();
      expect(f.container.read(p).items.length, 3);
      expect(f.container.read(p).cursorLoopDetected, true);
      f.remote.tagError = const AppFailure(AppFailureKind.permissionDenied);
      await f.container.read(p.notifier).refresh();
      await t.pump();
      expect(nf('nf-tag-合成'), findsNothing);
    },
  );
  testWidgets('W1 tag timeout cancels then explicit retry succeeds', (t) async {
    final f = await mountFavorites(t);
    f.remote.tagGate = Completer<PageResult<BookmarkTag>>();
    await t.tap(nf('nf-tag'));
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(f.remote.tagSignals.single!.isCancelled, true);
    final gate = f.remote.tagGate!;
    f.remote.tagGate = null;
    await f.container
        .read(novelFavoriteTagsProvider(BookmarkVisibility.public).notifier)
        .refresh();
    gate.complete(PageResult(items: const [BookmarkTag(name: 'late')]));
    await settleImageWidgets(t);
    expect(nf('nf-tag-合成'), findsOneWidget);
    expect(nf('nf-tag-late'), findsNothing);
  });
  testWidgets('W1 edit rechecks current access and retry opens retained item', (
    t,
  ) async {
    final f = await mountFavorites(t);
    f.remote.hiddenFresh = true;
    await favoriteTap(t, 'nf-edit-810001');
    expect(nf('novel-bookmark-sheet'), findsNothing);
    expect(nf('nf-retry-edit'), findsOneWidget);
    expect(f.remote.verifyIds, isEmpty);
    f.remote.hiddenFresh = false;
    await favoriteTap(t, 'nf-retry-edit');
    expect(nf('novel-bookmark-sheet'), findsOneWidget);
    expect(f.remote.writes, 0);
  });
  testWidgets('W1 editing saves actual tags and scope and refreshes list', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteTap(t, 'nf-edit-810001');
    await t.enterText(nf('novel-bookmark-tags'), '新标签');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    await t.tap(find.text('私密').last);
    await t.pump();
    await favoriteTap(t, 'novel-bookmark-save');
    expect(f.remote.saved('810001').tags, contains('新标签'));
    expect(f.remote.saved('810001').visibility, BookmarkVisibility.private);
    expect(nf('nf-row-810001'), findsNothing);
    expect(f.remote.readIds, ['810001']);
  });
  testWidgets(
    'W1 edit failure preserves draft and retries without discarding tags',
    (t) async {
      final f = await mountFavorites(t);
      await favoriteTap(t, 'nf-edit-810001');
      await t.enterText(nf('novel-bookmark-tags'), '草稿');
      f.remote.failWrite = true;
      await favoriteTap(t, 'novel-bookmark-save');
      expect(nf('novel-bookmark-sheet'), findsOneWidget);
      expect(find.text('草稿'), findsOneWidget);
      f.remote.failWrite = false;
      await favoriteTap(t, 'novel-bookmark-retry');
      expect(f.remote.saved('810001').tags, contains('草稿'));
      expect(f.remote.writes, 2);
    },
  );
  testWidgets('W1 gate change closes confirmation and prevents writes', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteSelect(t);
    await favoriteTap(t, 'nf-remove');
    // Restoration locks all content until confirmed in-memory read finishes.
    f.container.invalidate(contentControlsProvider);
    await t.pump();
    await settleImageWidgets(t);
    expect(nf('nf-confirm-dialog'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'W1 guest preserves login return scope and performs no repository reads',
    (t) async {
      final f = FavoriteFixture()..user = null;
      await mountFavorites(
        t,
        fixture: f,
        visibility: BookmarkVisibility.private,
        tag: '合成 & 空',
      );
      await favoriteTap(t, 'nf-status-action');
      expect(
        find.textContaining('login:/novels/bookmarks?visibility=private&tag='),
        findsOneWidget,
      );
      expect(f.remote.queries, isEmpty);
      expect(f.remote.tagCursors, isEmpty);
    },
  );
  testWidgets(
    'W1 hidden rows load no images or metadata and cannot be selected',
    (t) async {
      final f = FavoriteFixture()..remote.rows = [detailSample(visible: false)];
      await mountFavorites(t, fixture: f);
      expect(f.images.loaded, isEmpty);
      expect(find.text('银月纪事'), findsNothing);
      expect(nf('nf-select'), findsNothing);
      expect(t.widget<IconButton>(nf('nf-edit-810001')).onPressed, isNull);
    },
  );
  testWidgets('W1 empty and detail actions navigate to real destinations', (
    t,
  ) async {
    final f = await mountFavorites(t);
    await favoriteTap(t, 'nf-row-810001');
    expect(find.text('destination:/novels/810001'), findsOneWidget);
    f.remote.rows = [];
    f.router.go('/novels/bookmarks?visibility=private');
    await settleImageWidgets(t);
    await favoriteTap(t, 'nf-status-action');
    expect(find.text('destination:/novels'), findsOneWidget);
  });
  testWidgets(
    'W1 narrow large text selection dialog and tag sheet remain usable',
    (t) async {
      final f = await mountFavorites(t, large: true, dark: true);
      await favoriteSelect(t);
      await favoriteTap(t, 'nf-remove');
      expect(t.takeException(), isNull);
      await favoriteTap(t, 'nf-confirm-cancel');
      await favoriteTap(t, 'nf-cancel-selection');
      await favoriteTap(t, 'nf-tag');
      await favoriteTap(t, 'nf-tag-合成');
      expect(t.takeException(), isNull);
      expect(f.remote.writes, 0);
    },
  );
}

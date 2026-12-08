import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_tags_controller.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';

import '../../../support/bookmark_tags_fakes.dart';
import '../../../support/favorites_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  testWidgets('manager preserves source order scope and actual known counts', (
    t,
  ) async {
    final f = await mountTags(t);
    expect(find.text('5 个标签'), findsOneWidget);
    expect(find.text('按接口顺序'), findsOneWidget);
    expect(find.text('未知计数'), findsOneWidget);
    expect(find.text('0 件 · 公开'), findsNothing);
    expect(
      t.getTopLeft(tagKey('tag-manager-row-夜景')).dy,
      lessThan(t.getTopLeft(tagKey('tag-manager-row-月光')).dy),
    );
    await tagTap(t, 'tag-visibility-private');
    expect(
      f.repository.tagCalls.last.$1.visibility,
      BookmarkVisibility.private,
    );
    await tagTap(t, 'bookmark-tags-new');
    expect(find.text('新增收藏标签'), findsOneWidget);
    expect(
      (f.repository.calls.last.$1 as BookmarksFeedQuery).visibility,
      BookmarkVisibility.private,
    );
  });
  testWidgets(
    'manager loaded search is local and explicit pagination preserves query',
    (t) async {
      final f = await mountTags(
        t,
        works: TagDesignRepository()..pagedTags = true,
      );
      expect(find.text('已加载 2 个标签'), findsOneWidget);
      await t.enterText(tagKey('tag-manager-search'), '未知');
      t.testTextInput.hide();
      await settleImageWidgets(t);
      expect(find.textContaining('已加载标签中没有匹配项'), findsOneWidget);
      expect(f.repository.tagCalls, hasLength(1));
      await tagTap(t, 'tag-manager-more');
      expect(find.text('未知计数'), findsOneWidget);
      expect(find.text('5 个标签'), findsOneWidget);
      await tagTap(t, 'tag-manager-clear');
      expect(find.text('夜景'), findsOneWidget);
    },
  );
  testWidgets(
    'manager initial append and refresh failures preserve recoverable data',
    (t) async {
      final f = await mountTags(
        t,
        works: TagDesignRepository()
          ..failTags = true
          ..pagedTags = true,
      );
      expect(find.text('标签数量暂不可用'), findsOneWidget);
      f.repository.failTags = false;
      await tagTap(t, 'tag-manager-retry');
      f.repository.failTagAppend = true;
      await tagTap(t, 'tag-manager-more');
      expect(find.text('夜景'), findsOneWidget);
      expect(find.text('重试更多标签'), findsOneWidget);
      f.repository.failTagAppend = false;
      await tagTap(t, 'tag-manager-more');
      f.repository.failTags = true;
      await f.container
          .read(
            bookmarkTagsProvider(BookmarkTagsQuery(userId: favoritesUser))
                .notifier,
          )
          .refresh();
      await settleImageWidgets(t);
      expect(find.text('夜景'), findsOneWidget);
      expect(find.text('标签刷新失败'), findsOneWidget);
    },
  );
  testWidgets('tag detail carries encoded name and scope to bookmark query', (
    t,
  ) async {
    final f = await mountTags(t, private: true);
    await tagTap(t, 'tag-manager-row-夜景');
    expect(
      f.repository.calls.last.$1,
      FeedQuery.bookmarks(
        userId: favoritesUser,
        visibility: BookmarkVisibility.private,
        tag: '夜景',
      ),
    );
    expect(find.text('3 件 · 私密'), findsOneWidget);
    await tagTap(t, 'tag-detail-actions');
    expect(find.text('重命名标签'), findsOneWidget);
    expect(find.text('删除标签'), findsOneWidget);
    expect(find.textContaining('尚未接入'), findsOneWidget);
    expect(f.repository.adds, isEmpty);
  });
  testWidgets(
    'long press exposes unavailable global actions without fake writes',
    (t) async {
      final f = await mountTags(t);
      await t.longPress(tagKey('tag-manager-row-夜景'));
      await settleImageWidgets(t);
      final rename = find.ancestor(
        of: find.text('重命名标签'),
        matching: find.byType(ListTile),
      );
      expect(t.widget<ListTile>(rename).enabled, isFalse);
      await tagTap(t, 'tag-actions-close');
      expect(f.repository.adds, isEmpty);
      expect(f.repository.removes, isEmpty);
    },
  );
  testWidgets('add validates blank name whitespace and empty selection', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    await tagTap(t, 'bookmark-tag-create-save');
    expect(find.text('请输入标签名称'), findsOneWidget);
    await t.enterText(tagKey('bookmark-tag-name'), '夜色');
    t.testTextInput.hide();
    await tagTap(t, 'bookmark-tag-create-save');
    expect(find.text('至少选择一件已收藏作品'), findsOneWidget);
    await prepareTag(t, 'two words', [0]);
    await tagTap(t, 'bookmark-tag-create-save');
    expect(find.text('当前收藏接口不能保留标签内空格'), findsOneWidget);
    expect(f.repository.adds, isEmpty);
  });
  testWidgets(
    'creation confirmation cancels without writes and saves actual selected ids',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepareTag(t, '夜色', [0, 1]);
      await tagTap(t, 'bookmark-tag-create-save');
      await t.tap(find.text('取消').last);
      await settleImageWidgets(t);
      expect(f.repository.adds, isEmpty);
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds.map((x) => x.$1), ['favorite-0', 'favorite-1']);
      expect(
        f.repository.adds.every(
          (x) => x.$2 == BookmarkVisibility.public && x.$3.contains('夜色'),
        ),
        isTrue,
      );
      expect(find.text('收藏标签'), findsOneWidget);
    },
  );
  testWidgets(
    'duplicate tag joins existing and already tagged ids need no write',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepareTag(t, '夜景', [0, 1]);
      await tagTap(t, 'bookmark-tag-create-save');
      expect(find.text('已存在同名标签'), findsOneWidget);
      expect(find.text('加入已有标签'), findsOneWidget);
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds.map((x) => x.$1), ['favorite-1']);
    },
  );
  testWidgets(
    'full tag limit preflight can return then unselect only full works',
    (t) async {
      final f = await mountTags(
        t,
        create: true,
        works: TagDesignRepository()..full.add('favorite-0'),
      );
      await prepareTag(t, '夜色', [0, 1, 2]);
      await tagTap(t, 'bookmark-tag-create-save');
      expect(tagKey('tag-limit-dialog'), findsOneWidget);
      expect(f.repository.adds, isEmpty);
      await t.tap(find.text('取消').last);
      await settleImageWidgets(t);
      final label = find.text('合成收藏 0 · 标签已满 10/10');
      await t.scrollUntilVisible(
        label,
        180,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(label, findsOneWidget);
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-unselect-full');
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds.map((x) => x.$1), ['favorite-1', 'favorite-2']);
    },
  );
  testWidgets('already present tag is allowed even at ten tags', (t) async {
    final f = await mountTags(
      t,
      create: true,
      works: TagDesignRepository()..full.add('favorite-0'),
    );
    await prepareTag(t, '夜景', [0]);
    await tagTap(t, 'bookmark-tag-create-save');
    expect(tagKey('tag-limit-dialog'), findsNothing);
    await tagTap(t, 'tag-confirm-add');
    expect(f.repository.adds, isEmpty);
  });
  testWidgets('all full unselection exits modal without empty tag creation', (
    t,
  ) async {
    final f = await mountTags(
      t,
      create: true,
      works: TagDesignRepository()..full.add('favorite-0'),
    );
    await prepareTag(t, '夜色', [0]);
    await tagTap(t, 'bookmark-tag-create-save');
    await tagTap(t, 'tag-unselect-full');
    expect(tagKey('tag-confirm-dialog'), findsNothing);
    expect(find.textContaining('已选 0 项'), findsOneWidget);
    expect(f.repository.adds, isEmpty);
  });
  testWidgets(
    'preflight failure preserves name and selection for explicit retry',
    (t) async {
      final f = await mountTags(
        t,
        create: true,
        works: TagDesignRepository()..failDetail = true,
      );
      await prepareTag(t, '夜色', [0]);
      await tagTap(t, 'bookmark-tag-create-save');
      expect(find.textContaining('暂不可读取'), findsOneWidget);
      expect(find.text('夜色'), findsOneWidget);
      expect(f.repository.adds, isEmpty);
      f.repository.failDetail = false;
      await tagTap(t, 'tag-reconcile');
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds, hasLength(1));
    },
  );
  testWidgets('partial add failure retries only remaining ids', (t) async {
    final f = await mountTags(
      t,
      create: true,
      works: TagDesignRepository()..failAdd.add('favorite-1'),
    );
    await prepareTag(t, '夜色', [0, 1, 2]);
    await tagTap(t, 'bookmark-tag-create-save');
    await tagTap(t, 'tag-confirm-add');
    expect(find.textContaining('已选 1 项'), findsOneWidget);
    expect(f.repository.adds.map((x) => x.$1), [
      'favorite-0',
      'favorite-1',
      'favorite-2',
    ]);
    f.repository.failAdd.clear();
    await tagTap(t, 'bookmark-tag-create-save');
    await tagTap(t, 'tag-confirm-add');
    expect(f.repository.adds.map((x) => x.$1), [
      'favorite-0',
      'favorite-1',
      'favorite-2',
      'favorite-1',
    ]);
  });
  testWidgets(
    'unknown add result disables writes until explicit read-only reconciliation',
    (t) async {
      final f = await mountTags(
        t,
        create: true,
        works: TagDesignRepository()..unknownAdd.add('favorite-0'),
      );
      await prepareTag(t, '夜色', [0]);
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      expect(
        t.widget<TextButton>(tagKey('bookmark-tag-create-save')).onPressed,
        isNull,
      );
      expect(t.widget<TextField>(tagKey('bookmark-tag-name')).enabled, isFalse);
      await tagTap(t, 'tag-reconcile');
      expect(f.repository.adds, hasLength(1));
      f.repository.failAfterWriteDetail = false;
      await tagTap(t, 'tag-reconcile');
      expect(f.repository.adds, hasLength(1));
      expect(find.text('收藏标签'), findsOneWidget);
    },
  );
  testWidgets(
    'visibility change after preflight prevents writes to moved bookmarks',
    (t) async {
      final f = await mountTags(
        t,
        create: true,
        works: TagDesignRepository()
          ..changeVisibilityAfterPreflight = 'favorite-0',
      );
      await prepareTag(t, '夜色', [0]);
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds, isEmpty);
      expect(find.textContaining('已选 1 项'), findsOneWidget);
    },
  );
  for (final repoChange in [false, true]) {
    testWidgets(
      '${repoChange ? 'repository' : 'account'} change invalidates detail without requesting old tag for new scope',
      (t) async {
        final f = await mountTags(t);
        await tagTap(t, 'tag-manager-row-夜景');
        final old = f.repository;
        final before = old.calls.length;
        final replacement = TagDesignRepository();
        if (repoChange) {
          f.changeRepository(replacement);
        } else {
          f.changeAccount();
        }
        await settleImageWidgets(t);
        expect(find.text('账号或收藏来源已变化，请返回重新打开。'), findsOneWidget);
        expect(old.calls.length, before);
        expect(replacement.calls, isEmpty);
      },
    );
    testWidgets(
      '${repoChange ? 'repository' : 'account'} change during tag write stops remaining selected ids',
      (t) async {
        final f = await mountTags(t, create: true);
        final old = f.repository, gate = Completer<void>();
        old.addGate = gate;
        await prepareTag(t, '夜色', [0, 1]);
        await tagTap(t, 'bookmark-tag-create-save');
        await t.tap(tagKey('tag-confirm-add'));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(old.adds.map((x) => x.$1), ['favorite-0']);
        if (repoChange) {
          f.changeRepository(TagDesignRepository());
        } else {
          f.changeAccount();
        }
        await settleImageWidgets(t);
        gate.complete();
        await settleImageWidgets(t);
        expect(old.adds.map((x) => x.$1), ['favorite-0']);
        expect(find.text('夜色'), findsNothing);
      },
    );
    testWidgets(
      '${repoChange ? 'repository' : 'account'} change closes tag menus and create confirmation',
      (t) async {
        final f = await mountTags(t);
        void change(TagsFixture target) {
          if (repoChange) {
            target.changeRepository(TagDesignRepository());
          } else {
            target.changeAccount();
          }
        }

        await t.longPress(tagKey('tag-manager-row-夜景'));
        await settleImageWidgets(t);
        change(f);
        await settleImageWidgets(t);
        expect(tagKey('tag-actions'), findsNothing);
        await f.dispose(t);
        final second = await mountTags(t);
        await tagTap(t, 'bookmark-tags-new');
        await prepareTag(t, '夜景', [0]);
        await tagTap(t, 'bookmark-tag-create-save');
        expect(tagKey('tag-confirm-dialog'), findsOneWidget);
        change(second);
        await settleImageWidgets(t);
        expect(tagKey('tag-confirm-dialog'), findsNothing);
        expect(find.text('夜景'), findsNothing);
      },
    );
    testWidgets(
      '${repoChange ? 'repository' : 'account'} replacement stops a late preflight before any write',
      (t) async {
        final f = await mountTags(t, create: true), old = f.repository;
        final gate = Completer<void>();
        old.detailGate = gate;
        await prepareTag(t, '夜色', [0, 1]);
        await t.tap(tagKey('bookmark-tag-create-save'));
        await t.pump();
        await t.pump();
        if (repoChange) {
          f.changeRepository(TagDesignRepository());
        } else {
          f.changeAccount();
        }
        await settleImageWidgets(t);
        gate.complete();
        await settleImageWidgets(t);
        expect(old.adds, isEmpty);
        expect(old.reads.keys, ['favorite-0']);
        expect(tagKey('tag-confirm-dialog'), findsNothing);
      },
    );
  }
  testWidgets('hidden full artwork does not leak its title in limit dialog', (
    t,
  ) async {
    final f = TagsFixture(works: TagDesignRepository()..full.add('favorite-0'));
    f.local.value = LocalContentControls(
      rules: [
        HiddenContentRule(kind: HiddenContentKind.artwork, value: 'favorite-0'),
      ],
    );
    await f.mount(t, create: true);
    addTearDown(() => f.dispose(t));
    await prepareTag(t, '夜色', [0]);
    await tagTap(t, 'bookmark-tag-create-save');
    expect(find.text('合成收藏 0'), findsNothing);
    expect(find.text('已隐藏的作品 · 10/10'), findsOneWidget);
  });
  testWidgets(
    'failed selected snapshots survive an empty feed refresh and retry only failures',
    (t) async {
      final f = await mountTags(
        t,
        create: true,
        works: TagDesignRepository()
          ..emptyFeedAfterAdd = true
          ..failAdd.add('favorite-1'),
      );
      await prepareTag(t, '夜色', [0, 1, 2]);
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      final query = FeedQuery.bookmarks(userId: favoritesUser);
      await f.container.read(artworkFeedProvider(query).notifier).refresh();
      await settleImageWidgets(t);
      expect(f.container.read(artworkFeedProvider(query)).items, isEmpty);
      expect(tagKey('bookmark-select-favorite-1'), findsOneWidget);
      expect(tagKey('bookmark-select-favorite-0'), findsNothing);
      f.repository.failAdd.clear();
      await tagTap(t, 'bookmark-tag-create-save');
      await tagTap(t, 'tag-confirm-add');
      expect(f.repository.adds.map((x) => x.$1), [
        'favorite-0',
        'favorite-1',
        'favorite-2',
        'favorite-1',
      ]);
    },
  );
  testWidgets('switching visibility clears selection but keeps name draft', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    await prepareTag(t, '夜色', [0]);
    await tagTap(t, 'tag-visibility-private');
    expect(find.textContaining('已选 0 项'), findsOneWidget);
    expect(find.text('夜色'), findsOneWidget);
    expect(
      (f.repository.calls.last.$1 as BookmarksFeedQuery).visibility,
      BookmarkVisibility.private,
    );
  });
  testWidgets('signed out manager cannot create or expose private tag data', (
    t,
  ) async {
    final f = TagsFixture()..user = null;
    await f.mount(t, private: true);
    addTearDown(() => f.dispose(t));
    expect(t.widget<IconButton>(tagKey('bookmark-tags-new')).onPressed, isNull);
    expect(f.repository.tagCalls, isEmpty);
  });
  for (final landscape in [false, true]) {
    testWidgets(
      '${landscape ? 'landscape' : 'large text keyboard'} create confirm remains reachable',
      (t) async {
        final f = await mountTags(
          t,
          create: true,
          large: !landscape,
          landscape: landscape,
          keyboard: landscape ? 0 : 140,
        );
        await prepareTag(t, '夜景', [0, 1]);
        await tagTap(t, 'bookmark-tag-create-save');
        await tagTap(t, 'tag-confirm-add');
        expect(f.repository.adds.map((x) => x.$1), ['favorite-1']);
        expect(t.takeException(), isNull);
      },
    );
  }
}

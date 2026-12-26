import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_display.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/comments_fakes.dart';

void main() {
  late CommentsFixture f;
  setUp(() => f = CommentsFixture());
  tearDown(() => f.close());
  Finder k(String key) => find.byKey(ValueKey(key));
  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.pump();
    if (finder.hitTestable().evaluate().isEmpty) await t.ensureVisible(finder);
    await t.tap(finder);
    await settleComments(t);
  }

  Future<void> open(WidgetTester t) => tap(t, k('comment-open-composer'));

  testWidgets(
    'work context and replies retain resource routes and real counts',
    (t) async {
      await f.mount(t);
      expect(find.text('6,603'), findsOneWidget);
      expect(k('comment-preview-1'), findsOneWidget);
      expect(
        f.repository.reads.where((r) => r.$1 == firstReplyQuery).length,
        1,
      );
      await tap(t, k('comment-replies-1'));
      expect(find.text('回复'), findsWidgets);
      expect(
        f.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/artworks/100000001/comments/1/replies',
      );
    },
  );

  testWidgets('display draft cancel reset and apply are separate', (t) async {
    await f.mount(t);
    await tap(t, find.byTooltip('评论显示'));
    await tap(
      t,
      find.descendant(
        of: k('comment-only-replies'),
        matching: find.byType(AppSwitch),
      ),
    );
    await tap(t, find.text('取消'));
    expect(
      f.container.read(commentDisplayProvider(commentsQuery)).onlyReplies,
      isFalse,
    );
    await tap(t, find.byTooltip('评论显示'));
    await tap(
      t,
      find.descendant(
        of: k('comment-only-replies'),
        matching: find.byType(AppSwitch),
      ),
    );
    await tap(t, find.text('应用'));
    expect(
      f.container.read(commentDisplayProvider(commentsQuery)).onlyReplies,
      isTrue,
    );
    expect(k('comment-2'), findsNothing);
    expect(find.text('筛选仅作用于已加载的评论'), findsOneWidget);
    await tap(t, find.byTooltip('评论显示'));
    await tap(t, find.text('重置'));
    await tap(t, find.text('应用'));
    expect(
      f.container.read(commentDisplayProvider(commentsQuery)).onlyReplies,
      isFalse,
    );
  });

  testWidgets('author and stamp filters do not manufacture remote sorting', (
    t,
  ) async {
    f.repository.items[commentsQuery]!.add(
      const Comment(
        id: '5',
        author: Artist(name: '合成表情作者'),
        text: '',
        stamp: CommentStamp(id: '101'),
      ),
    );
    await f.mount(t);
    await tap(t, k('comment-filter-author'));
    expect(k('comment-1'), findsOneWidget);
    expect(k('comment-2'), findsNothing);
    await tap(t, k('comment-filter-stamps'));
    expect(k('comment-5'), findsOneWidget);
    expect(k('comment-1'), findsNothing);
    expect(f.repository.reads.where((r) => r.$1 == commentsQuery).length, 1);
  });

  testWidgets('filtered empty page keeps append retry and source order', (
    t,
  ) async {
    f.repository.nextPages[commentsQuery] = const [
      Comment(
        id: '6',
        author: Artist(name: '合成表情作者'),
        text: '',
        stamp: CommentStamp(id: '102'),
      ),
    ];
    await f.mount(t);
    await tap(t, k('comment-filter-stamps'));
    expect(find.text('已加载的评论中没有符合条件的内容'), findsOneWidget);
    f.repository.failMore = true;
    await tap(t, find.text('加载更多评论'));
    expect(
      f.container.read(commentsProvider(commentsQuery)).loadMoreError,
      isNotNull,
    );
    f.repository.failMore = false;
    await tap(t, find.text('加载更多评论'));
    expect(k('comment-6'), findsOneWidget);
    expect(
      f.container.read(commentsProvider(commentsQuery)).items.map((c) => c.id),
      ['1', '2', '3', '4', '6'],
    );
  });

  testWidgets('collapsed reply previews make no request and retry is local', (
    t,
  ) async {
    f.container
        .read(commentDisplayProvider(commentsQuery).notifier)
        .apply(const CommentDisplay(expandReplies: false));
    await f.mount(t);
    expect(f.repository.reads.where((r) => r.$1.parentId != null), isEmpty);
    f.repository.failures.add(firstReplyQuery);
    await tap(t, find.byTooltip('评论显示'));
    await tap(
      t,
      find.descendant(
        of: k('comment-expand-replies'),
        matching: find.byType(AppSwitch),
      ),
    );
    await tap(t, find.text('应用'));
    expect(find.text('回复加载失败，重试'), findsOneWidget);
    f.repository.failures.clear();
    await tap(t, find.text('回复加载失败，重试'));
    expect(find.text('冷暖的对比太绝了，盔甲的反光也很有质感。'), findsOneWidget);
  });

  testWidgets(
    'root and reply drafts survive closing without duplicate writes',
    (t) async {
      await f.mount(t);
      await open(t);
      await t.enterText(k('comment-input'), '主评论草稿');
      await tap(t, find.text('取消'));
      await tap(t, k('comment-reply-1'));
      await t.enterText(k('comment-input'), '回复草稿');
      await tap(t, find.text('取消'));
      expect(
        f.container.read(commentSubmissionProvider(commentsQuery)).draft.text,
        '主评论草稿',
      );
      expect(
        f.container.read(commentSubmissionProvider(firstReplyQuery)).draft.text,
        '回复草稿',
      );
      await open(t);
      expect(t.widget<TextField>(k('comment-input')).controller!.text, '主评论草稿');
      expect(f.repository.writes, 0);
    },
  );

  testWidgets('removing reply target restores the separate root draft', (
    t,
  ) async {
    f.container
        .read(commentSubmissionProvider(commentsQuery).notifier)
        .setDraft(const CommentDraft(text: 'root'));
    await f.mount(t);
    await tap(t, k('comment-reply-1'));
    await t.enterText(k('comment-input'), 'reply');
    await tap(t, k('comment-reply-target'));
    expect(t.widget<TextField>(k('comment-input')).controller!.text, 'root');
    await tap(t, k('comment-submit'));
    expect(f.repository.lastWriteQuery, commentsQuery);
    expect(
      f.container.read(commentSubmissionProvider(firstReplyQuery)).draft.text,
      'reply',
    );
  });

  testWidgets('reply submission uses the parent and confirms the new result', (
    t,
  ) async {
    await f.mount(t);
    await tap(t, k('comment-reply-1'));
    await t.enterText(k('comment-input'), '合成回复内容');
    await tap(t, k('comment-submit'));
    expect(f.repository.lastWriteQuery, firstReplyQuery);
    expect(f.repository.writes, 1);
    expect(find.text('评论已发送'), findsOneWidget);
    expect(t.widget<TextField>(k('comment-input')).controller!.text, isEmpty);
  });

  testWidgets(
    'character display counts graphemes and does not invent a 140 limit',
    (t) async {
      await f.mount(t);
      await open(t);
      await t.enterText(
        k('comment-input'),
        List.filled(150, '👨‍👩‍👧').join(),
      );
      await t.pump();
      expect(find.text('150 个字符'), findsOneWidget);
      expect(
        f.container
            .read(commentSubmissionProvider(commentsQuery))
            .draft
            .isValid,
        isTrue,
      );
    },
  );

  testWidgets('guest entry reaches login without submitting', (t) async {
    f.close();
    f = CommentsFixture(guest: true);
    await f.mount(t);
    await open(t);
    expect(find.text('synthetic-login'), findsOneWidget);
    expect(f.repository.writes, 0);
  });

  testWidgets('stamp picker restores the prior artwork text draft', (t) async {
    await f.mount(t);
    await open(t);
    await t.enterText(k('comment-input'), '保留插画草稿');
    expect(k('comment-stamps'), findsNothing);
    await tap(t, k('comment-stamp-picker'));
    expect(find.text('表情 101'), findsOneWidget);
    await tap(t, find.text('表情 101'));
    expect(k('comment-stamps'), findsNothing);
    expect(f.repository.writes, 0);
    await tap(t, find.text('改为文字'));
    expect(t.widget<TextField>(k('comment-input')).controller!.text, '保留插画草稿');
    expect(
      f.container.read(commentSubmissionProvider(commentsQuery)).draft.text,
      '保留插画草稿',
    );
  });

  testWidgets(
    'more menu copies content and leaves unsupported reporting disabled',
    (t) async {
      await f.mount(t);
      await tap(t, k('comment-more-1'));
      expect(t.widget<InkWell>(k('comment-menu-report')).onTap, isNull);
      await tap(t, k('comment-menu-copy'));
      expect(f.actions.copies, [f.repository.items[commentsQuery]!.first.text]);
      expect(find.text('评论已复制'), findsOneWidget);
    },
  );

  testWidgets(
    'copy failure and late account result never report false success',
    (t) async {
      f.actions.fail = true;
      await f.mount(t);
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-copy'));
      expect(find.text('复制失败，请重试'), findsOneWidget);
      ScaffoldMessenger.of(t.element(k('comments-list'))).clearSnackBars();
      f.actions.fail = false;
      f.actions.pending = Completer<void>();
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-copy'));
      f.container.read(commentsScopeProvider.notifier).change();
      await settleComments(t);
      f.actions.pending!.complete();
      await settleComments(t);
      expect(find.text('评论已复制'), findsNothing);
    },
  );

  testWidgets(
    'local hide persists only on success and supports reveal and undo',
    (t) async {
      f.local.failWrite = true;
      await f.mount(t);
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-hide'));
      expect(find.text('本机规则保存失败，请重试'), findsOneWidget);
      expect(f.local.value.rules, isEmpty);
      f.local.failWrite = false;
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-hide'));
      expect(find.text('此作者已在本机屏蔽'), findsWidgets);
      expect(f.local.value.rules.single.value, '900001');
      await tap(t, find.text('显示本条评论').first);
      expect(k('comment-more-1'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      // Remove through the same explicit menu; undo restores the previous rule.
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-hide'));
      expect(f.local.value.rules, isEmpty);
      await tap(t, find.text('撤销'));
      expect(f.local.value.rules.single.value, '900001');
    },
  );

  testWidgets(
    'account change closes composer and clears drafts and display choices',
    (t) async {
      await f.mount(t);
      await tap(t, k('comment-filter-author'));
      await open(t);
      await t.enterText(k('comment-input'), '旧身份草稿');
      f.container.read(commentsScopeProvider.notifier).change();
      await settleComments(t);
      expect(k('comment-composer-sheet'), findsNothing);
      expect(
        f.container.read(commentSubmissionProvider(commentsQuery)).draft.text,
        isEmpty,
      );
      expect(
        f.container.read(commentDisplayProvider(commentsQuery)).filter,
        CommentFilter.all,
      );
      expect(f.repository.writes, 0);
    },
  );

  testWidgets(
    'copy feedback clears the composer by sixteen pixels with a safe inset',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(t.view.reset);
      await f.mount(t);
      await tap(t, k('comment-more-1'));
      await tap(t, k('comment-menu-copy'));
      final panel = find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first;
      expect(
        t.getRect(panel).bottom,
        closeTo(t.getRect(k('comment-input-bar')).top - 16, 1),
      );
      await open(t);
      expect(k('comment-composer-sheet'), findsOneWidget);
    },
  );

  testWidgets(
    'repository replacement dismisses stale settings and more actions',
    (t) async {
      await f.mount(t);
      await tap(t, find.byTooltip('评论显示'));
      final replacement = CommentsRepositoryFixture();
      f.container.updateOverrides([
        commentRepositoryProvider.overrideWithValue(replacement),
        commentWriteAccessProvider.overrideWith((ref, query) => true),
        commentWorkContextProvider.overrideWith((ref, query) => f.work),
        commentActionsProvider.overrideWithValue(f.actions),
        currentUserIdProvider.overrideWithValue('200000001'),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-comments',
            accountEpoch: ref.watch(commentsScopeProvider),
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(f.local),
      ]);
      await settleComments(t);
      expect(k('comment-display-sheet'), findsNothing);
    },
  );

  testWidgets('uncertain draft uses one sheet and explicit acknowledgement', (
    t,
  ) async {
    f.repository.writeFailure = AppFailureKind.timeout;
    await f.mount(t);
    await open(t);
    await t.enterText(k('comment-input'), '不明结果');
    await tap(t, k('comment-submit'));
    await tap(t, find.text('结束核对'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(t.widget<TextField>(k('comment-input')).enabled, isFalse);
    await tap(t, find.text('保留草稿，结束核对'));
    expect(t.widget<TextField>(k('comment-input')).enabled, isTrue);
    expect(f.repository.writes, 1);
  });

  testWidgets('novel comments use novel reply identity', (t) async {
    f.close();
    f = CommentsFixture(query: const CommentQuery.novel('100000001'));
    f.repository.items[f.query] = [
      const Comment(
        id: '8',
        author: Artist(id: '900008', name: '合成小说读者'),
        text: '小说留言',
      ),
    ];
    await f.mount(t);
    await tap(t, k('comment-reply-8'));
    await t.enterText(k('comment-input'), '小说回复');
    await tap(t, k('comment-submit'));
    expect(
      f.repository.lastWriteQuery,
      const CommentQuery.novel('100000001', parentId: '8'),
    );
  });

  testWidgets(
    'narrow dark large text and keyboard keep editing and cancellation reachable',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      t.view.viewInsets = const FakeViewPadding(bottom: 240);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await f.mount(t, dark: true);
      await open(t);
      await t.enterText(k('comment-input'), '小屏幕');
      await tap(t, k('comment-submit'));
      expect(f.repository.writes, 1);
      await tap(t, find.text('取消'));
      expect(k('comment-composer-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}

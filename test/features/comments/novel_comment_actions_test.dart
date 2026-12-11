import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_display.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';

import '../../support/comments_fakes.dart';
import '../../support/content_fakes.dart';
import '../../support/novel_comments_fakes.dart';
import '../../support/novel_detail_fakes.dart';

void main() {
  late NovelCommentsFixture f;
  setUp(() => f = NovelCommentsFixture());
  Future<void> setup(
    WidgetTester t, {
    bool large = false,
    bool dark = false,
  }) async {
    addTearDown(() => f.dispose(t));
    await f.mount(t, large: large, dark: dark);
  }

  Future<void> menu(WidgetTester t, [String id = '1']) =>
      ncTap(t, 'comment-more-$id');
  Future<void> confirm(WidgetTester t) async {
    await menu(t);
    await ncTap(t, 'comment-menu-hide');
    expect(nc('nc-hide-dialog'), findsOneWidget);
  }

  Future<void> picker(WidgetTester t, {String? text = '保留这段文字'}) async {
    await ncTap(t, 'comment-open-composer');
    if (text != null) await t.enterText(nc('comment-input'), text);
    await ncTap(t, 'nc-expression-picker');
    await ncTap(t, 'nc-stamp-tab');
  }

  final rule = HiddenContentRule(
    kind: HiddenContentKind.artist,
    value: '900002',
    label: '月见里',
  );
  void change(String kind) {
    switch (kind) {
      case 'account':
        f.epoch++;
        f.container.invalidate(artworkAccountScopeProvider);
      case 'user':
        f.user = '200000009';
        f.container.invalidate(currentUserIdProvider);
      case 'comments':
        f.comments = NovelCommentsRemote();
        f.container.invalidate(commentRepositoryProvider);
      case 'novels':
        f.novels = DetailRemote();
        f.container.invalidate(novelRepositoryProvider);
      case 'actions':
        f.actions = CommentActionsFixture();
        f.container.invalidate(commentActionsProvider);
      case 'local':
        f.local = SyntheticContentControls();
        f.container.invalidate(contentControlsRepositoryProvider);
    }
  }

  testWidgets('X1 actions own menu only offers copy and unavailable deletion', (
    t,
  ) async {
    f.comments.items[ncQuery] = [ncComment('self', text: '自己的合成评论')];
    await setup(t);
    await menu(t, 'self');
    expect(nc('comment-menu-report'), findsNothing);
    expect(nc('comment-menu-hide'), findsNothing);
    expect(t.widget<InkWell>(nc('comment-menu-delete')).onTap, isNull);
    expect(find.text('删除评论暂未接入'), findsOneWidget);
    await ncTap(t, 'comment-menu-copy');
    expect(f.actions!.copies, ['自己的合成评论']);
    expect(nc('comment-self'), findsOneWidget);
    expect(f.comments.attempts, 0);
  });

  testWidgets(
    'X1 actions other menu confirms local scope and cancel writes nothing',
    (t) async {
      await setup(t);
      await menu(t);
      expect(nc('comment-menu-delete'), findsNothing);
      expect(t.widget<InkWell>(nc('comment-menu-report')).onTap, isNull);
      await ncTap(t, 'comment-menu-hide');
      expect(nc('comment-more-sheet'), findsNothing);
      expect(find.text('本地屏蔽月见里？'), findsOneWidget);
      expect(find.textContaining('当前账号在这台设备中'), findsOneWidget);
      expect(f.local.writes, 0);
      await ncTap(t, 'nc-hide-cancel');
      expect(f.local.writes, 0);
      expect(nc('comment-1'), findsOneWidget);
      expect(f.comments.attempts, 0);
    },
  );

  testWidgets(
    'X1 actions unknown author cannot be mistaken for the guest owner',
    (t) async {
      f.user = null;
      f.comments.items[ncQuery] = [
        const Comment(
          id: 'unknown',
          author: Artist(name: ''),
          text: '匿名合成正文',
        ),
      ];
      await setup(t);
      await menu(t, 'unknown');
      expect(nc('comment-menu-delete'), findsNothing);
      expect(t.widget<InkWell>(nc('comment-menu-hide')).onTap, isNull);
      expect(t.widget<InkWell>(nc('comment-menu-copy')).onTap, isNotNull);
    },
  );

  testWidgets('X1 actions stamp-only comments cannot copy a body', (t) async {
    f.comments.items[ncQuery] = [ncComment('stamp', text: '', stamp: '101')];
    await setup(t);
    await menu(t, 'stamp');
    expect(t.widget<InkWell>(nc('comment-menu-copy')).onTap, isNull);
    expect(f.actions!.copies, isEmpty);
  });

  testWidgets('X1 actions unavailable comments never copy a deleted body', (
    t,
  ) async {
    f.comments.items[ncQuery] = [ncComment('deleted', text: '')];
    await setup(t);
    await menu(t, 'deleted');
    expect(t.widget<InkWell>(nc('comment-menu-copy')).onTap, isNull);
    expect(f.actions!.copies, isEmpty);
  });

  testWidgets('X1 actions missing platform adapter disables copying', (
    t,
  ) async {
    f.actions = null;
    await setup(t);
    await menu(t);
    expect(t.widget<InkWell>(nc('comment-menu-copy')).onTap, isNull);
  });

  testWidgets(
    'X1 actions clipboard failure preserves comments and permits explicit retry',
    (t) async {
      f.actions!.fail = true;
      await setup(t);
      await menu(t);
      await ncTap(t, 'comment-menu-copy');
      expect(find.text('复制失败，请重试'), findsOneWidget);
      f.actions!.fail = false;
      await menu(t);
      await ncTap(t, 'comment-menu-copy');
      expect(f.actions!.copies.length, 2);
      expect(find.text('评论已复制'), findsOneWidget);
    },
  );

  testWidgets(
    'X1 actions copy has a bounded wait and ignores late completion',
    (t) async {
      f.actions!.pending = Completer<void>();
      await setup(t);
      await menu(t);
      await ncTap(t, 'comment-menu-copy');
      await menu(t);
      expect(nc('comment-more-sheet'), findsNothing);
      await t.pump(const Duration(seconds: 21));
      await settleComments(t);
      expect(find.text('复制失败，请重试'), findsOneWidget);
      f.actions!.pending!.complete();
      await settleComments(t);
      expect(find.text('评论已复制'), findsNothing);
      expect(f.actions!.copies.length, 1);
    },
  );

  for (final kind in [
    'account',
    'user',
    'comments',
    'novels',
    'actions',
    'local',
  ]) {
    testWidgets(
      'X1 actions $kind change closes the local confirmation without writing',
      (t) async {
        await setup(t);
        final old = f.local;
        await confirm(t);
        change(kind);
        await settleComments(t);
        expect(nc('nc-hide-dialog'), findsNothing);
        expect(old.writes, 0);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/novels/810001/comments',
        );
        expect(t.takeException(), isNull);
      },
    );
    testWidgets('X1 actions $kind change suppresses late clipboard feedback', (
      t,
    ) async {
      final old = f.actions!;
      old.pending = Completer<void>();
      await setup(t);
      await menu(t);
      await ncTap(t, 'comment-menu-copy');
      change(kind);
      await settleComments(t);
      old.pending!.complete();
      await settleComments(t);
      expect(find.text('评论已复制'), findsNothing);
      expect(find.text('复制失败，请重试'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'X1 actions content gate closes menu and suppresses late copy feedback',
    (t) async {
      await setup(t);
      await menu(t);
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(kind: HiddenContentKind.artist, value: '810100'),
          );
      await settleComments(t);
      expect(nc('comment-more-sheet'), findsNothing);
      expect(nc('comments-list'), findsNothing);
      expect(nc('nc-gated-back'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('X1 actions gate closing during a copy never reports success', (
    t,
  ) async {
    f.actions!.pending = Completer<void>();
    await setup(t);
    await menu(t);
    await ncTap(t, 'comment-menu-copy');
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artist, value: '810100'),
        );
    await settleComments(t);
    f.actions!.pending!.complete();
    await settleComments(t);
    expect(find.text('评论已复制'), findsNothing);
    expect(nc('nc-gated-back'), findsOneWidget);
  });

  testWidgets(
    'X1 actions successful local hide changes visibility and can be undone',
    (t) async {
      await setup(t);
      await confirm(t);
      await ncTap(t, 'nc-hide-confirm');
      expect(f.local.value.rules, contains(rule));
      expect(nc('nc-hide-dialog'), findsNothing);
      expect(find.text('月光和旧书铺的意象太美了，等下一章。'), findsNothing);
      await t.tap(find.text('撤销'));
      await settleComments(t);
      expect(f.local.value.rules, isEmpty);
      expect(find.text('月光和旧书铺的意象太美了，等下一章。'), findsOneWidget);
      expect(f.comments.attempts, 0);
    },
  );

  testWidgets(
    'X1 actions local failure keeps confirmation and retries only that write',
    (t) async {
      f.local.failWrite = true;
      await setup(t);
      await confirm(t);
      await ncTap(t, 'nc-hide-confirm');
      expect(nc('nc-hide-dialog'), findsOneWidget);
      expect(nc('nc-hide-error'), findsOneWidget);
      expect(f.local.value.rules, isEmpty);
      expect(find.text('月光和旧书铺的意象太美了，等下一章。'), findsOneWidget);
      f.local.failWrite = false;
      await ncTap(t, 'nc-hide-confirm');
      expect(f.local.writes, 2);
      expect(f.local.value.rules, contains(rule));
    },
  );

  testWidgets('X1 actions repeated confirm is suppressed while saving', (
    t,
  ) async {
    final gate = Completer<void>();
    f.local.beforeWrite = () => gate.future;
    await setup(t);
    await confirm(t);
    await ncTap(t, 'nc-hide-confirm');
    expect(f.local.writes, 1);
    expect(t.widget<FilledButton>(nc('nc-hide-confirm')).onPressed, isNull);
    await t.tap(nc('nc-hide-confirm'));
    await t.pump();
    expect(f.local.writes, 1);
    gate.complete();
    await settleComments(t);
    expect(f.local.value.rules, contains(rule));
  });

  testWidgets(
    'X1 actions stale local completion cannot alter the replacement account',
    (t) async {
      final gate = Completer<void>();
      final old = f.local;
      old.beforeWrite = () => gate.future;
      await setup(t);
      await confirm(t);
      await ncTap(t, 'nc-hide-confirm');
      change('local');
      change('account');
      await settleComments(t);
      gate.complete();
      await settleComments(t);
      expect(nc('nc-hide-dialog'), findsNothing);
      expect(f.container.read(contentControlsProvider).value.rules, isEmpty);
      expect(f.local.writes, 0);
      expect(find.text('本机屏蔽已更新'), findsNothing);
    },
  );

  testWidgets(
    'X1 actions concurrent existing rule is not saved or offered for undo twice',
    (t) async {
      await setup(t);
      await confirm(t);
      await f.container.read(contentControlsProvider.notifier).addRule(rule);
      await settleComments(t);
      await ncTap(t, 'nc-hide-confirm');
      expect(f.local.writes, 1);
      expect(find.text('本机屏蔽已更新'), findsNothing);
      expect(f.local.value.rules, contains(rule));
    },
  );

  testWidgets(
    'X1 actions failed undo retains the stored rule and reports failure',
    (t) async {
      await setup(t);
      await confirm(t);
      await ncTap(t, 'nc-hide-confirm');
      f.local.failWrite = true;
      await t.tap(find.text('撤销'));
      await settleComments(t);
      expect(f.local.value.rules, contains(rule));
      expect(find.text('本机规则保存失败，请重试'), findsOneWidget);
    },
  );

  testWidgets('X1 actions changing user invalidates an old undo callback', (
    t,
  ) async {
    await setup(t);
    await confirm(t);
    await ncTap(t, 'nc-hide-confirm');
    final undo = t.widget<SnackBar>(find.byType(SnackBar)).action!.onPressed;
    change('user');
    await settleComments(t);
    final before = f.local.writes;
    undo();
    await settleComments(t);
    expect(f.local.writes, before);
  });

  testWidgets(
    'X1 actions author filter includes only loaded author comments and their replies',
    (t) async {
      f.comments.items[ncQuery]![2] = const Comment(
        id: '3',
        author: Artist(id: '810100', name: 'SikeP'),
        text: '作者正文',
        hasReplies: true,
      );
      f.comments.items[const CommentQuery.novel('810001', parentId: '3')] = [
        ncComment('31', author: '900002', text: '回复作者', parent: '3'),
      ];
      await setup(t);
      await ncTap(t, 'comment-filter-author');
      expect(nc('comment-1'), findsNothing);
      expect(nc('comment-3'), findsOneWidget);
      expect(find.text('回复作者'), findsOneWidget);
      final reads = f.comments.reads.length;
      await ncTap(t, 'nc-view-all');
      expect(nc('comment-1'), findsOneWidget);
      expect(
        f.container.read(commentDisplayProvider(ncQuery)).filter,
        CommentFilter.all,
      );
      expect(f.comments.reads.where((r) => r.$1 == ncQuery).length, 1);
      expect(f.comments.reads.length, greaterThanOrEqualTo(reads));
    },
  );

  testWidgets(
    'X1 actions stamp filter preserves cursor errors and view-all clears only filters',
    (t) async {
      f.comments.items[ncQuery] = [ncComment('plain', text: '普通文字❤️')];
      f.comments.nextPages[ncQuery] = [
        ncComment('stamp', text: '', stamp: '101'),
      ];
      f.comments.failMore = true;
      await setup(t);
      f.container
          .read(commentDisplayProvider(ncQuery).notifier)
          .apply(
            const CommentDisplay(
              filter: CommentFilter.stamps,
              expandReplies: false,
            ),
          );
      await settleComments(t);
      expect(nc('comment-plain'), findsNothing);
      expect(find.text('当前仅筛选已加载的贴图评论。'), findsOneWidget);
      await t.tap(find.text('加载更多评论'));
      await settleComments(t);
      expect(find.text('加载更多失败 · 点击重试'), findsOneWidget);
      f.comments.failMore = false;
      await t.tap(find.text('加载更多失败 · 点击重试'));
      await settleComments(t);
      expect(nc('comment-stamp'), findsOneWidget);
      await ncTap(t, 'nc-view-all');
      expect(nc('comment-plain'), findsOneWidget);
      expect(nc('comment-stamp'), findsOneWidget);
      expect(
        f.container.read(commentDisplayProvider(ncQuery)).expandReplies,
        isFalse,
      );
      expect(
        f.comments.reads.where((r) => r.$1 == ncQuery && r.$2 == null).length,
        1,
      );
    },
  );

  testWidgets(
    'X1 actions selected stamp previews separately and return restores text selection',
    (t) async {
      f.comments.stamps = [
        CommentStamp(
          id: 'custom',
          image: Uri.parse('https://synthetic.invalid/stamp.png'),
        ),
      ];
      await setup(t);
      await ncDraft(t, '原始文字草稿');
      final text = t.widget<TextField>(nc('comment-input')).controller!;
      text.selection = const TextSelection.collapsed(offset: 2);
      await ncTap(t, 'nc-expression-picker');
      await ncTap(t, 'nc-stamp-tab');
      expect(find.text('选择一张贴图'), findsOneWidget);
      expect(t.widget<FilledButton>(nc('comment-submit')).onPressed, isNull);
      await ncTap(t, 'nc-stamp-custom');
      expect(nc('nc-stamp-preview-image'), findsOneWidget);
      expect(find.text('贴图将单独发送'), findsOneWidget);
      expect(find.text('文字草稿已保留'), findsOneWidget);
      expect(nc('comment-input'), findsNothing);
      expect(f.comments.attempts, 0);
      await ncTap(t, 'nc-return-input');
      expect(
        t.widget<TextField>(nc('comment-input')).controller!.text,
        '原始文字草稿',
      );
      expect(text.selection.baseOffset, 2);
      expect(
        f.container.read(commentSubmissionProvider(ncQuery)).draft.stampId,
        isNull,
      );
    },
  );

  testWidgets(
    'X1 actions emoji tab restores text without inventing a sendable token',
    (t) async {
      await setup(t);
      await picker(t);
      await ncTap(t, 'nc-stamp-101');
      await ncTap(t, 'nc-emoji-tab');
      expect(
        t.widget<TextField>(nc('comment-input')).controller!.text,
        '保留这段文字',
      );
      expect(find.text('绘文字目录暂不可用，可继续输入文字。'), findsOneWidget);
      expect(
        f.container.read(commentSubmissionProvider(ncQuery)).draft.stampId,
        isNull,
      );
      expect(f.comments.attempts, 0);
    },
  );

  testWidgets('X1 actions an empty text draft is never claimed to be saved', (
    t,
  ) async {
    await setup(t);
    await picker(t, text: null);
    await ncTap(t, 'nc-stamp-101');
    expect(find.text('文字草稿已保留'), findsNothing);
    expect(find.text('贴图将单独发送'), findsOneWidget);
  });

  testWidgets(
    'X1 actions pending stamp submission disables tabs return and duplicate send',
    (t) async {
      f.comments.pendingPost = Completer<Comment>();
      await setup(t);
      await picker(t);
      await ncTap(t, 'nc-stamp-101');
      await ncTap(t, 'comment-submit');
      expect(t.widget<InkWell>(nc('nc-emoji-tab')).onTap, isNull);
      expect(t.widget<TextButton>(nc('nc-return-input')).onPressed, isNull);
      expect(t.widget<FilledButton>(nc('comment-submit')).onPressed, isNull);
      expect(f.comments.attempts, 1);
      f.comments.pendingPost!.complete(
        ncComment('sent', text: '', stamp: '101'),
      );
      await settleComments(t);
      expect(nc('nc-composer'), findsNothing);
      expect(
        f.container.read(commentSubmissionProvider(ncQuery)).draft.text,
        '保留这段文字',
      );
    },
  );

  testWidgets(
    'X1 actions stamp catalog failure retries without losing the text draft',
    (t) async {
      f.comments.failStamps = true;
      await setup(t);
      await picker(t);
      expect(nc('nc-stamp-retry'), findsOneWidget);
      f.comments.failStamps = false;
      await ncTap(t, 'nc-stamp-retry');
      await ncTap(t, 'nc-stamp-101');
      await ncTap(t, 'nc-return-input');
      expect(
        t.widget<TextField>(nc('comment-input')).controller!.text,
        '保留这段文字',
      );
      expect(f.comments.attempts, 0);
    },
  );

  testWidgets(
    'X1 actions large dark local confirmation keeps both actions reachable',
    (t) async {
      await setup(t, large: true, dark: true);
      await confirm(t);
      await ncTap(t, 'nc-hide-cancel');
      expect(nc('nc-hide-dialog'), findsNothing);
      expect(t.takeException(), isNull);
      expect(f.local.writes, 0);
    },
  );

  testWidgets(
    'X1 actions large dark stamp picker supports missing images and returning to text',
    (t) async {
      f.comments.stamps = [
        for (var i = 0; i < 8; i++) CommentStamp(id: 'synthetic-long-id-$i'),
      ];
      await setup(t, large: true, dark: true);
      await picker(t);
      await ncTap(t, 'nc-stamp-synthetic-long-id-7');
      await ncTap(t, 'nc-return-input');
      expect(
        t.widget<TextField>(nc('comment-input')).controller!.text,
        '保留这段文字',
      );
      expect(t.takeException(), isNull);
    },
  );
}

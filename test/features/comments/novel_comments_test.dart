import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';

import '../../support/comments_fakes.dart';
import '../../support/novel_comments_fakes.dart';

void main() {
  late NovelCommentsFixture f;
  setUp(() => f = NovelCommentsFixture());
  Future<void> setup(
    WidgetTester t, {
    bool large = false,
    bool dark = false,
    double keyboard = 0,
  }) async {
    addTearDown(() => f.dispose(t));
    await f.mount(t, large: large, dark: dark, keyboard: keyboard);
  }

  CommentSubmissionState state([CommentQuery q = ncQuery]) =>
      f.container.read(commentSubmissionProvider(q));
  CommentSubmissionController controller([CommentQuery q = ncQuery]) =>
      f.container.read(commentSubmissionProvider(q).notifier);

  testWidgets(
    'X1 reconciliation timeout retains unknown and ignores late read',
    (t) async {
      await setup(t);
      f.comments.pendingPost = Completer<Comment>();
      controller().setDraft(const CommentDraft(text: 'check deadline'));
      final task = controller().submit();
      await t.pump();
      f.comments.pending = Completer<PageResult<Comment>>();
      f.comments.pendingPost!.completeError(
        const AppFailure(AppFailureKind.network),
      );
      await t.pump();
      expect(state().phase, CommentSubmissionPhase.checking);
      await t.pump(const Duration(seconds: 21));
      await task;
      expect(state().isUncertain, isTrue);
      f.comments.pending!.complete(
        PageResult(items: [ncComment('check', text: 'check deadline')]),
      );
      await t.pump();
      expect(state().isUncertain, isTrue);
      expect(f.comments.attempts, 1);
    },
  );
  testWidgets('X1 stamp catalog timeout cancels read and keeps text editable', (
    t,
  ) async {
    f.comments.stampGate = Completer<List<CommentStamp>>();
    await setup(t);
    await ncDraft(t, '目录超时的草稿');
    await ncTap(t, 'nc-expression-picker');
    await ncTap(t, 'nc-stamp-tab');
    await t.pump(const Duration(seconds: 21));
    await settleComments(t);
    expect(f.comments.stampCancellation!.isCancelled, isTrue);
    expect(
      f.container.read(commentStampsProvider),
      isA<AsyncError<List<CommentStamp>>>(),
    );
    f.comments.stampGate!.complete(const [CommentStamp(id: 'late')]);
    await t.pump();
    expect(nc('nc-stamp-late'), findsNothing);
    await ncTap(t, 'nc-return-input');
    expect(
      t.widget<TextField>(nc('comment-input')).controller!.text,
      '目录超时的草稿',
    );
  });

  testWidgets(
    'X1 novel metadata and replies keep resource identity without invented counts',
    (t) async {
      await setup(t);
      expect(find.text('银月纪事 · 第 3 章'), findsOneWidget);
      expect(nc('comments-count'), findsNothing);
      expect(find.textContaining('11000'), findsOneWidget);
      await ncTap(t, 'comment-replies-1');
      expect(nc('nc-reply-heading'), findsOneWidget);
      expect(nc('comment-filters'), findsNothing);
      expect(
        f.comments.reads.every((r) => r.$1.resource == CommentResource.novel),
        isTrue,
      );
    },
  );
  testWidgets('X1 empty state can reload into comments', (t) async {
    f.comments.items[ncQuery] = [];
    await setup(t);
    expect(find.text('还没有评论'), findsOneWidget);
    f.comments.items[ncQuery]!.add(ncComment('21'));
    await t.drag(nc('nc-status-scroll'), const Offset(0, 350));
    await settleComments(t);
    expect(nc('comment-21'), findsOneWidget);
  });
  testWidgets(
    'X1 initial failure retains novel context and retries only comments',
    (t) async {
      f.comments.failures.add(ncQuery);
      await setup(t);
      final before = f.novels.detailCalls;
      expect(find.text('评论暂时加载失败'), findsOneWidget);
      expect(find.text('银月纪事 · 第 3 章'), findsOneWidget);
      f.comments.failures.clear();
      await ncTap(t, 'nc-reload');
      expect(nc('comment-1'), findsOneWidget);
      expect(f.novels.detailCalls, before);
    },
  );
  testWidgets('X1 append failure keeps loaded comments and retry cursor', (
    t,
  ) async {
    f.comments.items[ncQuery] = [ncComment('1')];
    f.comments.nextPages[ncQuery] = [ncComment('50')];
    f.comments.failMore = true;
    await setup(t);
    await t.tap(find.text('加载更多评论'));
    await settleComments(t);
    expect(nc('comment-1'), findsOneWidget);
    expect(find.text('加载更多失败 · 点击重试'), findsOneWidget);
    f.comments.failMore = false;
    await t.tap(find.text('加载更多失败 · 点击重试'));
    await settleComments(t);
    expect(nc('comment-50'), findsOneWidget);
    expect(f.comments.reads.where((r) => r.$2 != null).length, 2);
  });
  testWidgets(
    'X1 guest login returns to exact novel reply path without writing',
    (t) async {
      f.router.dispose();
      f.container.dispose();
      f = NovelCommentsFixture(guest: true, reply: true);
      await setup(t);
      await ncTap(t, 'comment-open-composer');
      expect(
        find.text('login:/novels/810001/comments/1/replies'),
        findsOneWidget,
      );
      expect(f.comments.attempts, 0);
    },
  );
  testWidgets(
    'X1 picker preserves text selection and never invents emoji writes',
    (t) async {
      await setup(t);
      await ncDraft(t, '文字👨‍👩‍👧‍👦❤️');
      final field = t.widget<TextField>(nc('comment-input')).controller!;
      field.selection = const TextSelection.collapsed(offset: 1);
      await ncTap(t, 'nc-expression-picker');
      expect(find.text('绘文字目录暂不可用，可继续输入文字。'), findsOneWidget);
      expect(field.selection.baseOffset, 1);
      await ncTap(t, 'nc-return-input');
      expect(field.text, '文字👨‍👩‍👧‍👦❤️');
      expect(field.selection.baseOffset, 1);
      expect(f.comments.attempts, 0);
      expect(find.textContaining('字数'), findsNothing);
    },
  );
  testWidgets(
    'X1 discard confirmation uses one route and cancel preserves editing',
    (t) async {
      await setup(t);
      await ncDraft(t, '草稿');
      await t.tap(find.text('取消'));
      await settleComments(t);
      expect(nc('nc-discard-dialog'), findsOneWidget);
      expect(nc('nc-composer'), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
      expect(state().draft.text, '草稿');
      await ncTap(t, 'nc-keep-editing');
      expect(t.widget<TextField>(nc('comment-input')).controller!.text, '草稿');
      await t.tap(find.text('取消'));
      await settleComments(t);
      await ncTap(t, 'nc-discard-confirm');
      expect(state().draft.isValid, isFalse);
      expect(f.comments.attempts, 0);
    },
  );
  testWidgets('X1 removing reply target restores independent root draft', (
    t,
  ) async {
    await setup(t);
    controller().setDraft(const CommentDraft(text: '根草稿'));
    await ncTap(t, 'comment-reply-1');
    await t.enterText(nc('comment-input'), '回复草稿');
    await ncTap(t, 'comment-reply-target');
    expect(t.widget<TextField>(nc('comment-input')).controller!.text, '根草稿');
    expect(state(ncReply).draft.text, '回复草稿');
    expect(state(const CommentQuery('810001')).draft.text, isEmpty);
  });
  testWidgets(
    'X1 stamp selection waits for submit and preserves text after success',
    (t) async {
      await setup(t);
      await ncDraft(t, '保留正文');
      await ncTap(t, 'nc-expression-picker');
      await ncTap(t, 'nc-stamp-tab');
      await ncTap(t, 'nc-stamp-101');
      expect(f.comments.attempts, 0);
      expect(state().draft.stampId, '101');
      await ncTap(t, 'comment-submit');
      expect(f.comments.attempts, 1);
      expect(state().draft.text, '保留正文');
      expect(find.text('评论已发送'), findsOneWidget);
      await ncTap(t, 'comment-open-composer');
      expect(t.widget<TextField>(nc('comment-input')).controller!.text, '保留正文');
    },
  );
  testWidgets(
    'X1 stamp failures retain selection and the independent text draft',
    (t) async {
      await setup(t);
      controller().setDraft(const CommentDraft(text: '保留正文'));
      controller().selectStamp('101');
      f.comments.writeFailure = AppFailureKind.permissionDenied;
      await controller().submit();
      expect(state().phase, CommentSubmissionPhase.failed);
      expect(state().draft.stampId, '101');
      controller().useTextDraft();
      expect(state().draft.text, '保留正文');
    },
  );

  testWidgets('X1 stamp tab cannot submit text before a stamp is selected', (
    t,
  ) async {
    await setup(t);
    await ncDraft(t, '正文仍保留');
    await ncTap(t, 'nc-expression-picker');
    await ncTap(t, 'nc-stamp-tab');
    expect(t.widget<FilledButton>(nc('comment-submit')).onPressed, isNull);
    expect(find.text('发送贴图'), findsOneWidget);
    expect(controller().textDraft, '正文仍保留');
    expect(f.comments.attempts, 0);
  });
  testWidgets('X1 stamp catalog failure retries without clearing text', (
    t,
  ) async {
    f.comments.failStamps = true;
    await setup(t);
    await ncDraft(t, '保留草稿');
    await ncTap(t, 'nc-expression-picker');
    await ncTap(t, 'nc-stamp-tab');
    expect(nc('nc-stamp-101'), findsNothing);
    f.comments.failStamps = false;
    f.container.invalidate(commentStampsProvider);
    await settleComments(t);
    expect(nc('nc-stamp-101'), findsOneWidget);
    expect(controller().textDraft, '保留草稿');
  });
  testWidgets(
    'X1 future dated matching comments cannot confirm an unknown write',
    (t) async {
      await setup(t);
      final pending = Completer<Comment>();
      f.comments.pendingPost = pending;
      controller().setDraft(const CommentDraft(text: 'future'));
      final task = controller().submit();
      await t.pump();
      final sample = ncComment('future', text: 'future');
      f.comments.items[ncQuery]!.add(
        Comment(
          id: sample.id,
          author: sample.author,
          text: sample.text,
          createdAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      pending.completeError(const AppFailure(AppFailureKind.network));
      await task;
      expect(state().isUncertain, isTrue);
      expect(f.comments.attempts, 1);
    },
  );
  testWidgets(
    'X1 successful text send closes composer and refreshes confirmed list',
    (t) async {
      await setup(t);
      await ncDraft(t);
      await ncTap(t, 'comment-submit');
      expect(state().phase, CommentSubmissionPhase.sent);
      expect(state().draft.isValid, isFalse);
      expect(nc('nc-composer'), findsNothing);
      expect(nc('comment-900000001'), findsOneWidget);
      expect(f.comments.lastWriteQuery, ncQuery);
    },
  );
  testWidgets(
    'X1 definite failure remains editable and explicit retry sends once more',
    (t) async {
      f.comments.writeFailure = AppFailureKind.permissionDenied;
      await setup(t);
      await ncDraft(t, '失败草稿');
      await ncTap(t, 'comment-submit');
      expect(state().phase, CommentSubmissionPhase.failed);
      expect(t.widget<TextField>(nc('comment-input')).controller!.text, '失败草稿');
      f.comments.writeFailure = null;
      await t.enterText(nc('comment-input'), '编辑后的草稿');
      await ncTap(t, 'comment-submit');
      expect(f.comments.attempts, 2);
      expect(state().posted!.text, '编辑后的草稿');
    },
  );
  testWidgets('X1 unknown outcomes lock draft and reconcile read only', (
    t,
  ) async {
    f.comments.writeFailure = AppFailureKind.network;
    await setup(t);
    await ncDraft(t, '未知结果');
    await ncTap(t, 'comment-submit');
    expect(state().isUncertain, isTrue);
    expect(t.widget<TextField>(nc('comment-input')).readOnly, isTrue);
    await controller().submit();
    await controller().checkOutcome();
    expect(f.comments.attempts, 1);
    expect(state().draft.text, '未知结果');
  });
  testWidgets('X1 sending locks duplicate submits and picker', (t) async {
    f.comments.pendingPost = Completer<Comment>();
    await setup(t);
    await ncDraft(t);
    await ncTap(t, 'comment-submit');
    await controller().submit();
    expect(f.comments.attempts, 1);
    expect(t.widget<IconButton>(nc('nc-expression-picker')).onPressed, isNull);
    f.comments.pendingPost!.complete(ncComment('90'));
    await settleComments(t);
    expect(state().phase, CommentSubmissionPhase.sent);
  });
  testWidgets('X1 gated novel never reads comments or cover', (t) async {
    f.router.dispose();
    f.container.dispose();
    f = NovelCommentsFixture(visible: false);
    await setup(t);
    expect(f.comments.reads, isEmpty);
    expect(f.images.loaded, isEmpty);
    controller().setDraft(const CommentDraft(text: 'restricted'));
    await controller().submit();
    expect(f.comments.attempts, 0);
    await ncTap(t, 'nc-gated-back');
    expect(find.text('synthetic recommendations'), findsOneWidget);
  });

  testWidgets('X1 unknown metadata stays gated and retains a route back', (
    t,
  ) async {
    f.novels.detailError = const AppFailure(AppFailureKind.network);
    await setup(t);
    expect(f.comments.reads, isEmpty);
    expect(f.images.loaded, isEmpty);
    await ncTap(t, 'nc-gated-back');
    expect(find.text('synthetic recommendations'), findsOneWidget);
  });
  testWidgets(
    'X1 content gate suspends pending write and ignores late success',
    (t) async {
      f.comments.pendingPost = Completer<Comment>();
      await setup(t);
      await ncDraft(t);
      await ncTap(t, 'comment-submit');
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(kind: HiddenContentKind.artist, value: '810100'),
          );
      await settleComments(t);
      expect(nc('nc-composer'), findsNothing);
      expect(state().isUncertain, isTrue);
      f.comments.pendingPost!.complete(ncComment('91'));
      await settleComments(t);
      expect(state().isUncertain, isTrue);
      expect(find.text('评论已发送'), findsNothing);
      await controller().submit();
      expect(f.comments.attempts, 1);
    },
  );
  testWidgets('X1 repository replacement closes modal and drops stale state', (
    t,
  ) async {
    final old = f.comments;
    old.pendingPost = Completer<Comment>();
    await setup(t);
    await ncDraft(t);
    await ncTap(t, 'comment-submit');
    f.comments = NovelCommentsRemote();
    f.container.invalidate(commentRepositoryProvider);
    await settleComments(t);
    old.pendingPost!.complete(ncComment('92'));
    await settleComments(t);
    expect(nc('nc-composer'), findsNothing);
    expect(state().phase, CommentSubmissionPhase.idle);
    expect(f.comments.attempts, 0);
  });
  testWidgets('X1 account change drops private draft and ignores late write', (
    t,
  ) async {
    f.comments.pendingPost = Completer<Comment>();
    await setup(t);
    await ncDraft(t);
    await ncTap(t, 'comment-submit');
    f.epoch++;
    f.user = 'different-synthetic-user';
    f.container.invalidate(artworkAccountScopeProvider);
    f.container.invalidate(currentUserIdProvider);
    await settleComments(t);
    f.comments.pendingPost!.complete(ncComment('93'));
    await settleComments(t);
    expect(state().phase, CommentSubmissionPhase.idle);
    expect(state().draft.text, isEmpty);
    expect(nc('nc-composer'), findsNothing);
  });
  testWidgets(
    'X1 baseline timeout is safe to retry and ignores late baseline',
    (t) async {
      await setup(t);
      f.comments.pending = Completer<PageResult<Comment>>();
      controller().setDraft(const CommentDraft(text: 'deadline'));
      final pending = controller().submit();
      await t.pump(const Duration(seconds: 21));
      await pending;
      expect(state().phase, CommentSubmissionPhase.failed);
      expect(state().failure!.kind, AppFailureKind.timeout);
      expect(f.comments.attempts, 0);
      f.comments.pending!.complete(PageResult(items: [ncComment('94')]));
      await t.pump();
      expect(f.comments.attempts, 0);
    },
  );
  testWidgets(
    'X1 write timeout retains unknown outcome and rejects late success',
    (t) async {
      f.comments.pendingPost = Completer<Comment>();
      await setup(t);
      controller().setDraft(const CommentDraft(text: 'deadline'));
      final pending = controller().submit();
      await t.pump();
      await t.pump(const Duration(seconds: 31));
      await pending;
      expect(state().isUncertain, isTrue);
      expect(f.comments.writeCancellation!.isCancelled, isTrue);
      f.comments.pendingPost!.complete(ncComment('95', text: 'deadline'));
      await t.pump();
      expect(state().isUncertain, isTrue);
      expect(f.comments.attempts, 1);
    },
  );
  testWidgets('X1 list timeout exposes retry and ignores late page', (t) async {
    f.comments.pending = Completer<PageResult<Comment>>();
    await setup(t);
    await t.pump(const Duration(seconds: 21));
    await settleComments(t);
    expect(find.text('评论暂时加载失败'), findsOneWidget);
    final late = f.comments.pending!;
    f.comments.pending = null;
    await ncTap(t, 'nc-reload');
    late.complete(PageResult(items: [ncComment('late')]));
    await t.pump();
    expect(nc('comment-late'), findsNothing);
    expect(nc('comment-1'), findsOneWidget);
  });
  testWidgets(
    'X1 dark two-times text supports keyboard editing and discard actions',
    (t) async {
      await setup(t, dark: true, large: true, keyboard: 298);
      await ncDraft(t, '可访问的长草稿👨‍👩‍👧‍👦');
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.text('取消').last);
      await t.tap(find.text('取消').last);
      await settleComments(t);
      expect(t.takeException(), isNull);
      await ncTap(t, 'nc-discard-confirm');
      expect(state().draft.text, isEmpty);
    },
  );
}

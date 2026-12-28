import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/application/comment_view_providers.dart';
import 'package:pixivo/features/comments/application/novel_comment_tools.dart';
import 'package:pixivo/features/comments/data/demo_artwork_comments.dart';
import 'package:pixivo/features/comments/data/demo_comment_repository.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_display.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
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

  testWidgets('H4 absorbs tall status bars without shrinking tap targets', (
    t,
  ) async {
    final view = t.view;
    addTearDown(view.reset);
    view.devicePixelRatio = 3;
    view.physicalSize = const Size(1170, 2532);
    await f.mount(t);
    for (final (top, toolbar, header, first) in [
      (44.0, 52.0, 54.0, 199.0),
      (48.0, 48.0, 54.0, 199.0),
      (50.5, 48.0, 51.5, 199.0),
      (52.0, 48.0, 50.0, 199.0),
      (60.0, 48.0, 50.0, 207.0),
    ]) {
      final padding = FakeViewPadding(top: top * 3, bottom: 72);
      view.viewPadding = padding;
      view.padding = padding;
      await settleComments(t);
      final bar = k('comments-topbar');
      final work = k('comment-work');
      expect(t.getTopLeft(bar).dy, top);
      expect(t.getSize(bar).height, toolbar);
      expect(t.getSize(work).height, header);
      expect(t.getTopLeft(k('comment-filters')).dy, first - 48);
      expect(t.getTopLeft(k('comment-1')).dy, first);
      final buttons = find.descendant(
        of: bar,
        matching: find.byType(IconButton),
      );
      expect(buttons.hitTestable(), findsNWidgets(2));
      final detail = find.descendant(
        of: work,
        matching: find.byType(TextButton),
      );
      expect(detail.hitTestable(), findsOneWidget);
      final shift = first - 199;
      expect(t.getCenter(k('comments-count')).dy, 70 + shift);
      expect(t.getTopLeft(k('comment-work-thumb')).dy, 96 + shift);
      for (final button in [buttons.first, buttons.last]) {
        final glyph = find.descendant(
          of: button,
          matching: find.byType(AppGlyphIcon),
        );
        expect(t.getCenter(glyph).dy, 70 + shift);
      }
      expect(t.getRect(buttons.last).overlaps(t.getRect(detail)), isFalse);
      expect(
        t.getCenter(find.descendant(of: detail, matching: find.byType(Row))).dy,
        118 + shift,
      );
      for (final target in [buttons.first, buttons.last, detail]) {
        final rect = t.getRect(target);
        expect(rect.top, greaterThanOrEqualTo(top));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.width, greaterThanOrEqualTo(48));
      }
    }
  });

  testWidgets('H4 keeps enlarged text below a tall status bar', (t) async {
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    t.view.viewPadding = t.view.padding = const FakeViewPadding(
      top: 52,
      bottom: 24,
    );
    t.platformDispatcher.textScaleFactorTestValue = 2;
    await f.mount(t, dark: true);
    final bar = k('comments-topbar');
    final title = find.descendant(of: bar, matching: find.text('评论'));
    expect(t.getTopLeft(title).dy, greaterThanOrEqualTo(52));
    expect(
      t.getBottomLeft(title).dy,
      lessThanOrEqualTo(t.getTopLeft(k('comment-work-thumb')).dy),
    );
    expect(
      t.getBottomLeft(k('comment-work-subtitle')).dy,
      lessThanOrEqualTo(t.getTopLeft(k('comment-filters')).dy),
    );
    expect(t.takeException(), isNull);
  });

  for (final (name, query) in [
    ('artwork replies', firstReplyQuery),
    ('novels', const CommentQuery.novel('100000001')),
  ]) {
    testWidgets('tall insets preserve the normal header on $name', (t) async {
      f.close();
      f = CommentsFixture(query: query);
      addTearDown(t.view.reset);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      t.view.viewPadding = const FakeViewPadding(top: 52);
      t.view.padding = const FakeViewPadding(top: 52);
      await f.mount(t);
      expect(t.getSize(k('comments-topbar')).height, 52);
      expect(t.getSize(k('comment-work')).height, 54);
      expect(t.getTopLeft(k('comment-work-thumb')).dy, 104);
    });
  }

  testWidgets('H4 respects Android insets and keeps the input bar reachable', (
    t,
  ) async {
    final view = t.view;
    addTearDown(view.reset);
    view.devicePixelRatio = 3;
    view.physicalSize = const Size(1170, 2532);
    void insets(double bottom, {double ime = 0}) {
      view.viewPadding = FakeViewPadding(top: 156, bottom: bottom * 3);
      view.padding = FakeViewPadding(
        top: 156,
        bottom: ime > 0 ? 0 : bottom * 3,
      );
      view.viewInsets = FakeViewPadding(bottom: ime * 3);
    }

    insets(24);
    await f.mount(t);
    final bar = k('comment-input-bar');
    expect(t.getTopLeft(k('comments-topbar')).dy, 52);
    expect(t.getRect(bar), const Rect.fromLTWH(0, 746, 390, 98));
    final center = t.getCenter(k('comment-open-composer')).dy;
    insets(34);
    await settleComments(t);
    expect(t.getCenter(k('comment-open-composer')).dy, center);
    insets(48);
    await settleComments(t);
    expect(t.getSize(bar).height, 112);
    insets(24, ime: 280);
    await settleComments(t);
    expect(t.getBottomLeft(bar).dy, 564);
    expect(t.getSize(bar).height, 64);
    expect(k('comment-open-composer').hitTestable(), findsOneWidget);
  });

  test('illustration tools are independent of novel viewer metadata', () {
    final samples = CommentsFixture(interactiveArtwork: true);
    addTearDown(samples.close);
    final isolated = ProviderContainer(
      overrides: [
        demoInteractionsProvider.overrideWithValue(true),
        demoCommentArtworkProvider.overrideWithValue(null),
        currentUserIdProvider.overrideWithValue(
          samples.container.read(currentUserIdProvider),
        ),
        artworkAccountScopeProvider.overrideWithValue(
          samples.container.read(artworkAccountScopeProvider),
        ),
      ],
    );
    addTearDown(isolated.dispose);
    expect(isolated.read(novelCommentToolsProvider), isNull);
    expect(
      isolated.read(commentToolsProvider(CommentResource.artwork)),
      isNotNull,
    );
    expect(
      f.container.read(commentToolsProvider(CommentResource.artwork)),
      isNull,
    );
  });

  test(
    'illustration translations stay within the complete sample thread',
    () async {
      const thread = CommentQuery('pumpkin', parentId: '1');
      final sample = DemoCommentRepository(sampleNovelComments: true);
      expect(await DemoCommentRepository().translateThread(thread), isNull);
      expect(
        await sample.translateThread(
          const CommentQuery('night', parentId: '1'),
        ),
        isNull,
      );
      expect(
        await sample.translateThread(
          const CommentQuery.novel('pumpkin', parentId: '1'),
        ),
        isNull,
      );
      final translated = await sample.translateThread(thread);
      expect(translated?.keys, unorderedEquals(['1', '11']));
      await sample.addComment(
        thread,
        const CommentDraft(text: 'A new offline reply'),
      );
      expect(await sample.translateThread(thread), isNull);
    },
  );

  testWidgets(
    'work context and replies retain resource routes and real counts',
    (t) async {
      await f.mount(t);
      expect(find.text('6,603'), findsOneWidget);
      expect(k('nc-translate-1'), findsNothing);
      final readRepliesKey = k('comment-replies-1');
      final button = t.widget<TextButton>(readRepliesKey);
      expect(
        button.style?.minimumSize?.resolve(const <WidgetState>{}),
        const Size(48, 48),
      );
      expect(
        button.style?.foregroundColor?.resolve(const <WidgetState>{}),
        Theme.of(t.element(readRepliesKey)).colorScheme.onSurfaceVariant,
      );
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

  const pumpkin = CommentQuery(DemoArtworkComments.workId);
  const foreign = CommentQuery(
    DemoArtworkComments.workId,
    parentId: DemoArtworkComments.foreignThread,
  );
  Finder autoSwitch() => find.descendant(
    of: k('comment-auto-translate'),
    matching: find.byType(AppSwitch),
  );

  test('local translation requires a loaded complete foreign thread', () async {
    final repo = DemoCommentRepository(sampleNovelComments: true);
    expect(DemoCommentRepository().supportsAutoTranslation(pumpkin), isFalse);
    expect(repo.supportsAutoTranslation(pumpkin), isTrue);
    for (final unsupported in [
      commentsQuery,
      foreign,
      const CommentQuery.novel('pumpkin'),
    ]) {
      expect(repo.supportsAutoTranslation(unsupported), isFalse);
    }
    expect(repo.localTranslation(foreign), isNull);
    final first = await repo.fetchComments(pumpkin);
    final next = await repo.fetchComments(pumpkin, cursor: first.nextCursor);
    expect(next.items.first.text, startsWith('The brushwork'));
    expect(
      repo.localTranslation(const CommentQuery('pumpkin', parentId: '1')),
      isNull,
    );
    expect(
      repo.localTranslation(const CommentQuery('night', parentId: '5')),
      isNull,
    );
    expect(
      repo.localTranslation(const CommentQuery.novel('pumpkin', parentId: '5')),
      isNull,
    );
    expect(repo.localTranslation(foreign), {'5': '暖色区域的笔触很有手绘感。'});
    expect(await repo.translateThread(foreign), repo.localTranslation(foreign));
    await repo.addComment(foreign, const CommentDraft(text: 'New reply'));
    expect(repo.localTranslation(foreign), isNull);
    expect(await repo.translateThread(foreign), isNull);
    final page = await repo.fetchComments(pumpkin, cursor: first.nextCursor);
    expect(page.items.first.hasReplies, isTrue);
  });

  testWidgets('H5 applies only the draft and preserves manual restore', (
    t,
  ) async {
    f.close();
    f = CommentsFixture(interactiveArtwork: true, query: pumpkin);
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    await f.mount(t);
    final display = commentDisplayProvider(pumpkin);
    final action = find.byTooltip('评论显示');
    expect(f.container.read(display).autoTranslate, isTrue);
    await tap(t, action);
    expect(find.text('仅影响本机显示'), findsOneWidget);
    await tap(t, autoSwitch());
    expect(t.widget<AppSwitch>(autoSwitch()).value, isFalse);
    await tap(t, find.text('取消'));
    expect(f.container.read(display).autoTranslate, isTrue);

    final list = find
        .descendant(of: k('comments-list'), matching: find.byType(Scrollable))
        .first;
    await t.scrollUntilVisible(k('comment-load-more'), 180, scrollable: list);
    await tap(t, k('comment-load-more'));
    await t.scrollUntilVisible(k('nc-translate-5'), 130, scrollable: list);
    await settleComments(t);
    final pair = DemoArtworkComments.samples['5']!;
    expect(find.text(pair.$2), findsOneWidget);
    expect(find.text(pair.$1), findsNothing);
    await tap(t, k('nc-translate-5'));
    expect(find.text(pair.$1), findsOneWidget);
    await tap(t, action);
    await tap(
      t,
      find.descendant(
        of: k('comment-expand-replies'),
        matching: find.byType(AppSwitch),
      ),
    );
    await tap(t, find.text('应用'));
    expect(find.text(pair.$1), findsOneWidget);
    await tap(t, k('nc-translate-5'));
    expect(find.text(pair.$2), findsOneWidget);
    await tap(t, action);
    await tap(t, autoSwitch());
    await tap(t, find.text('应用'));
    expect(f.container.read(display).autoTranslate, isFalse);
    expect(find.text(pair.$1), findsOneWidget);
    await tap(t, action);
    await tap(t, find.text('重置'));
    expect(t.widget<AppSwitch>(autoSwitch()).value, isTrue);
    expect(f.container.read(display).autoTranslate, isFalse);
    await tap(t, find.text('应用'));
    expect(find.text(pair.$2), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('H5 clears the preference and translation on account change', () async {
    f.close();
    f = CommentsFixture(interactiveArtwork: true, query: pumpkin);
    final container = f.container;
    final display = commentDisplayProvider(pumpkin);
    final repo = container.read(commentRepositoryProvider);
    final first = await repo.fetchComments(pumpkin);
    await repo.fetchComments(pumpkin, cursor: first.nextCursor);
    final translation = commentTranslationProvider(foreign);
    expect(container.read(translation).translated, isTrue);
    container
        .read(display.notifier)
        .apply(container.read(display).copyWith(autoTranslate: false));
    expect(container.read(translation).translated, isFalse);
    await container.read(translation.notifier).toggle();
    expect(container.read(translation).translated, isTrue);
    container.read(commentsScopeProvider.notifier).change();
    expect(container.read(display).autoTranslate, isTrue);
    expect(container.read(translation).translated, isFalse);
  });

  testWidgets('H6 rejects blank drafts and submits edited text once', (
    t,
  ) async {
    await f.mount(t);
    await open(t);
    for (final text in ['', '   ']) {
      await t.enterText(k('comment-input'), text);
      await tap(t, k('comment-submit'));
      expect(f.repository.lastWriteQuery, isNull);
      expect(find.text('请输入评论内容或选择贴图'), findsOneWidget);
      expect(
        t.widget<TextField>(k('comment-input')).focusNode!.hasFocus,
        isTrue,
      );
    }
    await t.enterText(k('comment-input'), '合成主评论');
    await settleComments(t);
    expect(find.text('请输入评论内容或选择贴图'), findsNothing);
    expect(find.text('5 个字符'), findsOneWidget);
    await tap(t, k('comment-submit'));
    expect(f.repository.lastWriteQuery, commentsQuery);
    expect(find.text('评论已发送'), findsOneWidget);
    expect(t.widget<TextField>(k('comment-input')).controller!.text, isEmpty);
  });

  testWidgets('H6 keeps the recovery dialog alive while the draft is empty', (
    t,
  ) async {
    f.close();
    f = CommentsFixture(interactiveArtwork: true, query: pumpkin);
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    await f.mount(t, dark: true);
    await open(t);
    final provider = commentSubmissionProvider(pumpkin);
    final input = k('comment-input');
    String text() => t.widget<TextField>(input).controller!.text;
    expect(k('demo-expire'), findsNothing);
    await t.enterText(input, '合成草稿');
    await settleComments(t);
    await tap(t, k('demo-expire'));
    expect(k('demo-recovery-dialog'), findsOneWidget);
    expect(f.container.read(provider).draft.isValid, isFalse);
    expect(k('demo-expire'), findsNothing);
    expect(text(), isEmpty);
    await tap(t, k('demo-relogin'));
    await settleComments(t);
    expect(k('demo-recovery-dialog'), findsNothing);
    expect(k('demo-expire'), findsOneWidget);
    expect(f.container.read(provider).phase, CommentSubmissionPhase.idle);
    expect(text(), '合成草稿');
    expect(find.text('4 个字符'), findsOneWidget);
    await tap(t, k('demo-expire'));
    await tap(t, k('demo-otherAccount'));
    await tap(t, k('demo-relogin'));
    expect(k('demo-recovery-dialog'), findsNothing);
    expect(k('demo-expire'), findsNothing);
    expect(f.container.read(provider).draft.isValid, isFalse);
    expect(text(), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('display draft cancel reset and apply are separate', (t) async {
    await f.mount(t);
    await tap(t, find.byTooltip('评论显示'));
    expect(find.text('翻译暂未接入'), findsOneWidget);
    expect(t.widget<AppSwitch>(autoSwitch()).value, isFalse);
    expect(t.widget<AppSwitch>(autoSwitch()).onChanged, isNull);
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

  testWidgets('H9 keeps the input connection on the first reply tap', (
    t,
  ) async {
    await f.mount(t);
    await tap(t, k('comment-reply-1'));
    final input = k('comment-input');
    final editable = find.descendant(
      of: input,
      matching: find.byType(EditableText),
    );
    final state = t.state<EditableTextState>(editable);
    await tap(t, input);
    expect(t.state<EditableTextState>(editable), same(state));
    expect(t.testTextInput.isVisible, isTrue);
    t.testTextInput.enterText('第一次输入');
    await settleComments(t);
    expect(t.widget<TextField>(input).controller!.text, '第一次输入');
    await tap(t, find.text('取消'));
    expect(t.testTextInput.isVisible, isFalse);
    expect(f.repository.writes, 0);
  });

  testWidgets('H8 validates blank replies and clears the error on retarget', (
    t,
  ) async {
    await f.mount(t);
    await tap(t, k('comment-reply-1'));
    final input = k('comment-input');
    final box = k('comment-input-box');
    expect(t.widget<TextField>(input).focusNode!.hasFocus, isFalse);
    BoxBorder? border() =>
        (t.widget<Container>(box).foregroundDecoration as BoxDecoration).border;
    expect(border(), isNull);
    for (final content in ['', '   ']) {
      if (content.isNotEmpty) await t.enterText(input, content);
      await tap(t, k('comment-submit'));
      expect(find.text('请输入回复内容或选择贴图'), findsOneWidget);
      expect(t.widget<TextField>(input).focusNode!.hasFocus, isTrue);
      expect(border(), isNotNull);
      expect(t.testTextInput.isVisible, isTrue);
      expect(f.repository.writes, 0);
    }
    await tap(t, k('comment-reply-target'));
    expect(find.text('发表评论'), findsOneWidget);
    expect(find.text('请输入回复内容或选择贴图'), findsNothing);
    expect(find.text('请输入评论内容或选择贴图'), findsNothing);
    expect(f.repository.writes, 0);
  });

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

  testWidgets('H7 uses the selected author and discloses simulated reporting', (
    t,
  ) async {
    f.close();
    f = CommentsFixture(interactiveArtwork: true, query: pumpkin);
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    await f.mount(t, dark: true);
    await tap(t, k('comment-more-2'));
    expect(find.text('屏蔽 @月见里'), findsOneWidget);
    expect(find.byTooltip('影响本机作者作品及评论显示'), findsOneWidget);
    expect(find.byTooltip('仅演示，不会向平台提交'), findsOneWidget);
    await tap(t, k('comment-menu-report'));
    expect(find.text('仅演示，不会向平台提交'), findsOneWidget);
    expect(t.widget<FilledButton>(k('social-submit')).onPressed, isNull);
    await tap(t, k('social-option-0'));
    await tap(t, k('social-submit'));
    expect(find.text('已模拟举报'), findsNothing);
    await tap(t, k('social-submit'));
    expect(find.text('已模拟举报'), findsOneWidget);
    await tap(t, find.text('完成').last);
    expect(f.local.value.rules, isEmpty);
    expect(f.actions.copies, isEmpty);
  });

  testWidgets(
    'more menu copies content and leaves unsupported reporting disabled',
    (t) async {
      await f.mount(t);
      await tap(t, k('comment-more-1'));
      expect(t.widget<InkWell>(k('comment-menu-report')).onTap, isNull);
      expect(find.text('评论举报暂未接入'), findsOneWidget);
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
      t.view.viewPadding = const FakeViewPadding(top: 52);
      t.view.padding = const FakeViewPadding(top: 52);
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

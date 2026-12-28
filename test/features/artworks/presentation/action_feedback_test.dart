import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../../../support/action_feedback_fakes.dart';
import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  Future<ActionFeedbackFixture> mount(WidgetTester t) async {
    final f = ActionFeedbackFixture();
    await f.mount(t);
    return f;
  }

  AppActionFeedback shown(WidgetTester t) =>
      t.widget(find.byType(AppActionFeedback));
  testWidgets(
    'success waits for confirmed bookmark and ignores duplicate taps',
    (t) async {
      final f = await mount(t);
      f.base.repository.pendingWrite = Completer<void>();
      await t.ensureVisible(detailKey('bookmark-100000001'));
      await settleViewer(t);
      await t.tap(detailKey('bookmark-100000001'));
      await t.pump();
      await t.tap(detailKey('bookmark-100000001'));
      await t.pump();
      expect(find.byType(AppActionFeedback), findsNothing);
      expect(f.base.repository.writes, 1);
      f.base.repository.pendingWrite!.complete();
      await settleViewer(t);
      expect(shown(t).message, '已公开收藏');
      expect(shown(t).tone, AppActionFeedbackTone.success);
      expect(
        f.base.container.read(bookmarkProvider('100000001')).bookmarkCount,
        6604,
      );
    },
  );
  testWidgets(
    'definite bookmark rejection rolls back and offers no automatic replay',
    (t) async {
      final f = await mount(t);
      f.base.repository.failure = AppFailureKind.permissionDenied;
      await feedbackBookmark(t);
      expect(shown(t).message, '收藏未完成，当前状态已恢复');
      expect(shown(t).tone, AppActionFeedbackTone.failure);
      expect(detailKey('action-feedback-close'), findsNothing);
      final state = f.base.container.read(bookmarkProvider('100000001'));
      expect(state.isBookmarked, false);
      expect(state.bookmarkCount, 6603);
      expect(t.widget<SnackBar>(find.byType(SnackBar)).action, isNull);
      await t.pump(const Duration(seconds: 8));
      expect(f.base.repository.writes, 1);
      f.base.repository.failure = null;
      await feedbackBookmark(t);
      expect(shown(t).message, '已公开收藏');
      expect(f.base.repository.writes, 2);
    },
  );
  testWidgets(
    'unknown bookmark outcome stays distinct and next tap only reconciles',
    (t) async {
      final f = await mount(t);
      f.base.repository.commitThenTimeout = true;
      f.base.repository.failReadBookmark = true;
      await feedbackBookmark(t);
      expect(shown(t).message, '收藏结果待确认，请先核对状态');
      expect(shown(t).tone, AppActionFeedbackTone.information);
      await feedbackBookmark(t);
      expect(f.base.repository.writes, 1);
      expect(find.text('收藏未完成，当前状态已恢复'), findsNothing);
      f.base.repository.failReadBookmark = false;
      await feedbackBookmark(t);
      expect(f.base.repository.writes, 1);
      expect(
        f.base.container.read(bookmarkProvider('100000001')).needsConfirmation,
        false,
      );
      expect(find.text('已公开收藏'), findsNothing);
    },
  );
  for (final e in {
    AppFailureKind.authenticationRequired: '登录已失效，请重新登录',
    AppFailureKind.rateLimited: '请求较频繁，请稍后重试',
  }.entries) {
    testWidgets('bookmark ${e.key.name} preserves its recovery reason', (
      t,
    ) async {
      final f = await mount(t);
      f.base.repository.failure = e.key;
      await feedbackBookmark(t);
      expect(shown(t).message, e.value);
      expect(f.base.repository.writes, 1);
    });
  }
  testWidgets(
    'private success and disabled success preference keep their meanings',
    (t) async {
      final f = await mount(t);
      await f.base.container
          .read(appPreferencesProvider.notifier)
          .update(
            f.base.preferences.value.copyWith(
              interaction: const InteractionPreferences(
                bookmarkRange: DefaultBookmarkRange.private,
              ),
            ),
          );
      await feedbackBookmark(t);
      expect(shown(t).message, '已私密收藏');
      expect(detailKey('action-feedback-close').hitTestable(), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await feedbackBookmark(t);
      await f.base.container
          .read(appPreferencesProvider.notifier)
          .update(
            f.base.preferences.value.copyWith(
              interaction: const InteractionPreferences(bookmarkNotice: false),
            ),
          );
      await feedbackBookmark(t);
      expect(find.byType(AppActionFeedback), findsNothing);
      f.base.repository.failure = AppFailureKind.permissionDenied;
      // A rejected removal must remain visible even with success notices disabled.
      // The existing repository only substitutes addition failures; restore false.
      await feedbackBookmark(t);
      await feedbackBookmark(t);
      expect(shown(t).tone, AppActionFeedbackTone.failure);
    },
  );
  testWidgets('account change clears visible feedback', (t) async {
    final f = await mount(t);
    await feedbackBookmark(t);
    f.base.container.read(viewerScopeProvider.notifier).change();
    await settleViewer(t);
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets('repository replacement clears visible feedback', (t) async {
    final f = await mount(t);
    await feedbackBookmark(t);
    f.base.activeRepository = DetailRepository(f.base.work);
    f.base.container.invalidate(artworkRepositoryProvider);
    await settleViewer(t);
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets('late bookmark completion cannot announce in a new account', (
    t,
  ) async {
    final f = await mount(t);
    f.base.repository.pendingWrite = Completer<void>();
    await t.ensureVisible(detailKey('bookmark-100000001'));
    await settleViewer(t);
    await t.tap(detailKey('bookmark-100000001'));
    await t.pump();
    f.base.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    f.base.repository.pendingWrite!.complete();
    await settleViewer(t);
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets('success feedback expires and can be swiped away', (t) async {
    await mount(t);
    await feedbackBookmark(t);
    await t.drag(find.byType(AppActionFeedback), const Offset(0, 100));
    await t.pumpAndSettle();
    expect(find.byType(AppActionFeedback), findsNothing);
    await feedbackBookmark(t);
    await feedbackBookmark(t);
    expect(find.byType(AppActionFeedback), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets('new result replaces prior failure instead of leaving a queue', (
    t,
  ) async {
    final f = await mount(t);
    f.base.repository.failure = AppFailureKind.permissionDenied;
    await feedbackBookmark(t);
    f.base.repository.failure = null;
    await feedbackBookmark(t);
    expect(find.byType(AppActionFeedback), findsOneWidget);
    expect(shown(t).message, '已公开收藏');
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets(
    'download waits for persistence and suppresses duplicate clicks',
    (t) async {
      final f = await mount(t);
      f.store.jobGate = Completer<void>();
      await t.tap(detailKey('save-original-100000001'));
      await t.pump();
      await t.tap(detailKey('save-original-100000001'));
      await t.pump();
      expect(f.store.jobWrites, 1);
      expect(find.byType(AppActionFeedback), findsNothing);
      f.store.jobGate!.complete();
      await settleViewer(t);
      expect(shown(t).message, '已加入下载队列');
      expect(f.manager.state.jobs, hasLength(1));
    },
  );
  testWidgets(
    'download storage failure reports local failure and explicit retry succeeds',
    (t) async {
      final f = await mount(t);
      f.store.failJob = true;
      await feedbackSave(t);
      expect(shown(t).message, '本机保存失败，可稍后重试');
      expect(shown(t).tone, AppActionFeedbackTone.failure);
      expect(f.store.jobs, isEmpty);
      expect(f.transport.started, isEmpty);
      await t.pump(const Duration(seconds: 7));
      expect(f.store.jobWrites, 1);
      f.store.failJob = false;
      await feedbackSave(t);
      expect(shown(t).message, '已加入下载队列');
      expect(f.store.jobs, hasLength(1));
    },
  );
  testWidgets(
    'repeated saved page reports existing list entry without new job writes',
    (t) async {
      final f = await mount(t);
      await feedbackSave(t);
      final writes = f.store.jobWrites;
      await feedbackSave(t);
      expect(shown(t).message, '已在下载列表中');
      expect(f.store.jobWrites, writes);
      expect(f.store.jobs, hasLength(1));
    },
  );
  testWidgets('download feedback keeps the real management route action', (
    t,
  ) async {
    final f = await mount(t);
    await feedbackSave(t);
    final bar = t.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.action, isNotNull);
    await t.tap(find.text(bar.action!.label));
    await settleViewer(t);
    expect(
      f.base.container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .last
          .matchedLocation,
      '/downloads',
    );
  });
  testWidgets('manager replacement discards pending download result', (
    t,
  ) async {
    final f = await mount(t);
    f.store.jobGate = Completer<void>();
    await t.tap(detailKey('save-original-100000001'));
    await t.pump();
    f.activeManager = null;
    f.base.container.invalidate(downloadManagerProvider);
    await t.pump();
    f.store.jobGate!.complete();
    await settleViewer(t);
    expect(find.byType(AppActionFeedback), findsNothing);
  });
  testWidgets(
    'copy success waits, suppresses duplicates and closes the share sheet',
    (t) async {
      final f = await mount(t);
      await feedbackShare(t);
      f.base.links.pendingCopy = Completer<void>();
      await t.tap(detailKey('artwork-share-copy'));
      await t.pump();
      await t.tap(detailKey('artwork-share-copy'));
      await t.pump();
      expect(f.base.links.copied, ['100000001']);
      expect(find.text('已复制作品链接'), findsNothing);
      f.base.links.pendingCopy!.complete();
      await settleViewer(t);
      expect(detailKey('artwork-share-sheet'), findsNothing);
      expect(shown(t).message, '已复制作品链接');
    },
  );
  testWidgets('copy failure keeps the sheet and retries only on user action', (
    t,
  ) async {
    final f = await mount(t);
    f.base.links.fails = true;
    await feedbackShare(t);
    await detailTap(t, 'artwork-share-copy');
    expect(detailKey('artwork-share-sheet'), findsOneWidget);
    expect(find.text('操作未完成，请重试'), findsOneWidget);
    expect(find.byType(AppActionFeedback), findsNothing);
    f.base.links.fails = false;
    await detailTap(t, 'artwork-share-copy');
    expect(f.base.links.copied, hasLength(2));
    expect(shown(t).message, '已复制作品链接');
  });
  testWidgets('account switch during copy discards the old completion', (
    t,
  ) async {
    final f = await mount(t);
    await feedbackShare(t);
    f.base.links.pendingCopy = Completer<void>();
    await t.tap(detailKey('artwork-share-copy'));
    await t.pump();
    f.base.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    f.base.links.pendingCopy!.complete();
    await settleViewer(t);
    expect(find.text('已复制作品链接'), findsNothing);
    expect(detailKey('artwork-share-sheet'), findsNothing);
  });
  testWidgets(
    'single live region exposes message without decorative icon label',
    (t) async {
      final semantics = t.ensureSemantics();
      await mount(t);
      await feedbackBookmark(t);
      final nodes = <SemanticsNode>[];
      void visit(SemanticsNode n) {
        nodes.add(n);
        n.visitChildren((c) {
          visit(c);
          return true;
        });
      }

      t.binding.rootPipelineOwner.visitChildren((owner) {
        final root = owner.semanticsOwner?.rootSemanticsNode;
        if (root != null) visit(root);
      });
      expect(
        nodes.where(
          (n) =>
              n.getSemanticsData().flagsCollection.isLiveRegion &&
              n.label.contains('已公开收藏'),
        ),
        hasLength(1),
      );
      semantics.dispose();
    },
  );
  testWidgets('detail feedback sits sixteen pixels above bottom safe area', (
    t,
  ) async {
    final f = await mount(t);
    await feedbackBookmark(t);
    expect(
      t.getRect(detailKey('action-feedback-body')),
      const Rect.fromLTWH(16, 746, 358, 48),
    );
    expect(
      t.getRect(detailKey('action-feedback-icon')),
      const Rect.fromLTWH(30, 761.5, 17, 17),
    );
    expect(
      t.getTopLeft(detailKey('action-feedback-text')),
      const Offset(55, 763),
    );
    final close = detailKey('action-feedback-close');
    final glyph = find.descendant(
      of: close,
      matching: find.byType(AppGlyphIcon),
    );
    expect(t.getSize(close), const Size.square(48));
    expect(t.getRect(glyph), const Rect.fromLTWH(346, 763, 14, 14));
    expect(t.widget<AppGlyphIcon>(glyph).glyph, AppGlyph.close);
    expect(t.widget<AppGlyphIcon>(glyph).color, const Color(0xCCFFFFFF));
    await t.tap(close);
    await settleViewer(t);
    expect(find.byType(AppActionFeedback), findsNothing);
    expect(f.base.repository.writes, 1);
    expect(
      f.base.container.read(bookmarkProvider('100000001')).isBookmarked,
      isTrue,
    );
  });
  for (final bottomBar in [false, true]) {
    testWidgets(
      'long large dark feedback avoids keyboard and bottom bar $bottomBar',
      (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final messenger = GlobalKey<ScaffoldMessengerState>();
        await t.pumpWidget(
          MaterialApp(
            scaffoldMessengerKey: messenger,
            theme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
                viewInsets: const EdgeInsets.only(bottom: 240),
                padding: const EdgeInsets.only(top: 24, bottom: 34),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: const Text('合成页面'),
              bottomNavigationBar: bottomBar
                  ? const SizedBox(
                      key: ValueKey('fixture-bottom-bar'),
                      height: 60,
                    )
                  : null,
            ),
          ),
        );
        presentAppActionFeedback(
          messenger.currentState,
          appActionFeedback(
            message: '收藏结果待确认，请先核对状态。保留当前内容与输入，稍后从原位置继续。',
            tone: AppActionFeedbackTone.information,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        await t.pumpAndSettle();
        final r = t.getRect(detailKey('action-feedback-body'));
        expect(r.height, greaterThan(48));
        expect(r.left, 16);
        expect(r.right, 304);
        expect(r.bottom, lessThanOrEqualTo(384));
        expect(t.takeException(), isNull);
      },
    );
  }
}

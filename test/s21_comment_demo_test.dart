import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/features/comments/application/novel_comment_tools.dart';
import 'package:pixivo/features/comments/data/demo_comment_repository.dart';
import 'package:pixivo/features/comments/data/demo_novel_comments.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/novel_comment_tools.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';

Finder _k(String key) => find.byKey(ValueKey(key));
const _root = CommentQuery.novel('810001');
const _thread = CommentQuery.novel('810001', parentId: DemoNovelComments.moon);

class _Preview {
  _Preview(this.t);
  final WidgetTester t;
  final screen = GlobalKey();
  final container = ProviderContainer(
    overrides: [
      ...demoInteractionOverrides,
      artworkRepositoryOverride,
      artistRepositoryOverride,
      demoCurrentUserIdOverride,
    ],
  );

  Future<void> mount() async {
    await prepareCloseoutView(t, narrow: false);
    final router = GoRouter(
      initialLocation: '/novels/810001/comments',
      routes: [
        GoRoute(
          path: '/novels/:id/comments',
          builder: (_, s) => NovelCommentsPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/comments/:commentId/replies',
          builder: (_, s) => NovelCommentsPage(
            id: s.pathParameters['id']!,
            parentId: s.pathParameters['commentId'],
          ),
        ),
      ],
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (_, child) => RepaintBoundary(key: screen, child: child),
        ),
      ),
    );
    await settleImageWidgets(t);
    expect(find.text('演示'), findsOneWidget);
  }

  Future<void> tap(String key) async {
    await t.tap(_k(key));
    await settleImageWidgets(t);
  }

  Future<void> translate(String key) async {
    await t.tap(_k(key));
    await t.pump();
    expect(find.text('翻译中…'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
  }

  Future<void> ask(String id) async {
    await tap('comment-more-$id');
    await tap('comment-menu-delete');
    expect(_k('nc-delete-dialog'), findsOneWidget);
  }

  Future<void> shot(String board, List<String> keys) async {
    for (final key in keys) {
      final box = t.getRect(_k(key));
      debugPrint(
        'geometry $board $key ${box.left} ${box.top} ${box.width} ${box.height}',
      );
    }
    await closeoutShot(t, screen, 's21-comment-final-$board');
  }
}

void main() {
  test('unconfigured and online modes never expose demo tools', () {
    for (final online in [false, true]) {
      final c = ProviderContainer(
        overrides: [
          if (online) appDataModeProvider.overrideWithValue(AppDataMode.online),
          enableDemoInteractionsProvider.overrideWithValue(online),
          demoCurrentUserIdOverride,
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(novelCommentToolsProvider), isNull);
    }
  });

  testWidgets('X1.13 one toggle for parent, preview and both replies', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount();
    await p.translate('nc-translate-920001');
    final samples = DemoNovelComments.samples;
    for (final id in ['920001', '920006']) {
      expect(find.text(samples[id]!.$2), findsOneWidget);
      expect(find.text(samples[id]!.$1), findsNothing);
    }
    expect(find.text(samples['920002']!.$1), findsOneWidget);
    expect(find.text('译文'), findsOneWidget);
    await p.shot('X1.13', [
      'comment-920001',
      'comment-body-920001',
      'comment-preview-body-920006',
      'comment-reply-920001-label',
      'nc-translate-920001-label',
      'nc-translate-920001',
      'comment-preview-920001',
    ]);
    await p.tap('comment-replies-920001');
    expect(_k('nc-reply-heading'), findsOneWidget);
    for (final id in ['920001', '920006', '920007']) {
      expect(find.text(samples[id]!.$2), findsOneWidget);
    }
    await p.tap('nc-translate-920001');
    for (final id in ['920001', '920006', '920007']) {
      expect(find.text(samples[id]!.$1), findsOneWidget);
      expect(find.text(samples[id]!.$2), findsNothing);
    }
    await p.ask('920007');
    await p.tap('nc-delete-confirm');
    expect(_k('comment-920007'), findsNothing);
    expect(_k('comment-920006'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('X1.14 source survives failure and inline retry works', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount();
    final sample = DemoNovelComments.samples['920002']!;
    await p.translate('nc-translate-920002');
    expect(find.text(sample.$1), findsOneWidget);
    expect(find.text('翻译暂不可用 · 重试'), findsOneWidget);
    await p.shot('X1.14', [
      'comment-reply-920002-label',
      'nc-translate-920002-label',
      'nc-translate-retry-920002-label',
    ]);
    final button = t.getRect(_k('nc-translate-920002-label'));
    final retry = t.getRect(_k('nc-translate-retry-920002-label'));
    expect(retry.top, button.top);
    expect(retry.left - button.right, closeTo(8, 0.5));
    await p.translate('nc-translate-retry-920002');
    expect(find.text(sample.$2), findsOneWidget);
    expect(_k('nc-translate-retry-920002'), findsNothing);
  });

  testWidgets('X1.8 X1.16 cancel, retain on failure and retry own comment', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount();
    await p.tap('comment-more-920001');
    expect(_k('comment-menu-delete'), findsNothing);
    await p.tap('comment-menu-cancel');
    await p.ask('920003');
    await p.shot('X1.8', [
      'nc-delete-dialog',
      'nc-delete-icon',
      'nc-delete-title',
      'nc-delete-body',
      'nc-delete-cancel',
      'nc-delete-confirm',
    ]);
    await p.tap('nc-delete-cancel');
    expect(_k('comment-920003'), findsOneWidget);
    await p.ask('920003');
    await p.tap('nc-delete-confirm');
    expect(find.text('删除失败，原评论已保留'), findsOneWidget);
    expect(_k('comment-920003'), findsOneWidget);
    await p.shot('X1.16', [
      'nc-delete-feedback',
      'action-feedback-icon',
      'action-feedback-text',
      'nc-delete-recover',
      'comment-input-bar',
    ]);
    expect(
      t.getRect(_k('comment-input-bar')).top -
          t.getRect(_k('nc-delete-feedback')).bottom,
      16,
    );
    await p.tap('nc-delete-recover');
    expect(_k('comment-920003'), findsNothing);
    expect(find.text('演示评论已删除'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('uncertain removal locks writes until read-only verification', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount();
    await p.ask('920004');
    await p.tap('nc-delete-confirm');
    expect(find.text('核对结果'), findsOneWidget);
    final provider = commentRemovalProvider(_root);
    final task = p.container.read(provider)!;
    expect(task.phase, RemovalPhase.uncertain);
    await p.container.read(provider.notifier).remove(task.target);
    expect(p.container.read(provider), same(task));
    await p.tap('nc-delete-recover');
    expect(_k('comment-920004'), findsNothing);
    expect(p.container.read(provider)?.phase, RemovalPhase.deleted);
    await t.pump(const Duration(seconds: 4));
  });

  test(
    'a stamp needs no translation, unmapped text prevents partial results',
    () async {
      final repo = DemoCommentRepository(sampleNovelComments: true);
      final stamp = await repo.addComment(
        _thread,
        const CommentDraft(stampId: '101'),
      );
      final translated = await repo.translateThread(_thread);
      expect(translated?.length, 3);
      expect(translated?.containsKey(stamp.id), isFalse);
      await repo.addComment(
        _thread,
        const CommentDraft(text: 'A new demo reply'),
      );
      expect(await repo.translateThread(_thread), isNull);
      final parent = (await repo.fetchComments(_root)).items.first;
      expect(
        await repo.removeComment(_root, parent, 'demo-viewer'),
        CommentDeleteResult.retained,
      );
    },
  );
}

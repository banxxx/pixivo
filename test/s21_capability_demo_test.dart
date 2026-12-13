import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/presentation/manga_reader_page.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';
import 'package:pixivo/features/settings/application/feedback_controller.dart';
import 'package:pixivo/features/settings/presentation/feedback_page.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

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
      mangaSystemUiProvider.overrideWithValue((_) async {}),
      translationRepositoryProvider.overrideWith(
        (_) => throw StateError('Unexpected service lookup'),
      ),
      feedbackAttachmentPickerProvider.overrideWithValue(null),
    ],
  );

  Future<void> mount({bool reader = false, bool narrow = false}) async {
    await prepareCloseoutView(t, narrow: narrow);
    final router = GoRouter(
      initialLocation: reader
          ? '/artworks/demo-chapter-1/read'
          : '/settings/feedback',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(),
          routes: [
            GoRoute(path: 'feedback', builder: (_, _) => const FeedbackPage()),
          ],
        ),
        GoRoute(
          path: '/artworks/:id/read',
          builder: (_, s) =>
              MangaReaderPage(artworkId: s.pathParameters['id']!),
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
          theme: narrow ? AppTheme.dark : AppTheme.light,
          debugShowCheckedModeBanner: false,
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
    if (reader) {
      await t.pump(const Duration(milliseconds: 400));
      await settleImageWidgets(t);
      expect(find.byType(MangaSampleDialogue), findsWidgets);
      await t.tapAt(const Offset(195, 422));
      // PhotoView defers the single tap until its double tap window closes.
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      await tap('manga-translation');
    }
  }

  Future<void> tap(String key) async {
    final finder = _key(key);
    expect(finder, findsOneWidget, reason: key);
    if (finder.hitTestable().evaluate().isEmpty) {
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
    }
    await t.tap(finder);
    await settleImageWidgets(t);
  }

  Future<void> shot(String name, List<String> keys) async {
    await closeoutShot(t, screen, 's21-capability-$name');
    for (final key in keys) {
      final rect = t.getRect(_key(key));
      debugPrint(
        'RECT $name $key ${rect.left} ${rect.top} ${rect.width} ${rect.height}',
      );
    }
  }

  FeedbackState get feedback => container.read(feedbackControllerProvider);
}

void main() {
  test('114 sample providers are explicit and excluded online', () {
    for (final container in [
      ProviderContainer(),
      ProviderContainer(
        overrides: [
          ...demoInteractionOverrides,
          appDataModeProvider.overrideWithValue(AppDataMode.online),
        ],
      ),
    ]) {
      addTearDown(container.dispose);
      expect(container.read(mangaTranslationEngineProvider), isNull);
      expect(container.read(mangaTypesetterProvider).verticalEnabled, isFalse);
      expect(container.read(feedbackRepositoryProvider), isNull);
      expect(container.read(feedbackSamplePickersProvider), isEmpty);
      expect(container.read(feedbackEnvironmentReaderProvider), isNull);
    }
  });

  testWidgets('114 chapter partial result, retry, comparison and layout', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount(reader: true);
    final engine =
        p.container.read(mangaTranslationEngineProvider)! as MangaSampleEngine;
    expect(
      engine.originals(
        'demo-chapter-1',
        MangaTranslationPage(0, Uri.parse('asset:///assets/demo/window.webp')),
      ),
      isNull,
    );
    expect(find.textContaining('本地演示'), findsOneWidget);
    expect(_key('manga-ai-service'), findsNothing);
    await p.shot('S3.7', ['manga-sheet-surface', 'manga-ai-start']);
    await p.tap('manga-ai-target');
    expect(_key('manga-ai-language-english'), findsOneWidget);
    expect(find.text('Hi again!'), findsOneWidget);
    await p.shot('S3.8', ['manga-sheet-surface', 'manga-ai-language-done']);
    await p.tap('manga-ai-language-done');
    await p.tap('manga-ai-whole');
    await t.tap(_key('manga-ai-start'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(_key('manga-ai-task-bar'), findsOneWidget);
    final bar = t.getRect(_key('manga-ai-task-bar'));
    debugPrint(
      'RECT S3.9 manga-ai-task-bar ${bar.left} ${bar.top} ${bar.width} ${bar.height}',
    );
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 900));
    }
    await t.pumpAndSettle();
    await p.tap('manga-ai-result');
    expect(find.text('本话翻译部分完成'), findsOneWidget);
    expect(find.text('2 页已翻译'), findsOneWidget);
    expect(_key('manga-ai-failed-2'), findsOneWidget);
    await p.shot('S3.16', ['manga-sheet-surface', 'manga-ai-retry']);
    await p.tap('manga-ai-retry');
    expect(_key('manga-ai-task-bar'), findsNothing);
    expect(_key('manga-overlay-0'), findsOneWidget);
    await p.shot('S3.10', [
      'manga-bottom-controls',
      'manga-region-0-line-0',
      'manga-region-0-line-1',
      'manga-region-0-line-2',
    ]);
    await p.tap('manga-show-original');
    expect(_key('manga-overlay-0'), findsNothing);
    expect(find.byType(MangaSampleDialogue), findsWidgets);
    expect(_key('manga-progress-slider'), findsOneWidget);
    expect(_key('manga-text-actions'), findsNothing);
    expect(t.getRect(_key('manga-bottom-controls')).top, 646);
    await p.shot('original-aligned', ['manga-bottom-controls']);
    await p.tap('manga-show-translated');
    await p.tap('manga-open-text-list');
    await p.shot('S3.31', ['manga-sheet-surface']);
    await p.tap('manga-text-row-line-1');
    expect(find.text('また会えたね。'), findsOneWidget);
    expect(find.text('又见到你了。'), findsOneWidget);
    await p.shot('S3.11', ['manga-sheet-surface']);
    await p.tap('manga-region-retry');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(find.text('又见面了。'), findsOneWidget);
    await p.tap('manga-region-layout');
    await p.tap('manga-layout-horizontal');
    await p.shot('S3.32', ['manga-sheet-surface', 'manga-layout-apply']);
    await p.tap('manga-layout-apply');
    expect(find.textContaining('已更新 1 处排版'), findsOneWidget);
    await p.tap('manga-open-typesetting');
    await p.tap('manga-layout-vertical');
    await p.tap('manga-layout-apply');
    expect(_key('manga-layout-undo'), findsOneWidget);
    await p.tap('manga-layout-undo');
    await p.tap('manga-translation');
    expect(find.text('3 页已翻译'), findsOneWidget);
    await p.tap('manga-ai-continue');
    expect(_key('manga-overlay-0'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('114 single page no text, cancellation and recoverable failure', (
    t,
  ) async {
    final p = _Preview(t);
    final controller = MangaTranslationController(
      engine: p.container.read(mangaTranslationEngineProvider),
      isCurrent: () => true,
    );
    addTearDown(p.container.dispose);
    addTearDown(controller.dispose);
    final model = (controller.engine! as MangaSampleEngine).model;
    MangaTranslationRequest request(int index, String asset) =>
        MangaTranslationRequest(
          artworkId: 'demo-chapter-2',
          model: model,
          sourceLanguage: MangaLanguage.automatic,
          targetLanguage: MangaLanguage.english,
          pages: [
            MangaTranslationPage(
              index,
              Uri.parse('asset:///assets/demo/$asset.webp'),
            ),
          ],
        );
    final empty = request(1, 'pumpkin');
    final first = controller.start(empty);
    await t.pump(const Duration(seconds: 1));
    expect(await first, isTrue);
    expect(controller.noText, 1);
    final page = request(2, 'silver');
    final stopped = controller.start(page);
    controller.cancel();
    await t.pump(const Duration(seconds: 1));
    await stopped;
    expect(controller.pages.single.phase, MangaTranslationPhase.cancelled);
    final resumed = controller.resumeCancelled();
    await t.pump(const Duration(seconds: 1));
    await resumed;
    expect(controller.failed, [2]);
    final retry = controller.retryFailures();
    await t.pump(const Duration(seconds: 1));
    await retry;
    expect(
      controller.pages.single.result!.regions.first.translated,
      'It stopped.',
    );
  });

  testWidgets('114 feedback sample choice, remove, rejection and receipt', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount();
    const text = '切换图片来源后，部分缩略图没有加载出来。\n返回页面后重新进入，图片恢复显示。';
    await t.enterText(_key('feedback-description'), text);
    await t.pumpAndSettle();
    await p.tap('feedback-environment-panel');
    expect(p.feedback.draft.includeEnvironment, isTrue);
    await p.shot('O41', [
      'information-heading',
      'feedback-attachment-panel',
      'feedback-environment-panel',
      'feedback-submit',
    ]);
    await p.tap('feedback-attachment-panel');
    await p.shot('O41-picker', ['feedback-sample-0']);
    await p.tap('feedback-sample-0');
    expect(p.feedback.draft.attachments.single.isValid, isTrue);
    await t.tap(find.byTooltip('移除截图 1'));
    await t.pumpAndSettle();
    expect(p.feedback.draft.attachments, isEmpty);
    await p.tap('feedback-submit');
    await t.pump(const Duration(milliseconds: 750));
    await t.pumpAndSettle();
    expect(find.text('重新模拟提交'), findsOneWidget);
    expect(p.feedback.draft.description, text);
    await p.shot('O43', ['feedback-error', 'feedback-submit']);
    await p.tap('feedback-submit');
    await t.pump(const Duration(milliseconds: 750));
    await t.pumpAndSettle();
    expect(p.feedback.receipt?.id, 'demo-local');
    expect(find.text('演示提交成功'), findsOneWidget);
    expect(find.text('反馈已提交'), findsNothing);
    await p.shot('O42', ['feedback-receipt', 'feedback-done']);
    await p.tap('feedback-done');
    expect(find.byType(FeedbackPage), findsNothing);
  });

  testWidgets('114 narrow dark suggestion retains sample on cancel', (t) async {
    final p = _Preview(t);
    await p.mount(narrow: true);
    await p.tap('feedback-category-suggestion');
    await t.enterText(_key('feedback-description'), '示例建议');
    await t.pumpAndSettle();
    await p.tap('feedback-attachment-panel');
    await p.tap('feedback-sample-2');
    await p.tap('feedback-submit');
    expect(p.feedback.submitting, isTrue);
    p.container.read(feedbackControllerProvider.notifier).cancel();
    await t.pump(const Duration(seconds: 1));
    expect(p.feedback.canSubmit, isTrue);
    expect(p.feedback.draft.attachments.length, 1);
    await p.tap('feedback-submit');
    await t.pump(const Duration(seconds: 1));
    expect(p.feedback.receipt?.id, 'demo-local');
    expect(t.takeException(), isNull);
  });
}

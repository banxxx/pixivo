import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/presentation/manga_translation_sheets.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../support/manga_reader_fakes.dart';
import '../../support/manga_translation_fakes.dart';

Future<MangaFixture> mountAi(
  WidgetTester t, {
  SyntheticMangaTranslationEngine? engine,
  MangaTranslationMemorySettings? settings,
  bool unknown = false,
  bool missing = false,
  bool paired = false,
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  final local = MangaReaderLocal();
  if (paired) {
    await local.savePreferences(
      const MangaReadingPreferences(doublePage: true),
    );
  }
  final f = MangaFixture(
    local: local,
    detail: mangaReaderDetail(known: !unknown, missing: missing ? 3 : null),
    translations: engine,
    translationSettings: settings ?? MangaTranslationMemorySettings(),
  );
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  await showMangaControls(t);
  await mangaTap(t, 'manga-translation');
  return f;
}

void main() {
  testWidgets(
    'S3 AI dismissed config lookup releases timeout and ignores late reply',
    (t) async {
      final settings = MangaTranslationMemorySettings()..readGate = Completer();
      await mountAi(t, settings: settings);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await mangaTap(t, 'manga-sheet-close');
      settings.readGate!.complete(settings.directory);
      await mangaPump(t);
      expect(mangaKey('manga-ai-connect-sheet'), findsNothing);
      expect(mangaKey('manga-ai-panel'), findsNothing);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(settings.credentialReads, 0);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'S3 AI leaving reader cancels pending work without queuing another page',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()
        ..gates[11] = Completer<MangaTranslationResult>();
      final f = await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-whole');
      await mangaTap(t, 'manga-ai-start');
      final call = engine.calls.single;
      f.router.go('/artworks/manga-synthetic');
      await mangaPump(t);
      expect(call.signal.isCancelled, isTrue);
      engine.gates[11]!.complete(
        SyntheticMangaTranslationEngine.result(call.request, call.page),
      );
      await mangaPump(t);
      expect(engine.calls.length, 1);
      expect(mangaKey('manga-ai-task-bar'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'S3 AI continuous language modal preserves fractional reading offset',
    (t) async {
      final local = MangaReaderLocal();
      await local.savePreferences(
        const MangaReadingPreferences(mode: MangaReadingMode.continuous),
      );
      final f = MangaFixture(
        local: local,
        translations: SyntheticMangaTranslationEngine(),
        translationSettings: MangaTranslationMemorySettings(),
      );
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      final sc = t
          .widget<ListView>(mangaKey('manga-continuous-list'))
          .controller!;
      sc.jumpTo(sc.offset + 141);
      await mangaPump(t);
      final offset = sc.offset;
      await showMangaControls(t);
      await mangaTap(t, 'manga-translation');
      await mangaTap(t, 'manga-ai-target');
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-sheet-close');
      expect(
        t
            .widget<ListView>(mangaKey('manga-continuous-list'))
            .controller!
            .offset,
        closeTo(offset, .1),
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('S3 AI unavailable engine cannot start or request credentials', (
    t,
  ) async {
    final settings = MangaTranslationMemorySettings();
    await mountAi(t, settings: settings);
    expect(find.text('模型仅提供文字翻译；漫画识别与译文覆盖尚未接入，当前继续阅读原图。'), findsOneWidget);
    expect(
      t.widget<MangaAiButton>(mangaKey('manga-ai-start')).onPressed,
      isNull,
    );
    expect(settings.credentialReads, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'S3 AI language draft commits only on done and survives panel reopen',
    (t) async {
      final engine = SyntheticMangaTranslationEngine();
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-target');
      expect(mangaKey('manga-ai-language-automatic'), findsNothing);
      await mangaTap(t, 'manga-ai-language-english');
      await mangaTap(t, 'manga-sheet-close');
      expect(find.text('简体中文'), findsOneWidget);
      await mangaTap(t, 'manga-ai-target');
      await mangaTap(t, 'manga-ai-language-english');
      await mangaTap(t, 'manga-ai-language-done');
      expect(find.text('English'), findsOneWidget);
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-translation');
      expect(find.text('English'), findsOneWidget);
      expect(find.byType(AppFrostedModalSurface), findsOneWidget);
      expect(engine.calls, isEmpty);
    },
  );

  testWidgets(
    'S3 AI source language uses supported choices and captured target',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()
        ..sourceLanguages = {MangaLanguage.automatic, MangaLanguage.japanese};
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-source');
      expect(mangaKey('manga-ai-language-english'), findsNothing);
      await mangaTap(t, 'manga-ai-language-japanese');
      await mangaTap(t, 'manga-ai-language-done');
      await mangaTap(t, 'manga-ai-start');
      expect(
        engine.calls.single.request.sourceLanguage,
        MangaLanguage.japanese,
      );
      expect(
        engine.calls.single.request.targetLanguage,
        MangaLanguage.simplifiedChinese,
      );
    },
  );

  testWidgets(
    'S3 AI settings round trip preserves language range reader and position',
    (t) async {
      final engine = SyntheticMangaTranslationEngine();
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-target');
      await mangaTap(t, 'manga-ai-language-english');
      await mangaTap(t, 'manga-ai-language-done');
      await mangaTap(t, 'manga-ai-whole');
      final gallery = t.element(find.byType(PhotoViewGallery));
      await mangaTap(t, 'manga-ai-service');
      await t.tap(find.text('返回漫画'));
      await mangaPump(t);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('开始翻译本话'), findsOneWidget);
      expect(
        identical(t.element(find.byType(PhotoViewGallery)), gallery),
        isTrue,
      );
      expect(engine.calls, isEmpty);
      expect(t.takeException(), isNull);
    },
  );

  for (final mode in ['unknown', 'missing']) {
    testWidgets('S3 AI $mode metadata cannot start whole chapter', (t) async {
      final engine = SyntheticMangaTranslationEngine();
      await mountAi(
        t,
        engine: engine,
        unknown: mode == 'unknown',
        missing: mode == 'missing',
      );
      await mangaTap(t, 'manga-ai-whole');
      expect(
        t.widget<MangaAiButton>(mangaKey('manga-ai-start')).onPressed,
        isNull,
      );
      expect(find.text('页数或图片元数据尚不完整，暂不能翻译整话。'), findsOneWidget);
      await mangaTap(t, 'manga-ai-current');
      await mangaTap(t, 'manga-ai-start');
      expect(engine.calls.map((v) => v.page.index), [11]);
    });
  }

  testWidgets(
    'S3 AI reading while processing does not expand captured page range',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()
        ..gates[11] = Completer<MangaTranslationResult>();
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-start');
      expect(mangaKey('manga-ai-task-bar'), findsOneWidget);
      await mangaTap(t, 'manga-next');
      expect(find.text('13 / 28'), findsOneWidget);
      expect(engine.calls.single.request.pages.map((p) => p.index), [11]);
      await showMangaControls(t);
      expect(mangaKey('manga-ai-task-bar'), findsNothing);
      await showMangaControls(t);
      await mangaTap(t, 'manga-ai-cancel');
      final call = engine.calls.single;
      engine.gates[11]!.complete(
        SyntheticMangaTranslationEngine.result(call.request, call.page),
      );
      await mangaPump(t);
      await mangaTap(t, 'manga-ai-result');
      expect(find.text('剩余翻译已取消'), findsOneWidget);
      expect(find.text('0 页已翻译'), findsOneWidget);
      expect(engine.calls.length, 1);
    },
  );

  testWidgets('S3 AI current spread captures only real adjacent pages', (
    t,
  ) async {
    final engine = SyntheticMangaTranslationEngine();
    await mountAi(t, engine: engine, paired: true, size: const Size(844, 600));
    expect(find.text('当前双页 · 11–12'), findsOneWidget);
    await mangaTap(t, 'manga-ai-start');
    expect(engine.calls.map((v) => v.page.index), [10, 11]);
    expect(t.takeException(), isNull);
  });

  testWidgets('S3 AI failed page retries without replacing readable gallery', (
    t,
  ) async {
    final engine = SyntheticMangaTranslationEngine()..failures.add(11);
    await mountAi(t, engine: engine);
    final gallery = t.element(find.byType(PhotoViewGallery));
    await mangaTap(t, 'manga-ai-start');
    await mangaTap(t, 'manga-ai-result');
    expect(find.text('本页翻译未完成'), findsOneWidget);
    expect(find.textContaining('untrusted'), findsNothing);
    engine.failures.clear();
    await mangaTap(t, 'manga-ai-retry');
    expect(engine.calls.map((v) => v.page.index), [11, 11]);
    expect(
      identical(t.element(find.byType(PhotoViewGallery)), gallery),
      isTrue,
    );
    expect(find.text('12 / 28'), findsOneWidget);
  });

  testWidgets(
    'S3 AI whole chapter summary counts actual results and retries failures only',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()
        ..failures.addAll([17, 22])
        ..empty.addAll([12, 13]);
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-whole');
      await mangaTap(t, 'manga-ai-start');
      expect(engine.calls.first.page.index, 11);
      await mangaTap(t, 'manga-ai-result');
      expect(find.text('24 页已翻译'), findsOneWidget);
      expect(find.text('2 页未识别到文字 · 2 页翻译失败'), findsOneWidget);
      engine.failures.clear();
      await mangaTap(t, 'manga-ai-retry');
      expect(engine.calls.skip(28).map((v) => v.page.index), [17, 22]);
      expect(mangaKey('manga-ai-task-bar'), findsNothing);
      await mangaTap(t, 'manga-translation');
      expect(find.text('26 页已翻译'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'S3 AI failed-page view jumps to original without starting more work',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()..failures.add(17);
      await mountAi(t, engine: engine);
      await mangaTap(t, 'manga-ai-whole');
      await mangaTap(t, 'manga-ai-start');
      await mangaTap(t, 'manga-ai-result');
      await mangaTap(t, 'manga-ai-failed-17');
      expect(find.text('18 / 28'), findsOneWidget);
      expect(engine.calls.length, 28);
    },
  );

  testWidgets('S3 AI no text is explicit and recognition requires an action', (
    t,
  ) async {
    final engine = SyntheticMangaTranslationEngine()..empty.add(11);
    await mountAi(t, engine: engine);
    await mangaTap(t, 'manga-ai-start');
    await mangaTap(t, 'manga-ai-result');
    expect(find.text('未识别到可翻译文字'), findsOneWidget);
    expect(engine.calls.length, 1);
    engine.empty.clear();
    await mangaTap(t, 'manga-ai-recognize');
    expect(engine.calls.map((v) => v.page.index), [11, 11]);
  });

  for (final kind in [
    'account',
    'user',
    'local',
    'remote',
    'chapters',
    'engine',
    'configuration',
  ]) {
    testWidgets(
      'S3 AI $kind replacement cancels task and ignores late result',
      (t) async {
        final engine = SyntheticMangaTranslationEngine()
          ..gates[11] = Completer<MangaTranslationResult>();
        final f = await mountAi(t, engine: engine);
        await mangaTap(t, 'manga-ai-whole');
        await mangaTap(t, 'manga-ai-start');
        final call = engine.calls.single;
        if (kind == 'engine') {
          f.translations = SyntheticMangaTranslationEngine();
          f.container.invalidate(mangaTranslationEngineProvider);
        } else if (kind == 'configuration') {
          f.translationSettings = MangaTranslationMemorySettings(
            configured: false,
          );
          f.container.invalidate(translationRepositoryProvider);
        } else {
          f.change(kind);
        }
        await mangaPump(t);
        expect(call.signal.isCancelled, isTrue);
        engine.gates[11]!.complete(
          SyntheticMangaTranslationEngine.result(call.request, call.page),
        );
        await mangaPump(t);
        expect(engine.calls.length, 1);
        expect(mangaKey('manga-ai-task-bar'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('S3 AI content gate cancels work and removes stale panel', (
    t,
  ) async {
    final engine = SyntheticMangaTranslationEngine()
      ..gates[11] = Completer<MangaTranslationResult>();
    final f = await mountAi(t, engine: engine);
    await mangaTap(t, 'manga-ai-start');
    await mangaTap(t, 'manga-translation');
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(
            kind: HiddenContentKind.artwork,
            value: f.detail.artwork.id,
          ),
        );
    await mangaPump(t);
    expect(engine.calls.single.signal.isCancelled, isTrue);
    expect(mangaKey('manga-ai-panel'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('S3 AI background stops queue and keeps completed results', (
    t,
  ) async {
    final engine = SyntheticMangaTranslationEngine()
      ..gates[0] = Completer<MangaTranslationResult>();
    await mountAi(t, engine: engine);
    await mangaTap(t, 'manga-ai-whole');
    await mangaTap(t, 'manga-ai-start');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await mangaPump(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await mangaPump(t);
    await mangaTap(t, 'manga-ai-result');
    expect(find.text('1 页已翻译'), findsOneWidget);
    expect(engine.calls.map((v) => v.page.index), [11, 0]);
  });

  testWidgets('S3 AI configuration read failure retries without credentials', (
    t,
  ) async {
    final settings = MangaTranslationMemorySettings()..failRead = true;
    final engine = SyntheticMangaTranslationEngine();
    await mountAi(t, engine: engine, settings: settings);
    expect(find.text('翻译配置读取失败，请重试。'), findsOneWidget);
    settings.failRead = false;
    await mangaTap(t, 'manga-ai-service');
    expect(mangaKey('manga-ai-panel'), findsOneWidget);
    expect(settings.reads, 2);
    expect(settings.credentialReads, 0);
    expect(engine.calls, isEmpty);
  });

  testWidgets(
    'S3 AI small large-text language and result actions remain reachable',
    (t) async {
      final engine = SyntheticMangaTranslationEngine()..empty.add(11);
      await mountAi(t, engine: engine, scale: 2, size: const Size(320, 640));
      await mangaTap(t, 'manga-ai-target');
      await mangaTap(t, 'manga-ai-language-korean');
      expect(find.text('韩语'), findsOneWidget);
      await mangaTap(t, 'manga-ai-language-done');
      await mangaTap(t, 'manga-ai-start');
      await mangaTap(t, 'manga-ai-result');
      await mangaTap(t, 'manga-ai-recognize');
      expect(engine.calls.length, 2);
      expect(t.takeException(), isNull);
    },
  );
}

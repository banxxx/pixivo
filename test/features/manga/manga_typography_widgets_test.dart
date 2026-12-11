import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';
import 'package:pixivo/features/manga/presentation/manga_translation_sheets.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../support/manga_reader_fakes.dart';
import '../../support/manga_typography_fakes.dart';

void main() {
  testWidgets(
    'S3 long translation notice reports retained count and opens comparison',
    (t) async {
      final f = await mountTranslatedManga(t, target: MangaLanguage.english);
      addTearDown(() => f.dispose(t));
      expect(find.text('2 处译文较长，已保留原文'), findsOneWidget);
      expect(find.text('查看'), findsOneWidget);
      expect(
        t.widget<TextButton>(mangaKey('manga-layout-view')).onPressed,
        isNotNull,
      );
      await mangaTap(t, 'manga-layout-view');
      expect(mangaKey('manga-text-list'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'S3 text result original action restores original and progress slider without translating',
    (t) async {
      final engine = SyntheticMangaRegionEngine();
      final f = await mountTranslatedManga(t, engine: engine);
      addTearDown(() => f.dispose(t));
      await mangaTap(t, 'manga-translation');
      await mangaTap(t, 'manga-ai-read-original');
      expect(mangaKey('manga-overlay-11'), findsNothing);
      final slider = t.widget<Slider>(mangaKey('manga-progress-slider'));
      expect(slider.value, 11);
      slider.onChanged!(12);
      await mangaPump(t);
      expect(find.text('13 / 28'), findsOneWidget);
      expect(engine.calls.length, 1);
    },
  );
  testWidgets(
    'S3 text ambiguous neighboring regions use list without competing targets',
    (t) async {
      final e = SyntheticMangaRegionEngine();
      e.response = (request, page) => MangaTranslationResult(
        page: page,
        target: request.targetLanguage,
        noText: false,
        regions: [
          for (final id in ['a', 'b'])
            MangaTranslationRegion(
              id: id,
              original: '原文',
              translated: '译文',
              x: .4,
              y: .4,
              width: .1,
              height: .1,
              kind: MangaRegionKind.dialogue,
              shape: MangaRegionShape.rectangle,
              insideBubble: true,
              cleanupVerified: true,
              backgroundRgb: 0xffffff,
            ),
        ],
      );
      final f = await mountTranslatedManga(t, engine: e);
      addTearDown(() => f.dispose(t));
      expect(mangaKey('manga-region-11-a'), findsNothing);
      expect(mangaKey('manga-region-11-b'), findsNothing);
      await mangaTap(t, 'manga-open-text-list');
      await mangaTap(t, 'manga-text-row-b');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      expect(find.textContaining('第 2 处文字'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 text wide spread region opens its own page without altering spread',
    (t) async {
      final local = MangaReaderLocal();
      await local.savePreferences(
        const MangaReadingPreferences(doublePage: true),
      );
      final f = await mountTranslatedManga(
        t,
        local: local,
        size: const Size(844, 600),
      );
      addTearDown(() => f.dispose(t));
      final gallery = t.element(find.byType(PhotoViewGallery));
      await mangaTap(t, 'manga-region-11-r1');
      await t.pumpAndSettle();
      expect(find.textContaining('第 12 页 · 第 1 处文字'), findsOneWidget);
      await mangaTap(t, 'manga-text-return');
      expect(t.element(find.byType(PhotoViewGallery)), same(gallery));
      expect(
        (f.translations as SyntheticMangaRegionEngine).calls.map(
          (c) => c.page.index,
        ),
        [10, 11],
      );
    },
  );
  Future<MangaFixture> mount(
    WidgetTester t, {
    SyntheticMangaRegionEngine? engine,
    bool vertical = true,
    MangaLanguage target = MangaLanguage.simplifiedChinese,
    Size size = const Size(390, 844),
    double scale = 1,
    MangaReaderLocal? local,
  }) async {
    final f = await mountTranslatedManga(
      t,
      engine: engine,
      vertical: vertical,
      target: target,
      size: size,
      scale: scale,
      local: local,
    );
    addTearDown(() => f.dispose(t));
    return f;
  }

  Future<void> compare(WidgetTester t, String id) async {
    await mangaTap(t, 'manga-open-text-list');
    final title = find
        .descendant(
          of: mangaKey('manga-text-row-$id'),
          matching: find.byType(Text),
        )
        .at(1);
    await t.ensureVisible(title);
    await t.tap(title);
    await mangaPump(t);
  }

  testWidgets(
    'S3 text switching layers preserves image subtree page and request count',
    (t) async {
      final e = SyntheticMangaRegionEngine();
      await mount(t, engine: e);
      final gallery = t.element(find.byType(PhotoViewGallery));
      expect(mangaKey('manga-overlay-11'), findsOneWidget);
      await mangaTap(t, 'manga-show-original');
      expect(mangaKey('manga-overlay-11'), findsNothing);
      expect(t.element(find.byType(PhotoViewGallery)), same(gallery));
      await mangaTap(t, 'manga-show-translated');
      expect(mangaKey('manga-overlay-11'), findsOneWidget);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(e.calls.length, 1);
    },
  );
  testWidgets('S3 text next untranslated page never reuses previous overlay', (
    t,
  ) async {
    final e = SyntheticMangaRegionEngine();
    await mount(t, engine: e);
    await mangaTap(t, 'manga-next');
    expect(find.text('13 / 28'), findsOneWidget);
    expect(mangaKey('manga-overlay-12'), findsNothing);
    expect(find.text('本页暂无译文，继续显示原图。'), findsOneWidget);
    expect(
      t.widget<TextButton>(mangaKey('manga-open-text-list')).onPressed,
      isNull,
    );
    expect(e.calls.length, 1);
  });
  testWidgets(
    'S3 text direct region tap wins over blank-area controls toggle',
    (t) async {
      await mount(t);
      await mangaTap(t, 'manga-region-11-r1');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      expect(find.text('え？'), findsOneWidget);
      expect(find.text('咦？'), findsOneWidget);
      expect(find.byType(AppFrostedModalSurface), findsOneWidget);
      await t.pumpAndSettle();
      expect(
        t.getRect(mangaKey('manga-text-return')).bottom,
        lessThanOrEqualTo(844),
      );
      await mangaTap(t, 'manga-text-return');
      expect(mangaKey('manga-bottom-controls'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 text list selects actual region and local layout cancellation returns comparison',
    (t) async {
      await mount(t);
      await compare(t, 'r2');
      expect(find.text('また会えた。'), findsOneWidget);
      await mangaTap(t, 'manga-region-layout');
      expect(find.byType(AppFrostedModalSurface), findsOneWidget);
      await mangaTap(t, 'manga-layout-vertical');
      await mangaTap(t, 'manga-sheet-close');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      expect(find.text('又见到你了。'), findsOneWidget);
      await mangaTap(t, 'manga-region-layout');
      expect(
        t
            .widget<TextButton>(mangaKey('manga-layout-automatic'))
            .style!
            .backgroundColor!
            .resolve({}),
        const Color(0xffeaf0ff),
      );
    },
  );
  testWidgets(
    'S3 text page layout apply and undo never request translation or change page',
    (t) async {
      final e = SyntheticMangaRegionEngine();
      await mount(t, engine: e);
      await mangaTap(t, 'manga-open-typesetting');
      await mangaTap(t, 'manga-layout-vertical');
      await mangaTap(t, 'manga-layout-apply');
      expect(mangaKey('manga-layout-undo'), findsOneWidget);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(e.calls.length, 1);
      await mangaTap(t, 'manga-layout-undo');
      await mangaTap(t, 'manga-open-typesetting');
      expect(
        t
            .widget<TextButton>(mangaKey('manga-layout-automatic'))
            .style!
            .backgroundColor!
            .resolve({}),
        const Color(0xffeaf0ff),
      );
      expect(e.regionCalls, isEmpty);
    },
  );
  testWidgets('S3 text region layout only changes selected region', (t) async {
    await mount(t);
    await compare(t, 'r2');
    await mangaTap(t, 'manga-region-layout');
    await mangaTap(t, 'manga-layout-vertical');
    await mangaTap(t, 'manga-layout-apply');
    final overlay = t.widget<MangaTranslationOverlay>(
      find.byType(MangaTranslationOverlay).first,
    );
    expect(overlay.options(overlay.result.regions[1]).mode.name, 'vertical');
    expect(
      overlay.options(overlay.result.regions.first).mode.name,
      'automatic',
    );
  });
  testWidgets(
    'S3 text region retry shows busy error and retains original translation',
    (t) async {
      final e = SyntheticMangaRegionEngine()..regionGate = Completer();
      await mount(t, engine: e);
      await compare(t, 'r1');
      await mangaTap(t, 'manga-region-retry');
      expect(mangaKey('manga-region-busy'), findsOneWidget);
      expect(find.text('咦？'), findsOneWidget);
      expect(
        t.widget<MangaAiButton>(mangaKey('manga-region-retry')).onPressed,
        isNull,
      );
      e.regionGate!.completeError(StateError('Synthetic untrusted response'));
      await mangaPump(t);
      expect(mangaKey('manga-region-error'), findsOneWidget);
      expect(find.text('咦？'), findsOneWidget);
      expect(find.textContaining('untrusted'), findsNothing);
      e.regionGate = null;
      await mangaTap(t, 'manga-region-retry');
      expect(find.text('新的合成译文。'), findsOneWidget);
      expect(e.calls.length, 1);
    },
  );
  testWidgets(
    'S3 text English overflow exposes complete current-language comparison',
    (t) async {
      await mount(t, target: MangaLanguage.english);
      await compare(t, 'r2');
      expect(find.text("It's good to see you again."), findsOneWidget);
      expect(find.text('又见到你了。'), findsNothing);
      expect(find.textContaining('查看完整译文'), findsOneWidget);
      await mangaTap(t, 'manga-region-next');
      expect(
        find.text('I have been waiting here for you for a long time.'),
        findsOneWidget,
      );
      expect(
        t.widget<TextButton>(mangaKey('manga-region-next')).onPressed,
        isNull,
      );
    },
  );
  testWidgets(
    'S3 text unsafe background narration preserves pixels and remains readable',
    (t) async {
      await mount(t, engine: SyntheticMangaRegionEngine(outside: true));
      await compare(t, 'r4');
      expect(find.text('从那天起，我开始有一点喜欢雨的气息。'), findsOneWidget);
      expect(find.textContaining('文字与背景相连'), findsOneWidget);
      expect(find.text('保留原文'), findsOneWidget);
      expect(find.text('调整排版'), findsNothing);
    },
  );
  testWidgets(
    'S3 text unqualified vertical font disables option with explanation',
    (t) async {
      await mount(t, vertical: false);
      await mangaTap(t, 'manga-open-typesetting');
      expect(
        t.widget<TextButton>(mangaKey('manga-layout-vertical')).onPressed,
        isNull,
      );
      expect(find.textContaining('尚未验证竖排'), findsOneWidget);
    },
  );
  testWidgets(
    'S3 text large typography sheet keeps apply reset and close reachable',
    (t) async {
      await mount(t, size: const Size(320, 640), scale: 2);
      await mangaTap(t, 'manga-open-typesetting');
      await mangaTap(t, 'manga-layout-vertical');
      await mangaTap(t, 'manga-layout-reset');
      await mangaTap(t, 'manga-layout-apply');
      expect(mangaKey('manga-typesetting-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'S3 text long comparison scrolls all content and keeps return reachable',
    (t) async {
      await mount(
        t,
        engine: SyntheticMangaRegionEngine(longText: true),
        size: const Size(320, 640),
        scale: 2,
      );
      await compare(t, 'r2');
      expect(find.byType(SelectableText), findsNWidgets(2));
      expect(
        t
            .widgetList<SelectableText>(find.byType(SelectableText))
            .last
            .data!
            .length,
        greaterThan(500),
      );
      await mangaTap(t, 'manga-text-return');
      expect(mangaKey('manga-text-compare'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'S3 text continuous comparison preserves scroll anchor and image state',
    (t) async {
      final local = MangaReaderLocal();
      await local.savePreferences(
        const MangaReadingPreferences(mode: MangaReadingMode.continuous),
      );
      await mount(t, local: local);
      final list = t.widget<ListView>(mangaKey('manga-continuous-list'));
      final offset = list.controller!.offset;
      await compare(t, 'r1');
      await mangaTap(t, 'manga-text-return');
      expect(
        t.widget<ListView>(mangaKey('manga-continuous-list')).controller,
        same(list.controller),
      );
      expect(list.controller!.offset, closeTo(offset, .01));
    },
  );
  for (final scope in ['account', 'local', 'typesetter']) {
    testWidgets(
      'S3 text $scope replacement closes comparison and discards late region result',
      (t) async {
        final e = SyntheticMangaRegionEngine()..regionGate = Completer();
        final f = await mount(t, engine: e);
        await compare(t, 'r1');
        await mangaTap(t, 'manga-region-retry');
        final call = e.regionCalls.single;
        if (scope == 'typesetter') {
          f.typesetter = const MangaTypesetter();
          f.container.invalidate(mangaTypesetterProvider);
        } else {
          f.change(scope);
        }
        await mangaPump(t);
        expect(call.signal.isCancelled, isTrue);
        expect(mangaKey('manga-text-compare'), findsNothing);
        e.regionGate!.complete(
          MangaRegionRevision(
            page: call.page,
            target: call.request.targetLanguage,
            regionId: call.region.id,
            translated: 'late response',
          ),
        );
        await mangaPump(t);
        expect(find.text('late response'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}

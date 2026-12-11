import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';
import 'package:pixivo/features/manga/presentation/manga_text_sheets.dart';

import '../../support/manga_reader_fakes.dart';
import '../../support/manga_typography_fakes.dart';
import '../../support/manga_region_panels_fakes.dart';

VoidCallback action(WidgetTester t, String key) {
  final finder = mangaKey(key);
  return t
      .widget<TextButton>(
        find
                .descendant(of: finder, matching: find.byType(TextButton))
                .evaluate()
                .isEmpty
            ? finder
            : find.descendant(of: finder, matching: find.byType(TextButton)),
      )
      .onPressed!;
}

String sceneActionKey(String scene) => switch (scene) {
  'list' => 'manga-text-row-r1',
  'layout' => 'manga-layout-apply',
  _ => 'manga-region-layout',
};

String sceneSheetKey(String scene) => switch (scene) {
  'list' => 'manga-text-list',
  'layout' => 'manga-typesetting-sheet',
  _ => 'manga-text-compare',
};

void main() {
  testWidgets(
    'manga region panels compact list places return after real rows',
    (t) async {
      await mountRegionPanel(t);
      expect(
        t.getRect(mangaKey('manga-sheet-surface')),
        const Rect.fromLTWH(0, 320, 390, 524),
      );
      expect(
        t.getRect(mangaKey('manga-text-row-r1')),
        const Rect.fromLTWH(16, 462, 358, 76),
      );
      expect(t.getRect(mangaKey('manga-text-row-r3')).top, 622);
      expect(t.getRect(mangaKey('manga-text-list-return')).top, 710);
      await mangaTap(t, 'manga-text-list-return');
      expect(mangaKey('manga-text-list'), findsNothing);
      expect(find.text('12 / 28'), findsOneWidget);
    },
  );
  testWidgets(
    'manga region panels local layout geometry and draft stay separate',
    (t) async {
      final f = await mountRegionPanel(t, scene: 'layout');
      await mangaTap(t, 'manga-layout-horizontal');
      expect(
        t.getRect(mangaKey('manga-layout-preview-card')),
        const Rect.fromLTWH(16, 405, 358, 116),
      );
      expect(t.getRect(mangaKey('manga-layout-mode-group')).top, 531);
      expect(t.getRect(mangaKey('manga-layout-apply')).top, 762);
      expect(find.text('第 12 页 · 第 1 处文字 · 对白'), findsOneWidget);
      await mangaTap(t, 'manga-sheet-close');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      await mangaTap(t, 'manga-region-layout');
      expect(
        t
            .widget<TextButton>(mangaKey('manga-layout-automatic'))
            .style!
            .backgroundColor!
            .resolve({}),
        const Color(0xffeaf0ff),
      );
      expect((f.translations as SyntheticMangaRegionEngine).calls.length, 1);
    },
  );
  testWidgets(
    'manga comparison retains source and shows the full overflow guidance',
    (t) async {
      final f = await mountTranslatedManga(t, target: MangaLanguage.english);
      addTearDown(() => f.dispose(t));
      await mangaTap(t, 'manga-open-text-list');
      await mangaTap(t, 'manga-text-row-r2');
      expect(
        t.getRect(mangaKey('manga-sheet-surface')),
        const Rect.fromLTWH(0, 444, 390, 400),
      );
      expect(find.text('第 12 页 · 第 2 处文字 · 对白'), findsOneWidget);
      expect(find.text('また会えた。'), findsOneWidget);
      expect(find.text("It's good to see you again."), findsOneWidget);
      expect(find.text('已保留漫画中的原文'), findsOneWidget);
      expect(find.textContaining('查看完整译文'), findsOneWidget);
      expect(
        t
            .widget<SelectableText>(mangaKey('manga-region-source-text'))
            .style!
            .fontFamily,
        'Noto Sans JP',
      );
      expect(
        t
            .widget<SelectableText>(mangaKey('manga-region-translation-text'))
            .style!
            .fontFamily,
        'Inter',
      );
      expect(t.getRect(mangaKey('manga-region-retained-note')).height, 90);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga comparison keeps outside text read-only', (t) async {
    final f = await mountTranslatedManga(
      t,
      engine: SyntheticMangaRegionEngine(outside: true),
    );
    addTearDown(() => f.dispose(t));
    await mangaTap(t, 'manga-open-text-list');
    await mangaTap(t, 'manga-text-row-r4');
    expect(
      t.getRect(mangaKey('manga-sheet-surface')),
      const Rect.fromLTWH(0, 464, 390, 380),
    );
    expect(find.text('第 12 页 · 第 4 处文字 · 旁白（气泡外）'), findsOneWidget);
    expect(find.text('あの日から、雨の匂いが少しだけ好きになった。'), findsOneWidget);
    expect(find.text('从那天起，我开始有一点喜欢雨的气息。'), findsOneWidget);
    expect(find.textContaining('不覆盖画面'), findsOneWidget);
    expect(
      t
          .widget<SelectableText>(mangaKey('manga-region-source-text'))
          .style!
          .fontFamily,
      'Noto Sans JP',
    );
    expect(
      t
          .widget<SelectableText>(mangaKey('manga-region-translation-text'))
          .style!
          .fontFamily,
      'Noto Sans SC',
    );
    expect(t.getRect(mangaKey('manga-region-layout')).top, 725);
    final previous = t.widget<IconButton>(mangaKey('manga-region-previous'));
    final next = t.widget<IconButton>(mangaKey('manga-region-next'));
    expect(previous.tooltip, '上一处');
    expect(previous.onPressed, isNotNull);
    expect(next.tooltip, '下一处');
    expect(next.onPressed, isNull);
    final layoutButton = find.descendant(
      of: mangaKey('manga-region-layout'),
      matching: find.byType(TextButton),
    );
    expect(layoutButton, findsOneWidget);
    expect(t.widget<TextButton>(layoutButton).onPressed, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'manga comparison header keeps previous and next region actions',
    (t) async {
      final engine = SyntheticMangaRegionEngine(outside: true);
      engine.response = (request, page) {
        final regions = syntheticMangaRegions(outside: true);
        return MangaTranslationResult(
          page: page,
          target: request.targetLanguage,
          noText: false,
          regions: [regions[0], regions[3], regions[1], regions[2]],
        );
      };
      final f = await mountTranslatedManga(t, engine: engine);
      addTearDown(() => f.dispose(t));
      await mangaTap(t, 'manga-open-text-list');
      await mangaTap(t, 'manga-text-row-r4');
      expect(
        t.widget<IconButton>(mangaKey('manga-region-previous')).onPressed,
        isNotNull,
      );
      expect(
        t.widget<IconButton>(mangaKey('manga-region-next')).onPressed,
        isNotNull,
      );
      await mangaTap(t, 'manga-region-next');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      expect(find.text('また会えた。'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga comparison invalidates callbacks after result updates', (
    t,
  ) async {
    await mountRegionPanel(t, scene: 'compare');
    final compare = t.widget<MangaRegionCompareSheet>(
      find.byType(MangaRegionCompareSheet),
    );
    final result = compare.controller.resultFor(compare.page)!;
    final old = action(t, 'manga-region-layout');
    expect(await compare.controller.retranslate(result, 'r1'), isTrue);
    await mangaPump(t);
    old();
    await mangaPump(t);
    expect(mangaKey('manga-text-compare'), findsOneWidget);
    expect(mangaKey('manga-typesetting-sheet'), findsNothing);
    await mangaTap(t, 'manga-region-layout');
    expect(mangaKey('manga-typesetting-sheet'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  for (final scene in ['list', 'layout', 'compare']) {
    for (final kind in [
      'account',
      'user',
      'remote',
      'local',
      'typesetter',
      'engine',
    ]) {
      testWidgets('manga region panels $scene rejects stale $kind action', (
        t,
      ) async {
        final f = await mountRegionPanel(t, scene: scene);
        final old = action(t, sceneActionKey(scene));
        if (kind == 'typesetter') {
          f.typesetter = const MangaTypesetter();
          f.container.invalidate(mangaTypesetterProvider);
        } else if (kind == 'engine') {
          f.translations = SyntheticMangaRegionEngine();
          f.container.invalidate(mangaTranslationEngineProvider);
        } else {
          f.change(kind);
        }
        old();
        await mangaPump(t);
        expect(mangaKey(sceneSheetKey(scene)), findsNothing);
        expect(mangaKey('manga-text-list'), findsNothing);
        expect(mangaKey('manga-text-compare'), findsNothing);
        expect(mangaKey('manga-typesetting-sheet'), findsNothing);
        expect(mangaKey('manga-layout-undo'), findsNothing);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/artworks/manga-synthetic/read',
        );
        expect(t.takeException(), isNull);
      });
    }
    testWidgets(
      'manga region panels $scene covered route rejects old callback',
      (t) async {
        await mountRegionPanel(t, scene: scene);
        final old = action(t, sceneActionKey(scene));
        final nav = Navigator.of(t.element(mangaKey(sceneSheetKey(scene))));
        unawaited(
          nav.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('synthetic cover')),
            ),
          ),
        );
        await mangaPump(t);
        old();
        await mangaPump(t);
        expect(find.text('synthetic cover'), findsOneWidget);
        expect(mangaKey('manga-layout-undo'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'manga region panels $scene closed callback cannot pop next modal',
      (t) async {
        await mountRegionPanel(t, scene: scene);
        final old = action(t, sceneActionKey(scene));
        await mangaTap(t, 'manga-sheet-close');
        if (scene == 'layout') {
          await mangaTap(t, 'manga-region-layout');
        } else {
          await mangaTap(t, 'manga-settings');
        }
        old();
        await mangaPump(t);
        expect(
          mangaKey(
            scene == 'layout' ? 'manga-typesetting-sheet' : 'manga-mode-title',
          ),
          findsOneWidget,
        );
        expect(mangaKey('manga-layout-undo'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('manga region panels duplicate row produces one comparison', (
    t,
  ) async {
    await mountRegionPanel(t);
    final old = action(t, 'manga-text-row-r2');
    old();
    old();
    await mangaPump(t);
    expect(mangaKey('manga-text-compare'), findsOneWidget);
    expect(find.text('また会えた。'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('manga region panels old apply cannot use changed draft scope', (
    t,
  ) async {
    await mountRegionPanel(t, scene: 'layout');
    final old = action(t, 'manga-layout-apply');
    await mangaTap(t, 'manga-layout-page');
    old();
    await mangaPump(t);
    expect(mangaKey('manga-typesetting-sheet'), findsOneWidget);
    expect(mangaKey('manga-layout-undo'), findsNothing);
    await mangaTap(t, 'manga-layout-apply');
    expect(mangaKey('manga-typesetting-sheet'), findsNothing);
  });
  testWidgets(
    'manga region panels changed translation invalidates layout snapshot',
    (t) async {
      await mountRegionPanel(t, scene: 'compare');
      final compare = t.widget<MangaRegionCompareSheet>(
        find.byType(MangaRegionCompareSheet),
      );
      final expected = compare.controller.resultFor(compare.page)!;
      await mangaTap(t, 'manga-region-layout');
      final old = action(t, 'manga-layout-apply');
      expect(await compare.controller.retranslate(expected, 'r1'), isTrue);
      await mangaPump(t);
      old();
      await mangaPump(t);
      expect(mangaKey('manga-layout-undo'), findsNothing);
      expect(mangaKey('manga-typesetting-sheet'), findsOneWidget);
      await mangaTap(t, 'manga-sheet-close');
      expect(mangaKey('manga-text-compare'), findsOneWidget);
      expect(find.text('新的合成译文。'), findsOneWidget);
    },
  );
  testWidgets(
    'manga region panels English outside rows keep current language and classification',
    (t) async {
      await mountRegionPanel(
        t,
        target: MangaLanguage.english,
        engine: SyntheticMangaRegionEngine(outside: true),
      );
      expect(find.text('Huh?'), findsOneWidget);
      expect(find.text('咦？'), findsNothing);
      await mangaTap(t, 'manga-text-row-r4');
      expect(find.textContaining('旁白'), findsWidgets);
      expect(find.text('保留原文'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'manga region panels long list end stays above footer at $scale',
      (t) async {
        await mountRegionPanel(
          t,
          scale: scale,
          engine: SyntheticMangaRegionEngine(outside: true, longText: true),
        );
        final scroll = mangaKey('manga-text-region-scroll');
        await t.drag(scroll, const Offset(0, -1000));
        await mangaPump(t);
        final last = t.getRect(mangaKey('manga-text-row-r4'));
        final viewport = t.getRect(scroll);
        final footer = t.getRect(mangaKey('manga-text-list-return'));
        expect(last.top, greaterThanOrEqualTo(viewport.top));
        expect(last.bottom, lessThanOrEqualTo(viewport.bottom));
        expect(viewport.bottom, lessThan(footer.top));
        await t.tap(mangaKey('manga-text-row-r4'));
        await mangaPump(t);
        expect(mangaKey('manga-text-compare'), findsOneWidget);
        expect(find.textContaining('旁白'), findsWidgets);
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final scene in ['list', 'layout']) {
    testWidgets(
      'manga region panels large $scene actions remain reachable after rotation',
      (t) async {
        await mountRegionPanel(
          t,
          scene: scene,
          size: const Size(320, 640),
          scale: 2,
        );
        t.view.physicalSize = const Size(844, 390);
        await mangaPump(t);
        await mangaTap(
          t,
          scene == 'list' ? 'manga-text-list-return' : 'manga-layout-apply',
        );
        expect(
          mangaKey(
            scene == 'list' ? 'manga-text-list' : 'manga-typesetting-sheet',
          ),
          findsNothing,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}

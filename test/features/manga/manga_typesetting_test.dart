import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/manga/application/manga_typesetting_controller.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/domain/manga_typesetting.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';

import '../../support/manga_translation_fakes.dart';
import '../../support/manga_typography_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<(MangaTranslationController, SyntheticMangaRegionEngine)> prepare({
    Duration? timeout,
  }) async {
    final engine = SyntheticMangaRegionEngine();
    final c = MangaTranslationController(
      engine: engine,
      isCurrent: () => true,
      timeout: timeout ?? const Duration(seconds: 45),
    );
    addTearDown(c.dispose);
    await c.start(syntheticMangaRequest(indexes: [0, 1]));
    return (c, engine);
  }

  test(
    'S3 text region retry preserves siblings page order and model identity',
    () async {
      final (c, e) = await prepare();
      final old = c.pages.first.result!;
      final sibling = old.regions[1], other = c.pages[1].result;
      expect(await c.retranslate(old, 'r1'), isTrue);
      expect(e.regionCalls.single.request, same(c.request));
      expect(e.calls.length, 2);
      expect(c.pages.first.result!.regions[1], same(sibling));
      expect(c.pages[1].result, same(other));
      expect(c.pages.first.result!.regions.first.translated, '新的合成译文。');
      expect(c.pages.first.result!.regions.first.x, old.regions.first.x);
      expect(await c.retranslate(old, 'r1'), isFalse);
    },
  );
  for (final invalid in [
    'id',
    'page',
    'source',
    'language',
    'empty',
    'tooLong',
  ]) {
    test(
      'S3 text rejects mismatched region revision $invalid and retains old content',
      () async {
        final (c, e) = await prepare();
        final old = c.pages.first.result!;
        e.revision = (p, r, l) => MangaRegionRevision(
          page: MangaTranslationPage(
            invalid == 'page' ? 99 : p.index,
            invalid == 'source' ? Uri.parse('asset:changed.png') : p.source,
          ),
          regionId: invalid == 'id' ? 'unknown' : r.id,
          target: invalid == 'language' ? MangaLanguage.english : l,
          translated: invalid == 'empty'
              ? ' '
              : invalid == 'tooLong'
              ? 'x' * 10001
              : 'valid',
        );
        expect(await c.retranslate(old, 'r1'), isFalse);
        expect(c.pages.first.result, same(old));
        expect(c.regionFailure, MangaTranslationFailure.invalidResult);
      },
    );
  }
  test(
    'S3 text retry failure retains old translation and can retry explicitly',
    () async {
      final (c, e) = await prepare();
      final old = c.pages.first.result!;
      e.failRegion = true;
      expect(await c.retranslate(old, 'r1'), isFalse);
      expect(c.pages.first.result, same(old));
      e.failRegion = false;
      expect(await c.retranslate(old, 'r1'), isTrue);
      expect(c.regionFailure, isNull);
      expect(e.calls.length, 2);
    },
  );
  test(
    'S3 text cancel releases blocked region and rejects late response',
    () async {
      final (c, e) = await prepare();
      final old = c.pages.first.result!;
      e.regionGate = Completer();
      final future = c.retranslate(old, 'r1');
      expect(c.canStart(syntheticMangaRequest()), isFalse);
      expect(await c.retranslate(old, 'r2'), isFalse);
      c.cancel();
      expect(await future, isFalse);
      expect(e.regionCalls.single.signal.isCancelled, isTrue);
      e.regionGate!.complete(
        MangaRegionRevision(
          page: old.page,
          target: old.target,
          regionId: 'r1',
          translated: 'late',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.pages.first.result, same(old));
      expect(c.running, isFalse);
    },
  );
  test(
    'S3 text timeout cancels adapter and retains previous readable result',
    () async {
      final (c, e) = await prepare(timeout: const Duration(milliseconds: 5));
      final old = c.pages.first.result!;
      e.regionGate = Completer();
      expect(await c.retranslate(old, 'r1'), isFalse);
      expect(c.regionFailure, MangaTranslationFailure.timeout);
      expect(e.regionCalls.single.signal.isCancelled, isTrue);
      expect(c.pages.first.result, same(old));
    },
  );
  test(
    'S3 text invalidated scope rejects region result and cache access',
    () async {
      var current = true;
      final e = SyntheticMangaRegionEngine();
      final c = MangaTranslationController(engine: e, isCurrent: () => current);
      addTearDown(c.dispose);
      await c.start(syntheticMangaRequest(indexes: [0]));
      final old = c.pages.first.result!;
      e.regionGate = Completer();
      final future = c.retranslate(old, 'r1');
      current = false;
      e.regionGate!.complete(
        MangaRegionRevision(
          page: old.page,
          target: old.target,
          regionId: 'r1',
          translated: 'late',
        ),
      );
      expect(await future, isFalse);
      expect(c.resultFor(old.page), isNull);
      expect(c.pages.first.result, same(old));
    },
  );
  test('S3 text page-only engine cannot issue a regional request', () async {
    final e = SyntheticMangaTranslationEngine();
    final c = MangaTranslationController(engine: e, isCurrent: () => true);
    addTearDown(c.dispose);
    await c.start(syntheticMangaRequest(indexes: [0]));
    expect(
      await c.retranslate(c.pages.first.result!, 'synthetic-region-0'),
      isFalse,
    );
    expect(e.calls.length, 1);
  });
  test(
    'S3 text visible results isolate target language and exact source URI',
    () async {
      final (c, e) = await prepare();
      final old = c.pages.first.result!;
      expect(
        c.resultFor(MangaTranslationPage(0, Uri.parse('asset:changed'))),
        isNull,
      );
      await c.start(
        syntheticMangaRequest(indexes: [1], target: MangaLanguage.english),
      );
      expect(c.resultFor(old.page), isNull);
      expect(e.calls.length, 3);
    },
  );

  MangaLayoutTarget target({
    String text = '合成译文',
    Uri? uri,
    MangaLanguage language = MangaLanguage.simplifiedChinese,
  }) {
    final r = syntheticMangaRegions().first.withTranslation(text);
    final result = MangaTranslationResult(
      page: MangaTranslationPage(0, uri ?? Uri.parse('asset:p')),
      target: language,
      noText: false,
      regions: [r],
    );
    return MangaLayoutTarget(
      artwork: 'synthetic',
      from: MangaLanguage.japanese,
      result: result,
      region: r,
    );
  }

  test('S3 layout partial application keeps skipped options and undo restores snapshot', () {
    final a = target(),
        b = target(text: '另一处'),
        c = MangaTypesettingController(isCurrent: (_) => true);
    addTearDown(c.dispose);
    final change = c.apply(
      [a, b],
      const MangaLayoutOptions(mode: MangaLayoutMode.vertical),
      fits: (t, _) => t == a,
    );
    expect((change.applied, change.skipped), (1, 1));
    expect(c.options(a).mode, MangaLayoutMode.vertical);
    expect(c.options(b).mode, MangaLayoutMode.automatic);
    expect(c.undo(), 1);
    expect(c.options(a).mode, MangaLayoutMode.automatic);
    expect(c.canUndo, isFalse);
  });
  test('S3 layout undo never crosses replacement content or invalid scope', () {
    var current = true;
    final c = MangaTypesettingController(isCurrent: (_) => current);
    addTearDown(c.dispose);
    final a = target();
    c.apply(
      [a],
      const MangaLayoutOptions(mode: MangaLayoutMode.horizontal),
      fits: (_, _) => true,
    );
    current = false;
    expect(c.undo(), 0);
    expect(
      c.apply([a], const MangaLayoutOptions(), fits: (_, _) => true).applied,
      0,
    );
  });
  test(
    'S3 layout options cannot leak across image language or retranslated text',
    () {
      final c = MangaTypesettingController(isCurrent: (_) => true);
      addTearDown(c.dispose);
      final a = target();
      c.apply(
        [a],
        const MangaLayoutOptions(mode: MangaLayoutMode.vertical),
        fits: (_, _) => true,
      );
      for (final other in [
        target(text: '新译文'),
        target(uri: Uri.parse('asset:other')),
        target(language: MangaLanguage.english),
      ]) {
        expect(c.options(other).mode, MangaLayoutMode.automatic);
      }
    },
  );
  test(
    'S3 layout scope snapshots existing pages without touching future results',
    () {
      final c = MangaTypesettingController(isCurrent: (_) => true);
      addTearDown(c.dispose);
      final list = [target()];
      c.apply(
        list,
        const MangaLayoutOptions(mode: MangaLayoutMode.horizontal),
        fits: (_, _) => true,
      );
      final later = target(text: '稍后完成');
      list.add(later);
      expect(c.options(later).mode, MangaLayoutMode.automatic);
      expect(c.undo(), 1);
    },
  );
  const typesetter = MangaTypesetter(verticalEnabled: true);
  test('S3 layout vertical columns preserve glyph order and punctuation', () {
    final r = syntheticMangaRegions()[1];
    final right = typesetter.plan(
      r,
      MangaLanguage.simplifiedChinese,
      const Size(90, 96),
      const MangaLayoutOptions(mode: MangaLayoutMode.vertical),
    );
    final left = typesetter.plan(
      r,
      MangaLanguage.simplifiedChinese,
      const Size(90, 96),
      const MangaLayoutOptions(
        mode: MangaLayoutMode.vertical,
        columns: MangaColumnOrder.leftToRight,
      ),
    );
    expect(right.runs.map((g) => g.text).join(), '又见到你了︒');
    expect(right.runs.first.offset.dx, greaterThan(right.runs.last.offset.dx));
    expect(left.runs.first.offset.dx, lessThan(left.runs.last.offset.dx));
  });
  test('S3 layout unqualified font English emoji and combining glyphs reject vertical', () {
    final r = syntheticMangaRegions().first;
    expect(
      const MangaTypesetter().supportsVertical(
        r,
        MangaLanguage.simplifiedChinese,
      ),
      isFalse,
    );
    for (final text in ['Hello', 'か\u3099', '👨‍👩‍👧', 'かなー']) {
      expect(
        typesetter.supportsVertical(
          r.withTranslation(text),
          MangaLanguage.japanese,
        ),
        isFalse,
      );
    }
    expect(
      typesetter
          .plan(
            r,
            MangaLanguage.english,
            const Size(90, 96),
            const MangaLayoutOptions(mode: MangaLayoutMode.vertical),
          )
          .fallback,
      MangaLayoutFallback.unsupportedVertical,
    );
  });
  test('S3 layout long text preserves full content without shrinking below minimum', () {
    final r = syntheticMangaRegions().first.withTranslation(
      'A long complete translation. ' * 100,
    );
    final plan = typesetter.plan(
      r,
      MangaLanguage.english,
      const Size(30, 50),
      const MangaLayoutOptions(),
    );
    expect(plan.fallback, MangaLayoutFallback.tooSmall);
    expect(plan.runs, isEmpty);
    expect(r.translated.length, 2900);
  });
  test('S3 layout uncertain cleanup irregular regions and sound effects retain pixels', () {
    for (final r in [
      syntheticMangaRegions(outside: true).last,
      const MangaTranslationRegion(
        id: 'sfx',
        original: 'ドン',
        translated: '砰',
        x: .1,
        y: .1,
        width: .2,
        height: .2,
        kind: MangaRegionKind.soundEffect,
        shape: MangaRegionShape.rectangle,
        cleanupVerified: true,
        backgroundRgb: 0xffffff,
      ),
    ]) {
      expect(
        typesetter
            .plan(
              r,
              MangaLanguage.simplifiedChinese,
              const Size(100, 100),
              const MangaLayoutOptions(),
            )
            .fallback,
        MangaLayoutFallback.unsafeBackground,
      );
    }
  });
  test('S3 layout touch targets stay inside page and report collision for list fallback', () {
    const page = Size(100, 100);
    final a = mangaRegionTouchRect(const Rect.fromLTWH(0, 0, 10, 12), page);
    final b = mangaRegionTouchRect(const Rect.fromLTWH(35, 20, 12, 12), page);
    expect(a.size, const Size(48, 48));
    expect(a.left, 0);
    expect(a.top, 0);
    expect(a.overlaps(b), isTrue);
  });
}

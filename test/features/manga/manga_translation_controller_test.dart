import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';

import '../../support/manga_translation_fakes.dart';

void main() {
  test(
    'S3 AI captures immutable page order language and model snapshot',
    () async {
      final engine = SyntheticMangaTranslationEngine();
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
      );
      addTearDown(c.dispose);
      final request = syntheticMangaRequest();
      expect(() => request.pages.clear(), throwsUnsupportedError);
      await c.start(request);
      expect(engine.calls.map((v) => v.page.index), [1, 0, 2]);
      expect(engine.calls.every((v) => identical(v.request, request)), isTrue);
      expect(c.translated, 3);
      expect(() => c.pages.clear(), throwsUnsupportedError);
    },
  );

  test(
    'S3 AI retries only failed pages and preserves success and no text',
    () async {
      final engine = SyntheticMangaTranslationEngine()
        ..failures.add(0)
        ..empty.add(2);
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
      );
      addTearDown(c.dispose);
      await c.start(syntheticMangaRequest());
      final retained = c.pages.first.result;
      expect(c.failed, [0]);
      expect(c.noText, 1);
      engine.failures.clear();
      await c.retryFailures();
      expect(engine.calls.map((v) => v.page.index), [1, 0, 2, 0]);
      expect(identical(c.pages.first.result, retained), isTrue);
      expect(c.completed, 3);
    },
  );

  test(
    'S3 AI cancellation stops queue ignores late result and resumes remainder',
    () async {
      final engine = SyntheticMangaTranslationEngine();
      final gate = Completer<MangaTranslationResult>();
      engine.gates[0] = gate;
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
      );
      addTearDown(c.dispose);
      final request = syntheticMangaRequest();
      final pending = c.start(request);
      await Future<void>.delayed(Duration.zero);
      expect(c.translated, 1);
      c.cancel();
      await pending;
      expect(engine.calls.map((v) => v.page.index), [1, 0]);
      expect(engine.calls.last.signal.isCancelled, isTrue);
      gate.complete(
        SyntheticMangaTranslationEngine.result(request, request.pages[1]),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.translated, 1);
      engine.gates.clear();
      await c.resumeCancelled();
      expect(engine.calls.map((v) => v.page.index), [1, 0, 0, 2]);
      expect(c.completed, 3);
    },
  );

  test('S3 AI duplicate start cannot replace running request', () async {
    final engine = SyntheticMangaTranslationEngine()
      ..gates[1] = Completer<MangaTranslationResult>();
    final c = MangaTranslationController(engine: engine, isCurrent: () => true);
    addTearDown(c.dispose);
    final request = syntheticMangaRequest();
    final pending = c.start(request);
    expect(
      await c.start(syntheticMangaRequest(target: MangaLanguage.english)),
      isFalse,
    );
    expect(identical(c.request, request), isTrue);
    c.cancel();
    await pending;
  });

  test('S3 AI cache follows source and languages while model switch retains completed work', () async {
    final engine = SyntheticMangaTranslationEngine();
    final c = MangaTranslationController(engine: engine, isCurrent: () => true);
    addTearDown(c.dispose);
    await c.start(syntheticMangaRequest(indexes: [1]));
    await c.start(syntheticMangaRequest(indexes: [1], version: 2));
    expect(engine.calls.length, 1);
    await c.start(
      syntheticMangaRequest(indexes: [1], target: MangaLanguage.english),
    );
    await c.start(syntheticMangaRequest(indexes: [1], source: 'new-image'));
    await c.start(
      syntheticMangaRequest(indexes: [1], from: MangaLanguage.japanese),
    );
    expect(engine.calls.length, 4);
  });

  test(
    'S3 AI explicit recognition only retries the selected no-text page',
    () async {
      final engine = SyntheticMangaTranslationEngine()..empty.addAll([0, 2]);
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
      );
      addTearDown(c.dispose);
      await c.start(syntheticMangaRequest());
      await c.recognizeAgain(1);
      expect(engine.calls.length, 3);
      engine.empty.remove(2);
      await c.recognizeAgain(2);
      expect(engine.calls.map((v) => v.page.index), [1, 0, 2, 2]);
      expect(c.noText, 1);
    },
  );

  for (final invalid in [
    'page',
    'source',
    'language',
    'empty',
    'coordinates',
    'duplicate',
  ]) {
    test(
      'S3 AI rejects mismatched result $invalid without claiming no text',
      () async {
        final engine = SyntheticMangaTranslationEngine();
        engine.response = (r, p) => MangaTranslationResult(
          page: invalid == 'page'
              ? MangaTranslationPage(99, p.source)
              : invalid == 'source'
              ? MangaTranslationPage(p.index, Uri.parse('asset:other.png'))
              : p,
          target: invalid == 'language'
              ? MangaLanguage.english
              : r.targetLanguage,
          noText: false,
          regions: invalid == 'empty'
              ? []
              : List.generate(
                  invalid == 'duplicate' ? 2 : 1,
                  (_) => MangaTranslationRegion(
                    id: 'region',
                    original: 'original',
                    translated: '译文',
                    x: invalid == 'coordinates' ? 1 : 0,
                    y: 0,
                    width: .5,
                    height: .5,
                  ),
                ),
        );
        final c = MangaTranslationController(
          engine: engine,
          isCurrent: () => true,
        );
        addTearDown(c.dispose);
        await c.start(syntheticMangaRequest(indexes: [1]));
        expect(c.pages.single.failure, MangaTranslationFailure.invalidResult);
        expect(c.noText, 0);
        expect(c.completed, 0);
      },
    );
  }

  test(
    'S3 AI per-page timeout cancels late work and continues the fixed queue',
    () async {
      final engine = SyntheticMangaTranslationEngine();
      final gate = Completer<MangaTranslationResult>();
      engine.gates[1] = gate;
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
        timeout: const Duration(milliseconds: 20),
      );
      addTearDown(c.dispose);
      final request = syntheticMangaRequest();
      await c.start(request);
      expect(c.pages.first.failure, MangaTranslationFailure.timeout);
      expect(engine.calls.first.signal.isCancelled, isTrue);
      expect(c.translated, 2);
      gate.complete(
        SyntheticMangaTranslationEngine.result(request, request.pages.first),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.failed, [1]);
    },
  );

  test(
    'S3 AI invalid scope discards active reply and never starts another page',
    () async {
      var current = true;
      final engine = SyntheticMangaTranslationEngine()
        ..gates[1] = Completer<MangaTranslationResult>();
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => current,
      );
      addTearDown(c.dispose);
      final request = syntheticMangaRequest();
      final pending = c.start(request);
      current = false;
      engine.gates[1]!.complete(
        SyntheticMangaTranslationEngine.result(request, request.pages.first),
      );
      await pending;
      expect(engine.calls.length, 1);
      expect(c.completed, 0);
      expect(await c.start(request), isFalse);
    },
  );

  test(
    'S3 AI capability constraints reject invalid requests before engine access',
    () async {
      final engine = SyntheticMangaTranslationEngine()
        ..maximumPages = 2
        ..targetLanguages = {MangaLanguage.english};
      final c = MangaTranslationController(
        engine: engine,
        isCurrent: () => true,
      );
      addTearDown(c.dispose);
      expect(await c.start(syntheticMangaRequest()), isFalse);
      expect(
        await c.start(
          syntheticMangaRequest(indexes: [], target: MangaLanguage.english),
        ),
        isFalse,
      );
      expect(
        await c.start(
          syntheticMangaRequest(indexes: [1, 1], target: MangaLanguage.english),
        ),
        isFalse,
      );
      expect(
        await c.start(
          syntheticMangaRequest(indexes: [1], target: MangaLanguage.automatic),
        ),
        isFalse,
      );
      expect(engine.calls, isEmpty);
      final absent = MangaTranslationController(
        engine: null,
        isCurrent: () => true,
      );
      addTearDown(absent.dispose);
      expect(await absent.start(syntheticMangaRequest()), isFalse);
    },
  );
}

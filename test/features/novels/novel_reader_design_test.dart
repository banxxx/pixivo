import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/data/stored_novel_reading_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_controls.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

void main() {
  test(
    'legacy preferences retain custom font and sepia with default line height',
    () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final session = service.openSession('synthetic-reader');
      await session.writeReadingState(
        StoredReadingState(
          key: 'novel-preferences',
          payload: '{"version":1,"fontSize":23,"theme":"sepia"}',
          updatedAt: DateTime.utc(2026),
        ),
      );
      final p = (await StoredNovelReadingRepository(
        session,
      ).read()).preferences;
      expect(p.fontSize, 23);
      expect(p.theme, NovelTheme.sepia);
      expect(p.lineHeight, 1.9);
      await StoredNovelReadingRepository(session)
          .savePreferences(p.copyWith(theme: NovelTheme.gray, lineHeight: 2.2));
      final restored = (await StoredNovelReadingRepository(
        session,
      ).read()).preferences;
      expect(restored.fontSize, 23);
      expect(restored.theme, NovelTheme.gray);
      expect(restored.lineHeight, 2.2);
    },
  );
  test(
    'invalid line spacing rejected without overwriting saved preferences',
    () async {
      final service = LocalStorageService(MemoryLocalDataStore());
      addTearDown(service.close);
      final repo = StoredNovelReadingRepository(
        service.openSession('synthetic-reader'),
      );
      await repo.savePreferences(const NovelReadingPreferences());
      expect(
        () => repo.savePreferences(
          const NovelReadingPreferences(lineHeight: double.nan),
        ),
        throwsA(isA<AppFailure>()),
      );
      expect((await repo.read()).preferences.lineHeight, 1.9);
    },
  );
  test(
    'directory preserves heading and page anchors without duplicate start',
    () {
      final doc = NovelTextParser().parse(
        '1',
        '[chapter:first]text[newpage]next[chapter:last]end',
      );
      final anchors = novelDirectoryAnchors(doc);
      expect(anchors, [0, 2, 4]);
      expect(novelDirectoryIndex(anchors, 3), 1);
    },
  );
  testWidgets(
    'reader metadata and source sections use actual document values',
    (t) async {
      final f = await mountReader(t);
      expect(find.text('合成旅途 · 合成作者 · 300 字'), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(f.local.library.entries.single.completed, false);
      await readerTap(t, 'reader-next');
      expect(f.local.library.entries.single.offset, greaterThan(0));
      expect(find.text('2 / 3'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'directory reverse and current preserve anchor while other item jumps',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-next');
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-toc');
      await readerTap(t, 'reader-directory-reverse');
      final anchors = novelDirectoryAnchors(f.remote.documentValue!);
      expect(
        t.getTopLeft(readerKey('reader-toc-${anchors.last}')).dy,
        lessThan(t.getTopLeft(readerKey('reader-toc-0')).dy),
      );
      await readerTap(t, 'reader-directory-current');
      expect(f.local.library.entries.single.offset, offset);
      await readerTap(t, 'reader-toc');
      await readerTap(t, 'reader-toc-0');
      expect(f.local.library.entries.single.offset, 0);
    },
  );
  testWidgets(
    'series directory is separately paginated and current preserves reading',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-toc');
      await readerTap(t, 'reader-directory-series');
      expect(find.textContaining('已加载 3 篇'), findsOneWidget);
      await readerTap(t, 'reader-series-more');
      expect(find.textContaining('已加载 5 篇'), findsOneWidget);
      await readerTap(t, 'reader-series-810001');
      expect(readerKey('reader-pages'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'progress invalid input remains open and cancel preserves position',
    (t) async {
      final f = await mountReader(t);
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-progress');
      for (final input in ['0', '4', '1.2', '-1', 'letters', '']) {
        await t.enterText(readerKey('reader-progress-input'), input);
        await readerTap(t, 'reader-progress-submit');
        expect(find.text('请输入 1–3 范围内的目录序号'), findsOneWidget);
        expect(f.local.library.entries.single.offset, offset);
      }
      await readerTap(t, 'reader-sheet-close');
      expect(f.local.library.entries.single.offset, offset);
    },
  );
  testWidgets(
    'valid progress item and source percentage jump to bounded anchors',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-progress');
      await t.enterText(readerKey('reader-progress-input'), '2');
      await readerTap(t, 'reader-progress-submit');
      final doc = f.remote.documentValue!;
      expect(
        f.local.library.entries.single.offset,
        doc.blocks[novelDirectoryAnchors(doc)[1]].offset,
      );
      await readerTap(t, 'reader-progress');
      final slider = t.widget<Slider>(readerKey('reader-progress-slider'));
      slider.onChanged!(1);
      await t.pump();
      slider.onChangeEnd!(1);
      await settleImageWidgets(t);
      expect(f.local.library.entries.single.offset, doc.blocks.last.offset);
      expect(f.local.library.entries.single.completed, false);
    },
  );
  testWidgets(
    'instant settings change font theme spacing and reset without moving source',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-next');
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-22');
      await readerTap(t, 'reader-theme-night');
      await readerTap(t, 'reader-line-2.2');
      expect(f.local.library.preferences.fontSize, 22);
      expect(f.local.library.preferences.theme, NovelTheme.night);
      expect(
        t
            .widget<AppGlyphIcon>(
              find
                  .descendant(
                    of: readerKey('reader-header'),
                    matching: find.byType(AppGlyphIcon),
                  )
                  .first,
            )
            .color,
        const Color(0xffe7e9ed),
      );
      expect(f.local.library.preferences.lineHeight, 2.2);
      expect(f.local.library.entries.single.offset, offset);
      await readerTap(t, 'reader-settings-reset');
      expect(f.local.library.preferences.fontSize, 14);
      expect(f.local.library.preferences.lineHeight, 1.9);
      await readerTap(t, 'reader-sheet-close');
      expect(f.local.library.entries.single.offset, offset);
    },
  );
  testWidgets(
    'settings save failure stays visible across successful progress save and retries only settings',
    (t) async {
      final local = ReaderLocal()..preferenceFail = true;
      final f = await mountReader(t, local: local);
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-20');
      expect(
        f.container.read(novelReadingProvider).library!.preferences.fontSize,
        20,
      );
      await readerTap(t, 'reader-sheet-close');
      await readerTap(t, 'reader-next');
      expect(
        f.container.read(novelReadingProvider).preferencesFailure,
        isNotNull,
      );
      final writes = local.progressWrites;
      local.preferenceFail = false;
      await readerTap(t, 'reader-preferences-retry');
      expect(local.library.preferences.fontSize, 20);
      expect(local.progressWrites, writes);
      expect(f.container.read(novelReadingProvider).preferencesFailure, isNull);
    },
  );
  testWidgets(
    'progress save failure survives settings success and retries current position',
    (t) async {
      final local = ReaderLocal()..progressFail = true;
      final f = await mountReader(t, local: local);
      await readerTap(t, 'reader-next');
      final offset = f.container
          .read(novelReadingProvider)
          .library!
          .entries
          .single
          .offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-18');
      await readerTap(t, 'reader-sheet-close');
      expect(
        f.container.read(novelReadingProvider).progressFailures,
        isNotEmpty,
      );
      local.progressFail = false;
      final prefs = local.preferenceWrites;
      await readerTap(t, 'reader-progress-retry');
      expect(local.library.entries.single.offset, offset);
      expect(local.preferenceWrites, prefs);
    },
  );
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      '$change change closes stale reader sheet and drops pending settings result',
      (t) async {
        final f = await mountReader(t);
        final old = f.local;
        old.preferenceGate = Completer<void>();
        await readerTap(t, 'reader-settings');
        await readerTap(t, 'reader-font-22');
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote' ? ReaderRemote() : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await t.pump();
        await t.pump();
        expect(readerKey('reader-settings-sheet'), findsNothing);
        old.preferenceGate!.complete();
        await settleImageWidgets(t);
        expect(readerKey('reader-settings-sheet'), findsNothing);
        expect(t.takeException(), isNull);
        if (change == 'local') expect(f.local.preferenceWrites, 0);
      },
    );
  }
  testWidgets(
    'rapid settings queue cannot clear latest unsaved selection early',
    (t) async {
      final f = await mountReader(t);
      f.local.preferenceGate = Completer<void>();
      final c = f.container.read(novelReadingProvider.notifier);
      final a = c.savePreferences(const NovelReadingPreferences(fontSize: 18));
      final b = c.savePreferences(
        const NovelReadingPreferences(fontSize: 22, theme: NovelTheme.gray),
      );
      await t.pump();
      expect(
        f.container.read(novelReadingProvider).library!.preferences.fontSize,
        22,
      );
      expect(f.container.read(novelReadingProvider).unsavedPreferences, true);
      f.local.preferenceGate!.complete();
      await a;
      await b;
      await settleImageWidgets(t);
      expect(f.local.library.preferences.fontSize, 22);
      expect(f.container.read(novelReadingProvider).unsavedPreferences, false);
    },
  );
  testWidgets(
    'body retry preserves previous anchor and never writes before content available',
    (t) async {
      final remote = ReaderRemote()..bodyFail = true;
      final doc = remote.documentValue!;
      final local = ReaderLocal()
        ..library = NovelLibrary(
          entries: [
            NovelProgress(
              novel: remote.detailValue!,
              offset: doc.blocks.last.offset,
              fingerprint: doc.fingerprint,
              updatedAt: DateTime.utc(2026),
            ),
          ],
        );
      final f = await mountReader(t, remote: remote, local: local);
      expect(local.progressWrites, 0);
      expect(readerKey('reader-body-error'), findsOneWidget);
      remote.bodyFail = false;
      await readerTap(t, 'reader-body-retry');
      expect(local.library.entries.single.offset, doc.blocks.last.offset);
      expect(f.remote.documentCalls, 2);
    },
  );
  testWidgets(
    'late body after repository switch cannot create old reading record',
    (t) async {
      final old = ReaderRemote()..bodyGate = Completer<NovelDocument>();
      final f = await mountReader(t, remote: old);
      final next = ReaderRemote()
        ..documentValue = NovelTextParser().parse('810001', '替换后的合成内容');
      f.change(repository: next);
      await settleImageWidgets(t);
      final fingerprint = f.local.library.entries.single.fingerprint;
      old.bodyGate!.complete(old.documentValue!);
      await settleImageWidgets(t);
      expect(f.local.library.entries.single.fingerprint, fingerprint);
      expect(find.textContaining('替换后的合成内容'), findsOneWidget);
    },
  );
  testWidgets(
    'end only marks complete explicitly and unavailable neighbor stays disabled',
    (t) async {
      final remote = ReaderRemote()
        ..documentValue = NovelTextParser().parse(
          '810001',
          '合成结尾',
          next: const NovelNeighbor(
            id: '810002',
            title: '不可访问',
            viewable: false,
          ),
        );
      final f = await mountReader(t, remote: remote);
      expect(f.local.library.entries.single.completed, false);
      expect(
        t.widget<FilledButton>(readerKey('reader-next-novel')).onPressed,
        isNull,
      );
      await readerTap(t, 'reader-complete');
      expect(f.local.library.entries.single.completed, true);
      expect(readerKey('reader-latest'), findsNothing);
    },
  );
  testWidgets(
    'confirmed latest supports watch with unknown outcome read-only verification',
    (t) async {
      final remote = ReaderRemote()
        ..latest = true
        ..documentValue = NovelTextParser().parse('810001', '合成最终篇');
      final f = await mountReader(t, remote: remote);
      await readerTap(t, 'reader-complete');
      expect(readerKey('reader-latest'), findsOneWidget);
      remote.failConfirm = true;
      await readerTap(t, 'reader-watch');
      expect(remote.writes, 0);
      remote.failConfirm = false;
      await readerTap(t, 'reader-watch');
      expect(remote.writes, 1);
      expect(find.text('已加入追更'), findsOneWidget);
      expect(f.local.library.entries.single.completed, true);
    },
  );
  testWidgets('missing next alone never asserts latest', (t) async {
    final remote = ReaderRemote()
      ..documentValue = NovelTextParser().parse('810001', '合成末尾');
    await mountReader(t, remote: remote);
    await readerTap(t, 'reader-complete');
    expect(readerKey('reader-latest'), findsNothing);
    expect(find.textContaining('未确认最新篇章'), findsOneWidget);
  });
  testWidgets('immersive toggle and resume retain source anchor', (t) async {
    final f = await mountReader(t);
    await readerTap(t, 'reader-next');
    final offset = f.local.library.entries.single.offset;
    await t.tap(find.text('门后是另一条街。'));
    await settleImageWidgets(t);
    expect(readerKey('reader-header'), findsNothing);
    await readerTap(t, 'reader-show-controls');
    expect(readerKey('reader-header'), findsOneWidget);
    expect(f.local.library.entries.single.offset, offset);
  });
  testWidgets('small large text settings and keyboard progress stay usable', (
    t,
  ) async {
    await mountReader(t, size: const Size(320, 640), scale: 2, keyboard: 180);
    await readerTap(t, 'reader-settings');
    await readerTap(t, 'reader-settings-reset');
    await readerTap(t, 'reader-sheet-close');
    await readerTap(t, 'reader-progress');
    await t.scrollUntilVisible(
      readerKey('reader-progress-input'),
      100,
      scrollable: find
          .descendant(
            of: readerKey('reader-progress-sheet'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.enterText(readerKey('reader-progress-input'), 'bad');
    await readerTap(t, 'reader-progress-submit');
    expect(find.textContaining('请输入 1–3'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('bookmark opens independent editor and leaves source untouched', (
    t,
  ) async {
    final f = await mountReader(t);
    await readerTap(t, 'reader-bookmark');
    expect(readerKey('novel-bookmark-save'), findsOneWidget);
    expect(f.remote.writes, 0);
    expect(f.local.library.entries.single.offset, 0);
  });

  testWidgets('watch uncertain write verifies without repeating mutation', (
    t,
  ) async {
    final remote = ReaderRemote()
      ..latest = true
      ..documentValue = NovelTextParser().parse('810001', '合成最终篇')
      ..failAfterWatch = true;
    await mountReader(t, remote: remote);
    await readerTap(t, 'reader-complete');
    await readerTap(t, 'reader-watch');
    expect(remote.writes, 1);
    expect(t.widget<FilledButton>(readerKey('reader-watch')).onPressed, isNull);
    remote.failConfirm = false;
    await readerTap(t, 'reader-watch-verify');
    expect(remote.writes, 1);
    expect(find.text('已加入追更'), findsOneWidget);
  });
  testWidgets('next novel saves source and navigates only after pending save', (
    t,
  ) async {
    final remote = ReaderRemote()
      ..documentValue = NovelTextParser().parse(
        '810001',
        '合成结尾',
        next: const NovelNeighbor(id: '810002', title: '旧书铺', viewable: true),
      );
    final f = await mountReader(t, remote: remote);
    f.local.progressGate = Completer<void>();
    await t.tap(readerKey('reader-next-novel'));
    await t.pump();
    expect(
      f.router.routeInformationProvider.value.uri.path,
      '/novels/810001/read',
    );
    f.local.progressGate!.complete();
    await settleImageWidgets(t);
    expect(
      f.router.routeInformationProvider.value.uri.path,
      '/novels/810002/read',
    );
  });
  testWidgets(
    'next navigation stays on the source after save failure and retries',
    (t) async {
      final remote = ReaderRemote()
        ..documentValue = NovelTextParser().parse(
          '810001',
          '合成结尾',
          next: const NovelNeighbor(id: '810002', title: '旧书铺', viewable: true),
        );
      final f = await mountReader(t, remote: remote);
      f.local.progressFail = true;
      await readerTap(t, 'reader-next-novel');
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/810001/read',
      );
      expect(readerKey('reader-end-save-notice'), findsOneWidget);
      f.local.progressFail = false;
      await readerTap(t, 'reader-next-novel');
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/810002/read',
      );
    },
  );
  testWidgets('repeated next action while source save is pending writes once', (
    t,
  ) async {
    final remote = ReaderRemote()
      ..documentValue = NovelTextParser().parse(
        '810001',
        '合成结尾',
        next: const NovelNeighbor(id: '810002', title: '旧书铺', viewable: true),
      );
    final f = await mountReader(t, remote: remote);
    final before = f.local.progressWrites;
    final gate = f.local.progressGate = Completer<void>();
    final action = t
        .widget<FilledButton>(readerKey('reader-next-novel'))
        .onPressed!;
    action();
    await t.pump();
    action();
    expect(f.local.progressWrites - before, 1);
    gate.complete();
    await settleImageWidgets(t);
    expect(
      f.router.routeInformationProvider.value.uri.path,
      '/novels/810002/read',
    );
  });
  testWidgets(
    'completion waits for save and repeat callbacks cannot duplicate it',
    (t) async {
      final remote = ReaderRemote()
        ..latest = true
        ..documentValue = NovelTextParser().parse('810001', '合成最终篇');
      final f = await mountReader(t, remote: remote);
      final before = f.local.progressWrites;
      final gate = f.local.progressGate = Completer<void>();
      final action = t
          .widget<FilledButton>(readerKey('reader-complete'))
          .onPressed!;
      action();
      await t.pump();
      action();
      expect(f.local.progressWrites - before, 1);
      expect(readerKey('reader-latest'), findsNothing);
      gate.complete();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsOneWidget);
      expect(f.local.library.entries.single.completed, true);
    },
  );
  testWidgets(
    'failed completion retains a retryable local draft without latest claim',
    (t) async {
      final remote = ReaderRemote()
        ..latest = true
        ..documentValue = NovelTextParser().parse('810001', '合成最终篇');
      final f = await mountReader(t, remote: remote);
      f.local.progressFail = true;
      await readerTap(t, 'reader-complete');
      expect(readerKey('reader-latest'), findsNothing);
      expect(readerKey('reader-end-save-notice'), findsOneWidget);
      expect(f.local.library.entries.single.completed, false);
      f.local.progressFail = false;
      await readerTap(t, 'reader-complete');
      expect(readerKey('reader-latest'), findsOneWidget);
      expect(f.local.library.entries.single.completed, true);
    },
  );
  testWidgets(
    'confirmed latest back control returns to the preserved reader page',
    (t) async {
      final remote = ReaderRemote()
        ..latest = true
        ..documentValue = NovelTextParser().parse('810001', '合成最终篇');
      final f = await mountReader(t, remote: remote);
      await readerTap(t, 'reader-complete');
      final route = f.router.routeInformationProvider.value.uri.path;
      await readerTap(t, 'reader-back');
      expect(readerKey('reader-latest'), findsNothing);
      expect(find.text('合成最终篇'), findsOneWidget);
      expect(f.local.library.entries.single.completed, true);
      expect(f.router.routeInformationProvider.value.uri.path, route);
    },
  );
  testWidgets('covered reader actions reject previously captured callbacks', (
    t,
  ) async {
    final remote = ReaderRemote()
      ..latest = true
      ..documentValue = NovelTextParser().parse(
        '810001',
        '合成结尾',
        next: const NovelNeighbor(id: '810002', title: '旧书铺', viewable: true),
      );
    final f = await mountReader(t, remote: remote);
    final next = t
        .widget<FilledButton>(readerKey('reader-next-novel'))
        .onPressed!;
    final complete = t
        .widget<FilledButton>(readerKey('reader-complete'))
        .onPressed!;
    final directory = t
        .widget<TextButton>(readerKey('reader-end-directory'))
        .onPressed!;
    unawaited(f.router.push('/novels/810001'));
    await settleImageWidgets(t);
    final writes = f.local.progressWrites;
    next();
    complete();
    directory();
    await t.pump();
    expect(f.local.progressWrites, writes);
    expect(find.text('合成小说详情 810001'), findsOneWidget);
    expect(readerKey('reader-directory'), findsNothing);
  });
  testWidgets(
    'long section restores visible source block through typography and immersion',
    (t) async {
      final remote = ReaderRemote()
        ..documentValue = NovelTextParser().parse(
          '810001',
          List.generate(14, (i) => '合成长段第$i行。' * 5).join('\n'),
        );
      final f = await mountReader(t, remote: remote);
      final scroll = find
          .descendant(
            of: readerKey('reader-pages'),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      await t.drag(scroll, const Offset(0, -420));
      await settleImageWidgets(t);
      final offset = f.local.library.entries.single.offset;
      expect(offset, greaterThan(0));
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-20');
      await readerTap(t, 'reader-line-2.2');
      await readerTap(t, 'reader-sheet-close');
      expect(f.local.library.entries.single.offset, offset);
      expect(t.takeException(), isNull);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(f.local.library.entries.single.offset, offset);
    },
  );
}

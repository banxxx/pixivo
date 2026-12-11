import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

ReaderRemote ending({bool latest = false, bool next = false, String? text}) =>
    ReaderRemote()
      ..latest = latest
      ..documentValue = NovelTextParser().parse(
        '810001',
        text ?? '合成末尾',
        next: next
            ? const NovelNeighbor(
                id: '810002',
                title: '下一篇合成作品',
                viewable: true,
              )
            : null,
      );

VoidCallback filled(WidgetTester t, String key) =>
    t.widget<FilledButton>(readerKey(key)).onPressed!;
VoidCallback textAction(WidgetTester t, String key) =>
    t.widget<TextButton>(readerKey(key)).onPressed!;

Future<void> cover(WidgetTester t, ReaderFixture f) async {
  unawaited(f.router.push('/novels/810001'));
  await settleImageWidgets(t);
  expect(find.text('合成小说详情 810001'), findsOneWidget);
}

void main() {
  testWidgets(
    'night ending card stays readable when reader theme differs from app theme',
    (t) async {
      final f = await mountReader(t, remote: ending(next: true));
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-theme-night');
      await readerTap(t, 'reader-sheet-close');
      final panel = t
          .widget<Material>(
            find
                .descendant(
                  of: readerKey('reader-next-card'),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;
      final background = Theme.of(t.element(readerKey('reader-end')))
          .scaffoldBackgroundColor;
      final painted = Color.alphaBlend(panel, background).computeLuminance();
      for (final key in ['reader-next-title', 'reader-next-series']) {
        final text = t.widget<Text>(readerKey(key));
        final ink = text.style!.color!.computeLuminance();
        expect((ink + .05) / (painted + .05), greaterThan(4.5));
      }
      await readerTap(t, 'reader-end-directory');
      final headerInk = t
          .widget<Text>(readerKey('reader-sheet-title'))
          .style!
          .color!;
      final sheetBackground = Theme.of(
        t.element(readerKey('reader-sheet-title')),
      ).colorScheme.surface;
      expect(
        (headerInk.computeLuminance() + .05) /
            (sheetBackground.computeLuminance() + .05),
        greaterThan(4.5),
      );
      await readerTap(t, 'reader-sheet-close');
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-theme-paper');
      await readerTap(t, 'reader-sheet-close');
      final lightPanel = t
          .widget<Material>(
            find
                .descendant(
                  of: readerKey('reader-next-card'),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;
      expect(lightPanel.computeLuminance(), greaterThan(.8));
      expect(f.local.library.entries.single.offset, offset);
    },
  );
  testWidgets(
    'completed save cannot replace a newer document section selection',
    (t) async {
      final f = await mountReader(
        t,
        remote: ending(
          latest: true,
          text: '[chapter:开始]\n开始正文\n[newpage]\n末尾正文',
        ),
      );
      await readerTap(t, 'reader-next');
      final gate = f.local.progressGate = Completer<void>();
      filled(t, 'reader-complete')();
      await t.pump();
      textAction(t, 'reader-previous')();
      await t.pump();
      gate.complete();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsNothing);
      expect(f.local.library.entries.single.completed, false);
      expect(f.local.library.entries.single.offset, 0);
    },
  );
  testWidgets('series pending save cannot navigate over a covering route', (
    t,
  ) async {
    final f = await mountReader(t, remote: ending(latest: true));
    await readerTap(t, 'reader-complete');
    final gate = f.local.progressGate = Completer<void>();
    textAction(t, 'reader-back-series')();
    await t.pump();
    await cover(t, f);
    gate.complete();
    await settleImageWidgets(t);
    expect(find.text('合成小说详情 810001'), findsOneWidget);
    f.router.pop();
    await settleImageWidgets(t);
    expect(readerKey('reader-latest'), findsOneWidget);
    expect(textAction(t, 'reader-back-series'), isNotNull);
  });
  testWidgets(
    'ending callbacks captured before latest cannot open an old directory or leave reading',
    (t) async {
      final f = await mountReader(t, remote: ending(latest: true));
      final directory = textAction(t, 'reader-end-directory');
      final complete = filled(t, 'reader-complete');
      final back = t.widget<IconButton>(readerKey('reader-back')).onPressed!;
      await readerTap(t, 'reader-complete');
      final writes = f.local.progressWrites;
      directory();
      complete();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsOneWidget);
      expect(readerKey('reader-directory-sheet'), findsNothing);
      expect(f.local.progressWrites, writes);
      back();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsNothing);
      expect(readerKey('reader-pages'), findsOneWidget);
    },
  );
  testWidgets(
    'completion uses current series confirmation after pending local save',
    (t) async {
      final remote = ending(latest: true);
      final f = await mountReader(t, remote: remote);
      final gate = f.local.progressGate = Completer<void>();
      filled(t, 'reader-complete')();
      await t.pump();
      remote.latest = false;
      f.container.invalidate(novelSeriesProvider('810200'));
      await settleImageWidgets(t);
      gate.complete();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsNothing);
      expect(find.textContaining('未确认最新篇章'), findsOneWidget);
    },
  );
  testWidgets('next save completing beneath a covering route cannot navigate', (
    t,
  ) async {
    final f = await mountReader(t, remote: ending(next: true));
    final gate = f.local.progressGate = Completer<void>();
    filled(t, 'reader-next-novel')();
    await t.pump();
    await cover(t, f);
    gate.complete();
    await settleImageWidgets(t);
    expect(find.text('合成小说详情 810001'), findsOneWidget);
    f.router.pop();
    await settleImageWidgets(t);
    expect(filled(t, 'reader-next-novel'), isNotNull);
    expect(
      f.router.routeInformationProvider.value.uri.path,
      '/novels/810001/read',
    );
  });
  testWidgets(
    'completion beneath a covering route waits for an explicit new action',
    (t) async {
      final f = await mountReader(t, remote: ending(latest: true));
      final gate = f.local.progressGate = Completer<void>();
      filled(t, 'reader-complete')();
      await t.pump();
      await cover(t, f);
      gate.complete();
      await settleImageWidgets(t);
      f.router.pop();
      await settleImageWidgets(t);
      expect(readerKey('reader-latest'), findsNothing);
      final writes = f.local.progressWrites;
      await readerTap(t, 'reader-complete');
      expect(readerKey('reader-latest'), findsOneWidget);
      expect(f.local.progressWrites, writes);
    },
  );
  testWidgets('latest top and system back preserve the last document section', (
    t,
  ) async {
    final remote = ending(
      latest: true,
      text: '[chapter:起点]\n起点内容\n[newpage]\n末页合成正文',
    );
    final f = await mountReader(t, remote: remote);
    await readerTap(t, 'reader-next');
    final offset = f.local.library.entries.single.offset;
    expect(offset, greaterThan(0));
    await readerTap(t, 'reader-complete');
    await readerTap(t, 'reader-back');
    expect(find.text('末页合成正文').hitTestable(), findsOneWidget);
    expect(f.local.library.entries.single.offset, offset);
    expect(f.local.library.entries.single.completed, true);
    final writes = f.local.progressWrites;
    await readerTap(t, 'reader-complete');
    expect(f.local.progressWrites, writes);
    await t.binding.handlePopRoute();
    await settleImageWidgets(t);
    expect(readerKey('reader-latest'), findsNothing);
    expect(find.text('末页合成正文').hitTestable(), findsOneWidget);
    expect(f.local.library.entries.single.offset, offset);
  });
  testWidgets(
    'series navigation waits for save failure recovery and suppresses repeat actions',
    (t) async {
      final f = await mountReader(t, remote: ending(latest: true));
      await readerTap(t, 'reader-complete');
      f.local.progressFail = true;
      await readerTap(t, 'reader-back-series');
      expect(readerKey('reader-latest'), findsOneWidget);
      expect(find.text('阅读位置尚未保存'), findsOneWidget);
      f.local.progressFail = false;
      final gate = f.local.progressGate = Completer<void>();
      final action = textAction(t, 'reader-back-series');
      final writes = f.local.progressWrites;
      action();
      await t.pump();
      action();
      expect(f.local.progressWrites, writes + 1);
      gate.complete();
      await settleImageWidgets(t);
      expect(find.text('合成系列详情'), findsOneWidget);
    },
  );
  testWidgets(
    'latest captured watch and series callbacks reject covered and returned reader',
    (t) async {
      final f = await mountReader(t, remote: ending(latest: true));
      await readerTap(t, 'reader-complete');
      final watch = filled(t, 'reader-watch'),
          series = textAction(t, 'reader-back-series');
      final back = t.widget<IconButton>(readerKey('reader-back')).onPressed!;
      await cover(t, f);
      final writes = f.local.progressWrites, reads = f.remote.seriesCalls;
      watch();
      series();
      back();
      await settleImageWidgets(t);
      expect(f.remote.writes, 0);
      expect(f.remote.seriesCalls, reads);
      expect(f.local.progressWrites, writes);
      expect(find.text('合成小说详情 810001'), findsOneWidget);
      f.router.pop();
      await settleImageWidgets(t);
      await readerTap(t, 'reader-back');
      watch();
      series();
      await settleImageWidgets(t);
      expect(f.remote.writes, 0);
      expect(readerKey('reader-latest'), findsNothing);
    },
  );
  testWidgets(
    'uncertain watch only verifies and old write callbacks cannot repeat',
    (t) async {
      final remote = ending(latest: true)..failAfterWatch = true;
      final f = await mountReader(t, remote: remote);
      await readerTap(t, 'reader-complete');
      final watch = filled(t, 'reader-watch');
      watch();
      await settleImageWidgets(t);
      expect(remote.writes, 1);
      final verify = textAction(t, 'reader-watch-verify');
      watch();
      await settleImageWidgets(t);
      expect(remote.writes, 1);
      await cover(t, f);
      final reads = remote.seriesCalls;
      verify();
      await settleImageWidgets(t);
      expect(remote.seriesCalls, reads);
      f.router.pop();
      await settleImageWidgets(t);
      remote.failConfirm = false;
      verify();
      await settleImageWidgets(t);
      watch();
      verify();
      await settleImageWidgets(t);
      expect(remote.writes, 1);
      expect(find.text('已加入追更'), findsOneWidget);
    },
  );
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      'ending callbacks and delayed save reject $change scope replacement',
      (t) async {
        final remote = ending(next: true);
        final f = await mountReader(t, remote: remote);
        final local = f.local;
        final next = filled(t, 'reader-next-novel'),
            complete = filled(t, 'reader-complete');
        final directory = textAction(t, 'reader-end-directory');
        final gate = local.progressGate = Completer<void>();
        next();
        await t.pump();
        local.progressGate = null;
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote'
              ? ending(next: true, text: '新远端范围的合成末尾')
              : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await settleImageWidgets(t);
        final writes = f.local.progressWrites;
        next();
        complete();
        directory();
        await t.pump();
        expect(f.local.progressWrites, writes);
        gate.complete();
        await settleImageWidgets(t);
        // A remote-only replacement keeps the local writer queue. The new
        // reader initial save was queued behind the old pending write.
        expect(f.local.progressWrites, writes + (change == 'remote' ? 1 : 0));
        expect(
          f.container
              .read(novelReadingProvider)
              .library!
              .entries
              .single
              .fingerprint,
          f.remote.documentValue!.fingerprint,
        );
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/novels/810001/read',
        );
        expect(readerKey('reader-directory-sheet'), findsNothing);
        expect(readerKey('reader-latest'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'latest watch and series actions reject $change scope replacement',
      (t) async {
        final remote = ending(latest: true);
        final f = await mountReader(t, remote: remote);
        await readerTap(t, 'reader-complete');
        final watch = filled(t, 'reader-watch'),
            series = textAction(t, 'reader-back-series');
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote' ? ending(latest: true) : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await settleImageWidgets(t);
        final writes = f.local.progressWrites;
        watch();
        series();
        await settleImageWidgets(t);
        expect(remote.writes, 0);
        expect(f.remote.writes, 0);
        expect(f.local.progressWrites, writes);
        expect(find.text('合成系列详情'), findsNothing);
      },
    );
  }
  testWidgets('latest metadata loss removes stale latest declaration', (
    t,
  ) async {
    final remote = ending(latest: true);
    final f = await mountReader(t, remote: remote);
    await readerTap(t, 'reader-complete');
    remote.latest = false;
    f.container.invalidate(novelSeriesProvider('810200'));
    await settleImageWidgets(t);
    expect(
      t.widget<Text>(readerKey('reader-status-title')).data,
      contains('未确认最新篇章'),
    );
    expect(find.text('已读到最新一篇'), findsNothing);
  });
  for (final viewport in [
    ('narrow', const Size(320, 640)),
    ('short', const Size(640, 390)),
  ]) {
    testWidgets(
      'ending and latest actions stay reachable with large text $viewport',
      (t) async {
        final remote = ending(latest: true);
        final f = await mountReader(
          t,
          remote: remote,
          size: viewport.$2,
          scale: 2,
        );
        await readerTap(t, 'reader-complete');
        await t.ensureVisible(readerKey('reader-back-series'));
        await t.pump();
        expect(readerKey('reader-back-series').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        await readerTap(t, 'reader-back-series');
        expect(find.text('合成系列详情'), findsOneWidget);
        expect(f.local.library.entries.single.completed, true);
      },
    );
  }
}

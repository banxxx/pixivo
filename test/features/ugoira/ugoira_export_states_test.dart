import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';

import '../../support/ugoira_player_fakes.dart';

FilledButton exportButton(WidgetTester t, String name) =>
    t.widget<FilledButton>(
      find.descendant(of: playerKey(name), matching: find.byType(FilledButton)),
    );

void main() {
  testWidgets(
    'export status distinguishes preparation observed counts and unknown total',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      expect(find.text('正在准备导出'), findsOneWidget);
      expect(find.text('GIF · 最长边 1024 px'), findsOneWidget);
      processor.report!(const UgoiraProgress(UgoiraPhase.exporting, 2, 3));
      await playerPump(t);
      expect(find.text('正在处理第 2 / 3 帧'), findsOneWidget);
      final semantics = t.ensureSemantics();
      try {
        await t.pump();
        expect(
          t
              .widget<LinearProgressIndicator>(
                playerKey('ugoira-export-progress-track'),
              )
              .value,
          closeTo(2 / 3, .001),
        );
        expect(
          t.getSemantics(playerKey('ugoira-export-progress-track')).label,
          '正在导出',
        );
        expect(
          t.getSemantics(playerKey('ugoira-export-progress-track')).value,
          '67',
        );
        processor.report!(const UgoiraProgress(UgoiraPhase.exporting, 2, null));
        await playerPump(t);
        expect(find.text('已处理 2 帧'), findsOneWidget);
        expect(
          t.widget<Text>(playerKey('ugoira-export-progress-label')).data,
          isNot(contains(' / ')),
        );
        expect(
          t
              .widget<LinearProgressIndicator>(
                playerKey('ugoira-export-progress-track'),
              )
              .value,
          isNull,
        );
        expect(
          t.getSemantics(playerKey('ugoira-export-progress-track')).value,
          '已处理 2 帧',
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'export completion reports observed file metadata and keeps both local routes',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      expect(f.state.savedJobId, isNotNull);
      final bytes = f.files.existing.values.single.length;
      expect(
        find.text('GIF · 3 帧 · ${(bytes / 1024).toStringAsFixed(1)} KiB'),
        findsOneWidget,
      );
      expect(find.text('已保存到本机下载，离线也可打开。'), findsOneWidget);
      await playerTap(t, 'ugoira-open-file');
      expect(find.text('合成离线文件'), findsOneWidget);
      f.router.pop();
      await t.pump(const Duration(milliseconds: 500));
      await playerPump(t);
      await playerTap(t, 'ugoira-open-downloads');
      expect(find.text('合成下载管理'), findsOneWidget);
      expect(f.processor.exports, 1);
      expect(f.files.existing.values.single.length, bytes);
    },
  );

  testWidgets(
    'export completion blocks navigation and duplicate media actions while saving',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.albumGate = Completer<void>();
      await playerTap(t, 'ugoira-album');
      expect(exportButton(t, 'ugoira-album').onPressed, isNull);
      expect(exportButton(t, 'ugoira-share-file').onPressed, isNull);
      for (final key in ['ugoira-open-file', 'ugoira-open-downloads']) {
        expect(t.widget<TextButton>(playerKey(key)).onPressed, isNull);
      }
      await playerTap(t, 'ugoira-sheet-close');
      expect(playerKey('ugoira-export-sheet'), findsOneWidget);
      expect(find.text('导出完成'), findsOneWidget);
      f.media.albumGate!.complete();
      await playerPump(t);
      expect(f.state.albumSaved, true);
      expect(f.media.albums, 1);
      expect(f.processor.exports, 1);
      expect(exportButton(t, 'ugoira-album').onPressed, isNull);
      expect(exportButton(t, 'ugoira-share-file').onPressed, isNotNull);
    },
  );

  testWidgets(
    'export failure retains accurate storage cause and retries cached frames once',
    (t) async {
      final processor = PlayerProcessor()
        ..failure = const UgoiraFailure(UgoiraFailureKind.storage);
      final f = await mountPlayer(t, processor: processor);
      final clip = f.state.clip;
      await exportPlayer(t);
      expect(find.text('导出未完成'), findsOneWidget);
      expect(find.textContaining('保存失败，请检查存储空间后重试'), findsOneWidget);
      expect(find.textContaining('已缓存的帧仍可播放。'), findsOneWidget);
      expect(find.textContaining('可用空间不足'), findsNothing);
      expect(f.state.clip, same(clip));
      processor.failure = null;
      processor.gate = Completer<void>();
      final retry = exportButton(t, 'ugoira-start-export').onPressed!;
      retry();
      retry();
      await playerPump(t);
      expect(processor.exports, 2);
      expect(f.remote.calls, 1);
      processor.gate!.complete();
      await playerPump(t);
      expect(find.text('导出完成'), findsOneWidget);
      expect(f.state.failure, isNull);
      expect(f.state.clip, same(clip));
      expect(f.files.existing.length, 1);
    },
  );

  testWidgets(
    'export canceled status stays neutral and returns to retained player',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      final f = await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      f.action.suspend();
      await playerPump(t);
      final notice = t.widget<Text>(playerKey('ugoira-export-failure-text'));
      expect(notice.data, contains('任务已取消'));
      expect(notice.style!.color, const Color(0xff656d78));
      expect(notice.data, isNot(contains('保存失败')));
      await playerTap(t, 'ugoira-back-player');
      processor.gate!.complete();
      await playerPump(t);
      expect(playerKey('ugoira-export-sheet'), findsNothing);
      expect(f.state.clip, isNotNull);
      expect(f.files.existing, isEmpty);
    },
  );

  for (final scope in ['account', 'manager']) {
    testWidgets('export completed actions disappear after $scope replacement', (
      t,
    ) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      final openFile = t
          .widget<TextButton>(playerKey('ugoira-open-file'))
          .onPressed!;
      f.change(scope);
      await playerPump(t);
      openFile();
      await playerPump(t);
      expect(playerKey('ugoira-export-sheet'), findsNothing);
      expect(find.text('合成离线文件'), findsNothing);
      expect(f.media.shares, 0);
      expect(t.takeException(), isNull);
    });
  }

  for (final viewport in [
    ('large', const Size(320, 640), 2.0),
    ('short', const Size(640, 390), 2.0),
  ]) {
    for (final phase in ['processing', 'complete', 'failed']) {
      testWidgets(
        'export $phase ${viewport.$1} keeps status scrollable and actions reachable',
        (t) async {
          final processor = PlayerProcessor();
          if (phase == 'processing') processor.gate = Completer<void>();
          if (phase == 'failed') {
            processor.failure = const UgoiraFailure(UgoiraFailureKind.storage);
          }
          final f = await mountPlayer(
            t,
            processor: processor,
            size: viewport.$2,
            scale: viewport.$3,
          );
          await exportPlayer(t);
          expect(t.takeException(), isNull);
          expect(playerKey('ugoira-sheet-close').hitTestable(), findsOneWidget);
          if (phase == 'processing') {
            await t.ensureVisible(playerKey('ugoira-export-after-hint'));
            await playerPump(t);
            await playerTap(t, 'ugoira-cancel');
            await playerTap(t, 'ugoira-confirm-cancel');
            expect(f.state.canceled, true);
          } else if (phase == 'complete') {
            await playerTap(t, 'ugoira-open-file');
            expect(find.text('合成离线文件'), findsOneWidget);
            f.router.pop();
            await t.pump(const Duration(milliseconds: 500));
            await playerPump(t);
            expect(playerKey('ugoira-album').hitTestable(), findsOneWidget);
            expect(
              playerKey('ugoira-share-file').hitTestable(),
              findsOneWidget,
            );
          } else {
            await t.ensureVisible(playerKey('ugoira-export-failure-text'));
            await playerPump(t);
            expect(
              playerKey('ugoira-start-export').hitTestable(),
              findsOneWidget,
            );
            await playerTap(t, 'ugoira-back-player');
            expect(f.state.clip, isNotNull);
          }
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

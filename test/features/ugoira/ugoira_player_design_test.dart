import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';

import '../../support/ugoira_player_fakes.dart';

void main() {
  testWidgets(
    'unknown loading never invents percentage while known download progress is real',
    (t) async {
      final remote = PlayerRemote()..archiveGate = Completer<void>();
      await mountPlayer(t, remote: remote);
      expect(find.textContaining('%'), findsNothing);
      expect(
        t.getCenter(find.byType(CircularProgressIndicator)).dx,
        195,
        reason:
            'short preparation copy must not move the loading state off center',
      );
      remote.report!(const UgoiraProgress(UgoiraPhase.downloading, 48, 100));
      await t.pump();
      expect(find.textContaining('48%'), findsOneWidget);
      await playerTap(t, 'ugoira-cancel');
      remote.archiveGate!.complete();
      await playerPump(t);
      expect(playerKey('ugoira-frame'), findsNothing);
      expect(playerKey('ugoira-reload'), findsOneWidget);
    },
  );
  testWidgets(
    'failed loading retries and never enables export before clip exists',
    (t) async {
      final remote = PlayerRemote()
        ..failure = const UgoiraFailure(UgoiraFailureKind.invalidArchive);
      await mountPlayer(t, remote: remote);
      expect(playerKey('ugoira-export'), findsNothing);
      expect(find.text('动图暂时无法播放'), findsOneWidget);
      remote.failure = null;
      await playerTap(t, 'ugoira-reload');
      expect(remote.calls, 2);
      expect(playerKey('ugoira-frame'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'frame steps follow source delay boundaries and stop at endpoints',
    (t) async {
      await mountPlayer(t);
      expect(
        t.widget<IconButton>(playerKey('ugoira-previous-frame')).onPressed,
        isNull,
      );
      await playerTap(t, 'ugoira-next-frame');
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(
        t.widget<Text>(playerKey('ugoira-frame-index')).data,
        '帧 2 / 3 · 延迟 700ms',
      );
      await playerTap(t, 'ugoira-next-frame');
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 1100);
      expect(
        t.widget<IconButton>(playerKey('ugoira-next-frame')).onPressed,
        isNull,
      );
      await playerTap(t, 'ugoira-previous-frame');
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(playerKey('ugoira-paused-hint'), findsOneWidget);
    },
  );
  testWidgets(
    'speed selection keeps anchor applies immediately and leaves export timings untouched',
    (t) async {
      final f = await mountPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      await playerTap(t, 'ugoira-speed');
      await playerTap(t, 'ugoira-speed-2.0');
      await playerTap(t, 'ugoira-sheet-close');
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(find.text('2×'), findsOneWidget);
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 600);
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      await exportPlayer(t);
      expect(f.state.savedJobId, isNotNull);
      expect(f.state.clip!.metadata.frames.map((v) => v.delayMs), [
        400,
        700,
        1100,
      ]);
    },
  );
  testWidgets(
    'single playback stops at last millisecond and restart starts first frame',
    (t) async {
      await mountPlayer(t);
      await playerTap(t, 'ugoira-loop');
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 2400));
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 2199);
      expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '播放');
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 0);
    },
  );
  testWidgets(
    'opening preview controls pauses while retaining decoded backdrop',
    (t) async {
      await mountPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      await playerTap(t, 'ugoira-speed');
      final before = t
          .widget<RawImage>(
            find.byKey(const ValueKey('ugoira-frame'), skipOffstage: false),
          )
          .image;
      expect(before, isNotNull);
      await playerTap(t, 'ugoira-sheet-close');
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '播放');
    },
  );
  testWidgets(
    'closing export options does not encode and only GIF is offered',
    (t) async {
      final f = await mountPlayer(t);
      await playerTap(t, 'ugoira-export');
      expect(find.text('WebP'), findsNothing);
      expect(find.text('MP4'), findsNothing);
      await playerTap(t, 'ugoira-sheet-close');
      expect(f.processor.exports, 0);
      expect(f.manager.state.jobs, isEmpty);
    },
  );
  testWidgets(
    'export uses actual byte count and sharing verified GIF never reencodes',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      expect(find.text('导出完成'), findsOneWidget);
      expect(f.state.savedBytes, f.files.existing.values.single.length);
      await t.tap(find.text('分享文件'));
      await playerPump(t);
      expect(f.media.shares, 1);
      expect(f.media.shared!.path, endsWith('/animation.gif'));
      expect(f.processor.exports, 1);
      expect(find.text('文件已交给系统分享'), findsOneWidget);
    },
  );
  testWidgets(
    'cancel requires confirmation and keep exporting preserves operation',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      processor.report!(const UgoiraProgress(UgoiraPhase.exporting, 1, 3));
      await t.pump();
      await playerTap(t, 'ugoira-cancel');
      expect(processor.last!.isCancelled, false);
      await playerTap(t, 'ugoira-continue-export');
      expect(processor.last!.isCancelled, false);
      await playerTap(t, 'ugoira-cancel');
      await playerTap(t, 'ugoira-confirm-cancel');
      expect(processor.last!.isCancelled, true);
      processor.gate!.complete();
      await playerPump(t);
      expect(playerKey('ugoira-export-sheet'), findsNothing);
      expect(playerKey('ugoira-frame'), findsOneWidget);
    },
  );
  testWidgets('completion during cancel confirmation preserves saved output', (
    t,
  ) async {
    final processor = PlayerProcessor()..gate = Completer<void>();
    final f = await mountPlayer(t, processor: processor);
    await exportPlayer(t);
    await playerTap(t, 'ugoira-cancel');
    processor.gate!.complete();
    await playerPump(t);
    expect(f.state.savedJobId, isNotNull);
    await playerTap(t, 'ugoira-confirm-cancel');
    expect(find.text('导出完成'), findsOneWidget);
    expect(f.files.existing, isNotEmpty);
  });
  testWidgets(
    'failed encode keeps frames and explicit retry completes without reloading',
    (t) async {
      final processor = PlayerProcessor()
        ..failure = const UgoiraFailure(UgoiraFailureKind.budget);
      final f = await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      expect(find.text('导出未完成'), findsOneWidget);
      expect(f.state.clip, isNotNull);
      processor.failure = null;
      await playerTap(t, 'ugoira-start-export');
      expect(f.processor.exports, 2);
      expect(f.remote.calls, 1);
      expect(f.state.savedJobId, isNotNull);
    },
  );
  testWidgets(
    'foreground export suspends in background and late encoder cannot publish success',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      final f = await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(processor.last!.isCancelled, true);
      processor.gate!.complete();
      await playerPump(t);
      expect(f.state.savedJobId, isNull);
      expect(f.files.existing, isEmpty);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await playerPump(t);
    },
  );
  testWidgets(
    'external route covering export cancels encoding and rejects late output',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      final f = await mountPlayer(t, processor: processor);
      await exportPlayer(t);
      unawaited(f.router.push('/downloads'));
      await playerPump(t);
      expect(processor.last!.isCancelled, true);
      processor.gate!.complete();
      await playerPump(t);
      expect(f.state.savedJobId, isNull);
      expect(f.files.existing, isEmpty);
      f.router.pop();
      await playerPump(t);
      expect(find.text('导出完成'), findsNothing);
    },
  );
  testWidgets(
    'album scope guard rejects prepared file before platform action',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      final result = await f.manager.exportJobs({
        f.state.savedJobId!,
      }, isCurrent: () => false);
      expect(result.succeeded, isEmpty);
      expect(result.failures, isEmpty);
      expect(f.media.albums, 0);
      expect(f.files.existing, isNotEmpty);
    },
  );
  for (final kind in [
    'account',
    'user',
    'remote',
    'processor',
    'artwork',
    'manager',
  ]) {
    testWidgets(
      '$kind replacement closes stale export and rejects late completion',
      (t) async {
        final processor = PlayerProcessor()..gate = Completer<void>();
        final f = await mountPlayer(t, processor: processor);
        await exportPlayer(t);
        f.change(kind);
        await playerPump(t);
        expect(playerKey('ugoira-export-sheet'), findsNothing);
        expect(processor.last!.isCancelled, true);
        processor.gate!.complete();
        await playerPump(t);
        expect(f.state.savedJobId, isNull);
        expect(f.files.existing, isEmpty);
      },
    );
  }
  testWidgets(
    'album denial alone opens permission page and successful retry does not reencode',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.albumFailure = const DownloadFailure(
        DownloadFailureKind.permissionDenied,
      );
      await playerTap(t, 'ugoira-album');
      expect(playerKey('ugoira-permission-page'), findsOneWidget);
      expect(f.state.albumDenied, true);
      await playerTap(t, 'ugoira-open-settings');
      expect(f.media.settings, 1);
      expect(f.media.albums, 1);
      Navigator.of(t.element(playerKey('ugoira-permission-page'))).pop();
      await playerPump(t);
      f.media.albumFailure = null;
      await playerTap(t, 'ugoira-album');
      expect(f.state.albumSaved, true);
      expect(f.processor.exports, 1);
      await f.action.saveToAlbum();
      expect(f.media.albums, 2);
    },
  );
  testWidgets(
    'ordinary album storage failure preserves file and never claims permission denial',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.albumFailure = const DownloadFailure(DownloadFailureKind.storage);
      await playerTap(t, 'ugoira-album');
      expect(playerKey('ugoira-permission-page'), findsNothing);
      expect(f.state.albumDenied, false);
      expect(f.state.savedJobId, isNotNull);
      expect(f.files.existing, isNotEmpty);
    },
  );
  testWidgets(
    'failed settings launch is explicit and never claims album permission granted',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.albumFailure = const DownloadFailure(
        DownloadFailureKind.permissionDenied,
      );
      f.media.settingsResult = false;
      await playerTap(t, 'ugoira-album');
      await playerTap(t, 'ugoira-open-settings');
      expect(find.textContaining('未能打开系统设置'), findsOneWidget);
      expect(f.state.albumSaved, false);
      expect(f.media.albums, 1);
    },
  );
  testWidgets(
    'sharing dismissal is neutral and missing file has retryable feedback',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.shareResult = DownloadShareOutcome.dismissed;
      await t.tap(find.text('分享文件'));
      await playerPump(t);
      expect(find.text('文件已交给系统分享'), findsNothing);
      expect(find.textContaining('未能分享文件'), findsNothing);
      f.files.existing.clear();
      await t.tap(find.text('分享文件'));
      await playerPump(t);
      expect(find.textContaining('未能分享文件'), findsOneWidget);
      expect(f.media.shares, 1);
    },
  );
  testWidgets('late share does not present old file after scope invalidation', (
    t,
  ) async {
    final f = await mountPlayer(t);
    await exportPlayer(t);
    f.media.shareGate = Completer<void>();
    await t.tap(find.text('分享文件'));
    await playerPump(t);
    f.change('account');
    await playerPump(t);
    f.media.shareGate!.complete();
    await playerPump(t);
    expect(f.media.shares, 0);
    expect(f.state.shareOutcome, isNull);
  });
  testWidgets(
    'album action suppresses duplicate taps and late success after identity change',
    (t) async {
      final f = await mountPlayer(t);
      await exportPlayer(t);
      f.media.albumGate = Completer<void>();
      await playerTap(t, 'ugoira-album');
      await f.action.saveToAlbum();
      expect(f.media.albums, 1);
      f.change('user');
      await playerPump(t);
      f.media.albumGate!.complete();
      await playerPump(t);
      expect(f.state.albumSaved, false);
      expect(playerKey('ugoira-export-sheet'), findsNothing);
    },
  );
  testWidgets(
    'foreign generated job cannot be shared through current manager',
    (t) async {
      final f = await mountPlayer(t);
      await expectLater(
        f.manager.shareGeneratedGif('foreign-job', isCurrent: () => true),
        throwsA(isA<DownloadFailure>()),
      );
      expect(f.media.shares, 0);
      await expectLater(
        f.manager.shareGeneratedGif('foreign-job', isCurrent: () => false),
        throwsA(isA<RequestCancelled>()),
      );
    },
  );
  testWidgets(
    'large text and narrow viewport retain speed export and cancel controls',
    (t) async {
      final f = await mountPlayer(t, size: const Size(320, 640), scale: 2);
      await playerTap(t, 'ugoira-speed');
      await playerTap(t, 'ugoira-speed-2.0');
      await playerTap(t, 'ugoira-sheet-close');
      await playerTap(t, 'ugoira-export');
      expect(t.takeException(), isNull);
      await playerTap(t, 'ugoira-start-export');
      expect(f.state.savedJobId, isNotNull);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('landscape keeps frame and actions reachable without overflow', (
    t,
  ) async {
    await mountPlayer(t, size: const Size(844, 390));
    await playerTap(t, 'ugoira-next-frame');
    await playerTap(t, 'ugoira-export');
    expect(playerKey('ugoira-start-export'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

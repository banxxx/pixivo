import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_sheets.dart';

import '../../support/ugoira_player_fakes.dart';

Future<PlayerFixture> permission(
  WidgetTester t, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = await mountPlayer(t, size: size, scale: scale);
  await exportPlayer(t);
  f.media.albumFailure = const DownloadFailure(
    DownloadFailureKind.permissionDenied,
  );
  await playerTap(t, 'ugoira-album');
  return f;
}

VoidCallback action(WidgetTester t, String key) => t
    .widget<FilledButton>(
      find.descendant(of: playerKey(key), matching: find.byType(FilledButton)),
    )
    .onPressed!;

void main() {
  for (final dismissal in ['barrier', 'back']) {
    testWidgets('$dismissal dismisses confirmation without canceling export', (
      t,
    ) async {
      final p = PlayerProcessor()..gate = Completer<void>();
      final f = await mountPlayer(t, processor: p);
      await exportPlayer(t);
      await playerTap(t, 'ugoira-cancel');
      if (dismissal == 'barrier') {
        await t.tapAt(const Offset(10, 130));
      } else {
        await t.binding.handlePopRoute();
      }
      await playerPump(t);
      await t.pump(const Duration(milliseconds: 500));
      expect(playerKey('ugoira-cancel-surface'), findsNothing);
      expect(p.last!.isCancelled, false);
      expect(f.state.progress!.phase, UgoiraPhase.exporting);
      p.gate!.complete();
      await playerPump(t);
      expect(f.state.savedJobId, isNotNull);
    });
  }
  testWidgets('stale confirmation callback cannot pop a replacement route', (
    t,
  ) async {
    final p = PlayerProcessor()..gate = Completer<void>();
    final f = await mountPlayer(t, processor: p);
    await exportPlayer(t);
    await playerTap(t, 'ugoira-cancel');
    final old = action(t, 'ugoira-confirm-cancel');
    await playerTap(t, 'ugoira-continue-export');
    unawaited(f.router.push('/downloads'));
    await playerPump(t);
    old();
    await playerPump(t);
    expect(find.text('合成下载管理'), findsOneWidget);
    expect(f.state.savedJobId, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'failure during confirmation remains retryable without clearing cached clip',
    (t) async {
      final p = PlayerProcessor()
        ..gate = Completer<void>()
        ..failure = const UgoiraFailure(UgoiraFailureKind.storage);
      final f = await mountPlayer(t, processor: p);
      await exportPlayer(t);
      final clip = f.state.clip;
      await playerTap(t, 'ugoira-cancel');
      p.gate!.complete();
      await playerPump(t);
      await playerTap(t, 'ugoira-confirm-cancel');
      expect(find.text('导出未完成'), findsOneWidget);
      expect(f.state.clip, same(clip));
      expect(f.state.failure!.kind, UgoiraFailureKind.storage);
      p.failure = null;
      await playerTap(t, 'ugoira-start-export');
      expect(f.state.savedJobId, isNotNull);
      expect(f.remote.calls, 1);
    },
  );
  for (final kind in ['account', 'manager']) {
    testWidgets(
      '$kind invalidation removes confirmation and rejects its old action',
      (t) async {
        final p = PlayerProcessor()..gate = Completer<void>();
        final f = await mountPlayer(t, processor: p);
        await exportPlayer(t);
        await playerTap(t, 'ugoira-cancel');
        final old = action(t, 'ugoira-confirm-cancel');
        f.change(kind);
        await playerPump(t);
        expect(playerKey('ugoira-cancel-surface'), findsNothing);
        expect(playerKey('ugoira-export-sheet'), findsNothing);
        unawaited(f.router.push('/downloads'));
        await playerPump(t);
        old();
        p.gate!.complete();
        await playerPump(t);
        expect(find.text('合成下载管理'), findsOneWidget);
        expect(f.files.existing, isEmpty);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'permission settings suppress duplicate and competing actions without granting access',
    (t) async {
      final f = await permission(t);
      final settings = action(t, 'ugoira-open-settings');
      final share = action(t, 'ugoira-permission-share');
      f.media.settingsGate = Completer<void>();
      settings();
      settings();
      share();
      await playerPump(t);
      expect(f.media.settings, 1);
      expect(f.media.shares, 0);
      expect(
        t.widget<UgoiraAction>(playerKey('ugoira-open-settings')).onPressed,
        isNull,
      );
      f.media.settingsGate!.complete();
      await playerPump(t);
      expect(f.state.albumDenied, true);
      expect(f.state.albumSaved, false);
      expect(f.media.albums, 1);
      expect(f.processor.exports, 1);
      expect(
        t.widget<UgoiraAction>(playerKey('ugoira-open-settings')).onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'settings and share failures retain both accessible recovery messages',
    (t) async {
      final semantics = t.ensureSemantics();
      final f = await permission(t);
      f.media.settingsResult = false;
      await playerTap(t, 'ugoira-open-settings');
      f.media.shareResult = DownloadShareOutcome.unavailable;
      await playerTap(t, 'ugoira-permission-share');
      expect(find.textContaining('未能打开系统设置'), findsOneWidget);
      expect(find.textContaining('未能分享文件'), findsOneWidget);
      for (final key in [
        'ugoira-permission-settings-error',
        'ugoira-permission-share-error',
      ]) {
        expect(
          t.getSemantics(playerKey(key)),
          matchesSemantics(
            isLiveRegion: true,
            label: t.widget<Text>(playerKey(key)).data,
          ),
        );
      }
      expect(f.files.existing, isNotEmpty);
      expect(f.processor.exports, 1);
      semantics.dispose();
    },
  );
  testWidgets(
    'permission share dismissal stays neutral and retains exported file',
    (t) async {
      final f = await permission(t);
      f.media.shareResult = DownloadShareOutcome.dismissed;
      await playerTap(t, 'ugoira-permission-share');
      expect(playerKey('ugoira-permission-share-error'), findsNothing);
      expect(f.media.shares, 1);
      expect(f.files.existing, isNotEmpty);
      expect(f.processor.exports, 1);
      expect(f.state.albumDenied, true);
    },
  );
  testWidgets(
    'permission missing file reports share failure without invoking platform',
    (t) async {
      final f = await permission(t);
      f.files.existing.clear();
      await playerTap(t, 'ugoira-permission-share');
      expect(playerKey('ugoira-permission-share-error'), findsOneWidget);
      expect(f.media.shares, 0);
      expect(f.processor.exports, 1);
      await playerTap(t, 'ugoira-permission-back');
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('导出完成'), findsOneWidget);
    },
  );
  testWidgets(
    'covered permission page rejects captured settings share and back callbacks',
    (t) async {
      final f = await permission(t);
      final settings = action(t, 'ugoira-open-settings');
      final share = action(t, 'ugoira-permission-share');
      final back = t
          .widget<IconButton>(playerKey('ugoira-permission-back'))
          .onPressed!;
      unawaited(f.router.push('/downloads'));
      await playerPump(t);
      settings();
      share();
      back();
      await playerPump(t);
      expect(find.text('合成下载管理'), findsOneWidget);
      expect(f.media.settings, 0);
      expect(f.media.shares, 0);
      expect(t.takeException(), isNull);
    },
  );
  for (final kind in ['account', 'manager']) {
    testWidgets(
      '$kind invalidation removes permission and ignores late settings result',
      (t) async {
        final f = await permission(t);
        final settings = action(t, 'ugoira-open-settings');
        final share = action(t, 'ugoira-permission-share');
        f.media.settingsGate = Completer<void>();
        f.media.settingsResult = false;
        settings();
        await playerPump(t);
        f.change(kind);
        await playerPump(t);
        expect(playerKey('ugoira-permission-page'), findsNothing);
        f.media.settingsGate!.complete();
        settings();
        share();
        await playerPump(t);
        expect(f.state.settingsFailed, false);
        expect(f.state.savedJobId, isNull);
        expect(f.media.settings, 1);
        expect(f.media.shares, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final viewport in [
    ('narrow', const Size(320, 640)),
    ('short', const Size(640, 390)),
  ]) {
    testWidgets(
      '${viewport.$1} large text confirmation actions remain scrollable and preserve clip',
      (t) async {
        final p = PlayerProcessor()..gate = Completer<void>();
        final f = await mountPlayer(
          t,
          processor: p,
          size: viewport.$2,
          scale: 2,
        );
        await exportPlayer(t);
        await playerTap(t, 'ugoira-cancel');
        await playerTap(t, 'ugoira-continue-export');
        expect(p.last!.isCancelled, false);
        await playerTap(t, 'ugoira-cancel');
        await playerTap(t, 'ugoira-confirm-cancel');
        expect(p.last!.isCancelled, true);
        expect(f.state.clip, isNotNull);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      '${viewport.$1} large text permission actions and return remain reachable',
      (t) async {
        final f = await permission(t, size: viewport.$2, scale: 2);
        await playerTap(t, 'ugoira-open-settings');
        await playerTap(t, 'ugoira-permission-share');
        expect(f.media.settings, 1);
        expect(f.media.shares, 1);
        await playerTap(t, 'ugoira-permission-back');
        await t.pump(const Duration(milliseconds: 500));
        expect(playerKey('ugoira-export-sheet'), findsOneWidget);
        expect(f.processor.exports, 1);
        expect(t.takeException(), isNull);
      },
    );
  }
}

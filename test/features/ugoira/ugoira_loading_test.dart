import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_sheets.dart';

import '../../support/ugoira_player_fakes.dart';

void main() {
  testWidgets('metadata preparation does not invent frame count or progress', (
    t,
  ) async {
    final remote = PlayerRemote()..metadataGate = Completer<void>();
    await mountPlayer(t, remote: remote);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('帧 ·'), findsNothing);
    expect(find.text('读取动图信息'), findsOneWidget);
    await playerTap(t, 'ugoira-cancel');
    expect(remote.last!.isCancelled, true);
    expect(playerKey('ugoira-reload'), findsOneWidget);
    expect(playerKey('ugoira-export'), findsNothing);
  });
  testWidgets(
    'known frames remain observed while unknown total becomes bounded progress',
    (t) async {
      final remote = PlayerRemote()..archiveGate = Completer<void>();
      await mountPlayer(t, remote: remote);
      expect(find.text('3 帧 · 缓存完成后可播放'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      remote.report!(const UgoiraProgress(UgoiraPhase.downloading, 48, 100));
      await t.pump();
      expect(find.text('正在缓存动图 · 48%'), findsOneWidget);
      expect(
        t
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .value,
        .48,
      );
      remote.report!(const UgoiraProgress(UgoiraPhase.downloading, 120, 100));
      await t.pump();
      expect(find.text('正在缓存动图 · 100%'), findsOneWidget);
      expect(playerKey('ugoira-export'), findsNothing);
      remote.archiveGate!.complete();
      await playerPump(t);
      expect(playerKey('ugoira-frame'), findsOneWidget);
      expect(playerKey('ugoira-loading-panel'), findsNothing);
    },
  );
  testWidgets(
    'canceled download rejects late progress and requires explicit reload',
    (t) async {
      final remote = PlayerRemote()..archiveGate = Completer<void>();
      final f = await mountPlayer(t, remote: remote);
      final report = remote.report!;
      await playerTap(t, 'ugoira-cancel');
      report(const UgoiraProgress(UgoiraPhase.downloading, 100, 100));
      remote.archiveGate!.complete();
      await playerPump(t);
      expect(f.state.canceled, true);
      expect(f.state.clip, isNull);
      expect(find.text('加载已取消，可重新加载。'), findsOneWidget);
      expect(playerKey('ugoira-export'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      await playerTap(t, 'ugoira-reload');
      expect(remote.calls, 2);
      expect(f.state.clip, isNotNull);
    },
  );
  testWidgets('repeated reload callback starts only one replacement load', (
    t,
  ) async {
    final remote = PlayerRemote()
      ..failure = const UgoiraFailure(UgoiraFailureKind.network);
    await mountPlayer(t, remote: remote);
    final reload = t
        .widget<UgoiraAction>(playerKey('ugoira-reload'))
        .onPressed!;
    remote.failure = null;
    remote.archiveGate = Completer<void>();
    reload();
    reload();
    await playerPump(t);
    expect(remote.calls, 2);
    expect(playerKey('ugoira-cancel'), findsOneWidget);
    expect(playerKey('ugoira-reload'), findsNothing);
  });
  for (final kind in [
    UgoiraFailureKind.network,
    UgoiraFailureKind.invalidArchive,
    UgoiraFailureKind.authenticationRequired,
    UgoiraFailureKind.permissionDenied,
    UgoiraFailureKind.budget,
  ]) {
    testWidgets(
      '${kind.name} failure keeps its cause and only authentication offers login',
      (t) async {
        final remote = PlayerRemote()..failure = UgoiraFailure(kind);
        final f = await mountPlayer(t, remote: remote);
        expect(find.text('动图暂时无法播放'), findsOneWidget);
        expect(
          find.text('缓存未完成，请检查网络后重试。'),
          kind == UgoiraFailureKind.network ? findsOneWidget : findsNothing,
        );
        expect(
          playerKey('ugoira-loading-login'),
          kind == UgoiraFailureKind.authenticationRequired
              ? findsOneWidget
              : findsNothing,
        );
        expect(playerKey('ugoira-export'), findsNothing);
        expect(f.state.failure!.kind, kind);
        remote.failure = null;
        await playerTap(t, 'ugoira-reload');
        expect(f.state.clip, isNotNull);
        expect(f.state.failure, isNull);
      },
    );
  }
  testWidgets('covered loading page rejects its captured cancel callback', (
    t,
  ) async {
    final remote = PlayerRemote()..archiveGate = Completer<void>();
    final f = await mountPlayer(t, remote: remote);
    final cancel = t.widget<TextButton>(playerKey('ugoira-cancel')).onPressed!;
    unawaited(f.router.push('/downloads'));
    await playerPump(t);
    cancel();
    await playerPump(t);
    expect(find.text('合成下载管理'), findsOneWidget);
    expect(f.state.clip, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('covered failure page rejects reload and login callbacks', (
    t,
  ) async {
    final remote = PlayerRemote()
      ..failure = const UgoiraFailure(UgoiraFailureKind.authenticationRequired);
    final f = await mountPlayer(t, remote: remote);
    final reload = t
        .widget<UgoiraAction>(playerKey('ugoira-reload'))
        .onPressed!;
    final login = t
        .widget<TextButton>(playerKey('ugoira-loading-login'))
        .onPressed!;
    unawaited(f.router.push('/downloads'));
    await playerPump(t);
    reload();
    login();
    await playerPump(t);
    expect(remote.calls, 1);
    expect(find.text('合成下载管理'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  for (final kind in ['account', 'manager']) {
    testWidgets(
      '$kind replacement isolates old loading callbacks and progress',
      (t) async {
        final remote = PlayerRemote()..archiveGate = Completer<void>();
        final f = await mountPlayer(t, remote: remote);
        final oldCancel = t
            .widget<TextButton>(playerKey('ugoira-cancel'))
            .onPressed!;
        final oldReport = remote.report!;
        f.change(kind);
        await playerPump(t);
        oldCancel();
        oldReport(const UgoiraProgress(UgoiraPhase.downloading, 75, 100));
        await t.pump();
        expect(remote.calls, 2);
        expect(f.state.canceled, false);
        expect(f.state.progress!.fraction, isNull);
        remote.archiveGate!.complete();
        await playerPump(t);
        expect(f.state.clip, isNotNull);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'background interruption cancels preparation and returning does not restart',
    (t) async {
      final remote = PlayerRemote()..metadataGate = Completer<void>();
      final f = await mountPlayer(t, remote: remote);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await playerPump(t);
      remote.metadataGate!.complete();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await playerPump(t);
      expect(f.state.canceled, true);
      expect(f.state.clip, isNull);
      expect(remote.calls, 1);
      await playerTap(t, 'ugoira-reload');
      expect(f.state.clip, isNotNull);
    },
  );
  for (final viewport in [
    ('narrow', const Size(320, 640)),
    ('short', const Size(640, 390)),
  ]) {
    testWidgets(
      '${viewport.$1} large text loading cancel and failure retry remain reachable',
      (t) async {
        final remote = PlayerRemote()..archiveGate = Completer<void>();
        final f = await mountPlayer(
          t,
          remote: remote,
          size: viewport.$2,
          scale: 2,
        );
        remote.report!(const UgoiraProgress(UgoiraPhase.downloading, 48, 100));
        await t.pump();
        await playerTap(t, 'ugoira-cancel');
        remote.archiveGate!.complete();
        await playerPump(t);
        await playerTap(t, 'ugoira-reload');
        expect(f.state.clip, isNotNull);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      '${viewport.$1} large text authentication keeps recovery actions reachable',
      (t) async {
        final remote = PlayerRemote()
          ..failure = const UgoiraFailure(
            UgoiraFailureKind.authenticationRequired,
          );
        final f = await mountPlayer(
          t,
          remote: remote,
          size: viewport.$2,
          scale: 2,
        );
        await t.ensureVisible(playerKey('ugoira-loading-login'));
        expect(playerKey('ugoira-loading-login').hitTestable(), findsOneWidget);
        remote.failure = null;
        await playerTap(t, 'ugoira-reload');
        expect(f.state.clip, isNotNull);
        expect(t.takeException(), isNull);
      },
    );
  }
}

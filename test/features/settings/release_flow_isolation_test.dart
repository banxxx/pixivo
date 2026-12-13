import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/presentation/release_update_dialog.dart';

import '../../support/image_loading.dart';
import '../../support/release_flow_harness.dart';

void main() {
  Future<ReleaseFlowHarness> mount(
    WidgetTester t, {
    String page = 'update',
  }) async {
    final h = ReleaseFlowHarness();
    await h.mount(t, page: page);
    return h;
  }

  for (final fail in [false, true]) {
    testWidgets(
      'repository replacement drops old result and preserves new check fail=$fail',
      (t) async {
        final h = await mount(t);
        final old = h.repository..pending = Completer();
        h.check(t)();
        await t.pump();
        h.replaceRepository();
        await t.pumpAndSettle();
        expect(old.signals.single.isCancelled, true);
        expect(h.state.release, isNull);
        h.repository.pending = Completer();
        h.check(t)();
        await t.pump();
        if (fail) {
          old.pending!.completeError(StateError('synthetic stale failure'));
        } else {
          old.pending!.complete(flowRelease(patch: 9));
        }
        await t.pump();
        expect(h.state.busy, true);
        expect(find.byType(ReleaseUpdateDialog), findsNothing);
        h.repository.pending!.complete(flowRelease(patch: 1));
        await t.pumpAndSettle();
        expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
        expect(h.state.release!.tag, 'v0.3.1');
      },
    );
  }
  for (final kind in ['cover', 'background', 'dispose']) {
    testWidgets('check canceled on $kind cannot present late dialog', (
      t,
    ) async {
      final h = await mount(t);
      h.repository.pending = Completer();
      final check = h.check(t);
      check();
      await t.pump();
      if (kind == 'cover') {
        await h.cover(t);
      } else if (kind == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
      } else {
        h.router.go('/settings');
        await t.pumpAndSettle();
      }
      expect(h.repository.signals.single.isCancelled, true);
      h.repository.pending!.complete(flowRelease());
      await t.pumpAndSettle();
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
      if (kind == 'cover') {
        check();
        await t.pump();
        expect(h.repository.signals.length, 1);
        await h.uncover(t);
      } else if (kind == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
      expect(h.repository.signals.length, 1);
    });
  }
  testWidgets(
    'duplicate check and captured old cancel cannot cancel a newer operation',
    (t) async {
      final h = await mount(t);
      h.repository.pending = Completer();
      final check = h.check(t);
      check();
      check();
      await t.pump();
      expect(h.repository.signals.length, 1);
      expect(h.state.busy, true);
      final cancel = t
          .widget<TextButton>(find.widgetWithText(TextButton, '取消检查'))
          .onPressed!;
      cancel();
      await t.pumpAndSettle();
      final old = h.repository.pending!;
      h.repository.pending = Completer();
      h.check(t)();
      await t.pump();
      cancel();
      await t.pump();
      expect(h.state.busy, true);
      expect(h.repository.signals.last.isCancelled, false);
      old.complete(flowRelease(patch: 9));
      h.repository.pending!.complete(flowRelease());
      await t.pumpAndSettle();
      expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
    },
  );
  testWidgets('installed version refresh blocks a stale newer-version prompt', (
    t,
  ) async {
    final h = await mount(t);
    h.repository.pending = Completer();
    h.check(t)();
    await t.pump();
    h.replaceInstalled();
    await t.pumpAndSettle();
    h.repository.pending!.complete(flowRelease());
    await t.pumpAndSettle();
    expect(find.byType(ReleaseUpdateDialog), findsNothing);
    expect(find.textContaining('0.4.0'), findsOneWidget);
  });
  testWidgets('invalidated controller isolates its old completion', (t) async {
    final h = await mount(t);
    final old = h.repository.pending = Completer();
    h.check(t)();
    await t.pump();
    h.container.invalidate(releaseCheckProvider);
    await t.pumpAndSettle();
    old.complete(flowRelease());
    await t.pumpAndSettle();
    expect(h.state.release, isNull);
    expect(find.byType(ReleaseUpdateDialog), findsNothing);
    h.repository.pending = null;
    await h.tap(t, find.widgetWithText(FilledButton, '检查更新'));
    expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
  });
  for (final success in [false, true]) {
    testWidgets(
      'covered dialog launch completes only its originating route success=$success',
      (t) async {
        final h = await mount(t);
        await h.showDialog(t);
        h.launcher.pending = Completer();
        h.confirm(t)();
        await t.pumpAndSettle();
        await h.cover(t);
        h.launcher.pending!.complete(success);
        await t.pumpAndSettle();
        expect(find.text('合成覆盖页'), findsOneWidget);
        await h.uncover(t);
        expect(
          find.byType(ReleaseUpdateDialog),
          success ? findsNothing : findsOneWidget,
        );
        if (!success) expect(find.text('无法打开页面，请重试'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'launch success under full notes keeps notes route and removes original dialog',
    (t) async {
      final h = await mount(t);
      await h.showDialog(t);
      h.launcher.pending = Completer();
      h.confirm(t)();
      await t.pumpAndSettle();
      await h.tap(t, find.byKey(const ValueKey('release-notes-action')));
      h.launcher.pending!.complete(true);
      await t.pumpAndSettle();
      expect(find.textContaining('合成第四项说明'), findsOneWidget);
      await h.tap(t, find.byTooltip('关闭'));
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
    },
  );
  for (final success in [false, true]) {
    testWidgets(
      'launcher replacement ignores old result and leaves new retry active success=$success',
      (t) async {
        final h = await mount(t);
        await h.showDialog(t);
        final old = h.launcher..pending = Completer();
        h.confirm(t)();
        await t.pumpAndSettle();
        h.replaceLauncher();
        await t.pumpAndSettle();
        h.launcher.pending = Completer();
        h.confirm(t)();
        await t.pump();
        old.pending!.complete(success);
        await t.pumpAndSettle();
        expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
        expect(
          t
              .widget<FilledButton>(
                find.byKey(const ValueKey('release-confirm')),
              )
              .onPressed,
          isNull,
        );
        h.launcher.pending!.complete(false);
        await t.pumpAndSettle();
        expect(find.text('无法打开页面，请重试'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'changed dialog release drops prior launch and opens new tag only',
    (t) async {
      final h = await mount(t);
      await h.showDialog(t);
      final old = h.launcher.pending = Completer();
      final confirm = h.confirm(t);
      confirm();
      await t.pump();
      h.dialogRelease.value = flowRelease(patch: 2);
      await t.pumpAndSettle();
      confirm();
      old.complete(true);
      await t.pumpAndSettle();
      expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
      expect(h.launcher.links.length, 1);
      h.launcher.pending = null;
      h.launcher.result = false;
      await h.tap(t, find.byKey(const ValueKey('release-confirm')));
      expect(h.launcher.links.last.path.endsWith('v0.3.2'), true);
    },
  );
  testWidgets('covered notes and dismiss callbacks cannot pop unrelated page', (
    t,
  ) async {
    final h = await mount(t);
    await h.showDialog(t);
    final notes = t
        .widget<InkWell>(find.byKey(const ValueKey('release-notes-action')))
        .onTap!;
    final cancel = t
        .widget<FilledButton>(find.byKey(const ValueKey('release-cancel')))
        .onPressed!;
    final confirm = h.confirm(t);
    await h.cover(t);
    notes();
    cancel();
    confirm();
    await t.pumpAndSettle();
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(h.launcher.links, isEmpty);
    await h.uncover(t);
    await h.tap(t, find.byKey(const ValueKey('release-notes-action')));
    final close = t
        .widget<IconButton>(
          find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '关闭'),
        )
        .onPressed!;
    await h.cover(t);
    close();
    await t.pumpAndSettle();
    expect(find.text('合成覆盖页'), findsOneWidget);
  });
  for (final action in ['cover', 'replace']) {
    testWidgets('about project link late failure is isolated after $action', (
      t,
    ) async {
      final h = await mount(t, page: 'about');
      final old = h.launcher..pending = Completer();
      await h.tap(t, find.text('项目主页'));
      expect(old.links.length, 1);
      if (action == 'cover') {
        await h.cover(t);
      } else {
        h.replaceLauncher();
        await t.pump();
      }
      old.pending!.complete(false);
      await t.pumpAndSettle();
      expect(find.text('无法打开页面，请重试'), findsNothing);
    });
  }
  testWidgets('about opens update page without an automatic request', (
    t,
  ) async {
    final h = await mount(t, page: 'about');
    await h.tap(t, find.text('检查更新'));
    expect(h.repository.signals, isEmpty);
    await h.tap(t, find.widgetWithText(FilledButton, '检查更新'));
    expect(h.repository.signals.length, 1);
    expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
    await h.tap(t, find.byKey(const ValueKey('release-cancel')));
    await t.binding.handlePopRoute();
    await settleImageWidgets(t);
    expect(find.text('关于 Pixivo'), findsOneWidget);
  });
}

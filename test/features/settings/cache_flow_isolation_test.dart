import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/settings/application/cache_cleanup_controller.dart';
import 'package:pixivo/features/settings/presentation/cache_cleanup_dialog.dart';
import 'package:pixivo/shared/widgets/app_button.dart';

import '../../support/cache_flow_harness.dart';
import '../../support/image_loading.dart';

void main() {
  Future<CacheFlowHarness> mount(
    WidgetTester t, {
    bool metadata = false,
    bool storage = false,
  }) async {
    final h = CacheFlowHarness();
    await h.mount(t, metadata: metadata, storagePage: storage);
    return h;
  }

  testWidgets(
    'cache replacement during history keeps completed stage and expires result',
    (t) async {
      final h = await mount(t);
      h.history.gate = Completer();
      final old = h.cache;
      await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
      h.confirm(t)();
      await t.pump();
      expect(h.history.clears, 1);
      expect(h.state.cacheDone, true);
      h.replaceCache();
      await t.pump();
      h.history.gate!.complete();
      await t.pumpAndSettle();
      expect(h.state.error, CacheCleanupError.expired);
      expect(h.state.cacheDone, true);
      expect(old.clears, 1);
      expect(h.cache.clears, 0);
    },
  );

  for (final fail in [false, true]) {
    testWidgets(
      'own cache reset preserves staged cleanup and explicit retry fail=$fail',
      (t) async {
        final h = await mount(t);
        final old = h.cache..fail = fail;
        await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
        await h.tap(t, find.byKey(const ValueKey('cache-confirm')));
        expect(old.clears, 1);
        expect(h.state.error, fail ? CacheCleanupError.cache : null);
        if (fail) {
          expect(h.history.clears, 0);
          await h.tap(t, find.byKey(const ValueKey('cache-confirm')));
        }
        expect(
          h.state.error,
          isNull,
          reason:
              'history=${h.history.clears}, nextCache=${h.cache.clears}, busy=${h.state.busy}',
        );
        expect(h.state.complete, true);
        expect(h.history.clears, 1);
      },
    );
    testWidgets(
      'external cache replacement expires old completion fail=$fail',
      (t) async {
        final h = await mount(t);
        final old = h.cache
          ..gate = Completer()
          ..fail = fail;
        await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
        h.confirm(t)();
        await t.pump();
        h.replaceCache();
        await t.pump();
        old.gate!.complete();
        await t.pumpAndSettle();
        expect(h.state.error, CacheCleanupError.expired);
        expect(h.history.clears, 0);
        expect(h.cache.clears, 0);
      },
    );
    testWidgets(
      'invalidated cache controller cannot overwrite a new check fail=$fail',
      (t) async {
        final h = await mount(t);
        final old = h.cache
          ..gate = Completer()
          ..fail = fail;
        h.confirm(t)();
        await t.pump();
        h.replaceCache();
        h.container.invalidate(cacheCleanupProvider);
        await t.pumpAndSettle();
        h.cache.gate = Completer();
        h.confirm(t)();
        await t.pump();
        old.gate!.complete();
        await t.pump();
        expect(h.state.busy, true);
        h.cache.gate!.complete();
        await t.pumpAndSettle();
        expect(h.state.complete, true);
      },
    );
  }
  testWidgets(
    'history-only retry preserves cleared cache and repository replacement expires it',
    (t) async {
      final h = await mount(t);
      final old = h.cache;
      h.history.fail = true;
      await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
      await h.tap(t, find.byKey(const ValueKey('cache-confirm')));
      expect(h.state.cacheDone, true);
      expect(h.state.error, CacheCleanupError.history);
      final retry = h.confirm(t);
      h.replaceHistory();
      await t.pumpAndSettle();
      retry();
      await t.pump();
      expect(h.state.error, CacheCleanupError.expired);
      expect(old.clears, 1);
      expect(h.cache.clears, 0);
      expect(h.history.clears, 0);
    },
  );
  testWidgets(
    'history rebuild during cache wait never clears the new history',
    (t) async {
      final h = await mount(t);
      final old = h.cache..gate = Completer();
      await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
      h.confirm(t)();
      await t.pump();
      h.container.invalidate(historyControllerProvider);
      await t.pump();
      old.gate!.complete();
      await t.pumpAndSettle();
      expect(h.state.error, CacheCleanupError.expired);
      expect(h.history.clears, 0);
    },
  );
  testWidgets(
    'covered cache callbacks cannot toggle clear or close another route',
    (t) async {
      final h = await mount(t);
      final confirm = h.confirm(t);
      final cancel = t
          .widget<FilledButton>(find.byKey(const ValueKey('cache-cancel')))
          .onPressed!;
      final toggle = t
          .widget<InkWell>(find.byKey(const ValueKey('cache-history-option')))
          .onTap!;
      await h.cover(t);
      confirm();
      cancel();
      toggle();
      await t.pump();
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(h.cache.clears, 0);
      expect(h.state.includeHistory, false);
      await h.uncover(t);
      await h.tap(t, find.byKey(const ValueKey('cache-history-option')));
      confirm();
      cancel();
      await t.pump();
      expect(find.byType(CacheCleanupDialog), findsOneWidget);
      expect(h.cache.clears, 0);
    },
  );
  testWidgets('covered cleanup completion stays in its dialog', (t) async {
    final h = await mount(t);
    final old = h.cache..gate = Completer();
    h.confirm(t)();
    await t.pump();
    await h.cover(t);
    old.gate!.complete();
    await t.pumpAndSettle();
    expect(find.text('合成覆盖页'), findsOneWidget);
    await h.uncover(t);
    expect(h.state.complete, true);
    expect(find.text('图片缓存已清除'), findsOneWidget);
  });
  for (final change in ['repository', 'controller', 'background']) {
    testWidgets('metadata confirmation rejects stale callback after $change', (
      t,
    ) async {
      final h = await mount(t, metadata: true);
      final row = t
          .widget<ListTile>(find.byKey(const ValueKey('clear-snapshots')))
          .onTap!;
      row();
      row();
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      final confirm = t
          .widget<AppButton>(find.byKey(const ValueKey('snapshot-confirm')))
          .onPressed!;
      if (change == 'repository') {
        h.replaceHistory();
      } else if (change == 'controller') {
        h.container.invalidate(historyControllerProvider);
      } else {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      }
      await t.pumpAndSettle();
      confirm();
      await t.pump();
      expect(h.history.snapshotClears, 0);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  }
  testWidgets('covered metadata confirmation cannot pop or dispatch', (
    t,
  ) async {
    final h = await mount(t, metadata: true);
    await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
    final confirm = t
        .widget<AppButton>(find.byKey(const ValueKey('snapshot-confirm')))
        .onPressed!;
    final cancel = t
        .widget<AppButton>(find.widgetWithText(AppButton, '取消'))
        .onPressed!;
    await h.cover(t);
    confirm();
    cancel();
    await t.pump();
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(h.history.snapshotClears, 0);
  });
  for (final fail in [false, true]) {
    testWidgets(
      'metadata old completion cannot release new operation fail=$fail',
      (t) async {
        final h = await mount(t, metadata: true);
        final old = h.history
          ..snapshotGate = Completer()
          ..snapshotFail = fail;
        await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
        await h.tap(t, find.byKey(const ValueKey('snapshot-confirm')));
        h.replaceHistory();
        await t.pumpAndSettle();
        h.history.snapshotGate = Completer();
        await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
        await h.tap(t, find.byKey(const ValueKey('snapshot-confirm')));
        old.snapshotGate!.complete();
        await t.pump();
        expect(
          t
              .widget<ListTile>(find.byKey(const ValueKey('clear-snapshots')))
              .onTap,
          isNull,
        );
        h.history.snapshotGate!.complete();
        await settleImageWidgets(t);
        expect(h.history.snapshotClears, 1);
        expect(
          t
              .widget<ListTile>(find.byKey(const ValueKey('clear-snapshots')))
              .onTap,
          isNotNull,
        );
      },
    );
  }
  testWidgets(
    'metadata failure retries explicitly and old entry callback cannot repeat success',
    (t) async {
      final h = await mount(t, metadata: true);
      h.history.snapshotFail = true;
      final row = t
          .widget<ListTile>(find.byKey(const ValueKey('clear-snapshots')))
          .onTap!;
      row();
      await t.pumpAndSettle();
      await h.tap(t, find.byKey(const ValueKey('snapshot-confirm')));
      expect(h.history.snapshotClears, 1);
      h.history.snapshotFail = false;
      await h.tap(t, find.byKey(const ValueKey('clear-snapshots')));
      await h.tap(t, find.byKey(const ValueKey('snapshot-confirm')));
      row();
      await t.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(h.history.snapshotClears, 2);
      expect(h.history.browsing, hasLength(1));
      expect(h.history.searches, hasLength(1));
    },
  );
  testWidgets('storage cache entry opens once and preserves scroll on return', (
    t,
  ) async {
    final h = await mount(t, storage: true);
    final row = find.byKey(const ValueKey('storage-cache'));
    await t.ensureVisible(row);
    await settleImageWidgets(t);
    final before = t.getTopLeft(row);
    final ink = find.descendant(of: row, matching: find.byType(InkWell)).first;
    final open = t.widget<InkWell>(ink).onTap!;
    open();
    open();
    await t.pumpAndSettle();
    expect(find.byType(CacheCleanupDialog), findsOneWidget);
    await h.cover(t);
    open();
    await t.pump();
    expect(find.text('合成覆盖页'), findsOneWidget);
    await h.uncover(t);
    await h.tap(t, find.byKey(const ValueKey('cache-cancel')));
    expect(t.getTopLeft(row), before);
  });
}

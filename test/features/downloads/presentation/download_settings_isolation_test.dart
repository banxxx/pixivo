import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_settings_page.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../../support/download_settings_harness.dart';
import '../../../support/image_loading.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  for (final sheet in [true, false]) {
    final surface = sheet ? 'sheet' : 'page';
    testWidgets(
      '$surface failed field retries latest values and stale retry is inert',
      (t) async {
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet);
        h.store.failWrite = true;
        h.wifi(t)(true);
        await h.pump(t);
        expect(h.manager.state.preferences.wifiOnly, isFalse);
        expect(h.key('downloads-settings-error'), findsOneWidget);
        final oldRetry = h.retry(t);
        h.store.failWrite = false;
        await h.manager.setPreferences(
          h.manager.state.preferences.copyWith(quality: DownloadQuality.medium),
        );
        await h.pump(t);
        h.retry(t)();
        await h.pump(t);
        expect(h.manager.state.preferences.wifiOnly, isTrue);
        expect(h.manager.state.preferences.quality, DownloadQuality.medium);
        final writes = h.store.writes;
        oldRetry();
        await h.pump(t);
        expect(h.store.writes, writes);
        expect(h.key('downloads-settings-error'), findsNothing);
      },
    );

    testWidgets(
      '$surface captured changes and close expire after new operation',
      (t) async {
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet);
        final wifi = h.wifi(t),
            concurrent = h.concurrency(t),
            close = h.close(t);
        h.store.writeGate = Completer<void>();
        wifi(true);
        wifi(false);
        concurrent(4);
        close();
        await h.pump(t);
        expect(h.store.writes, 1);
        expect(find.byType(DownloadSettingsContent), findsOneWidget);
        expect(
          t.widget<AppSwitch>(h.key('downloads-wifi-only')).onChanged,
          isNull,
        );
        h.store.writeGate!.complete();
        await h.pump(t);
        close();
        concurrent(4);
        await h.pump(t);
        expect(h.store.writes, 1);
        expect(h.manager.state.preferences.maxConcurrent, 2);
        expect(find.byType(DownloadSettingsContent), findsOneWidget);
      },
    );

    for (final event in [
      'cover',
      'background',
      'controller',
      'account',
      'manager',
    ]) {
      testWidgets(
        '$surface late failed save after $event has no retry or error leak',
        (t) async {
          final h = DownloadSettingsHarness();
          await h.start(t, sheet: sheet);
          final oldChange = h.concurrency(t), oldClose = h.close(t);
          h.store.failWrite = true;
          h.store.writeGate = Completer<void>();
          h.wifi(t)(true);
          await h.pump(t);
          switch (event) {
            case 'cover':
              await h.cover(t);
            case 'background':
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.paused,
              );
              await h.pump(t);
              t.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.resumed,
              );
              await h.pump(t);
            case 'controller':
              h.container.invalidate(downloadControllerProvider);
              await h.pump(t);
            case 'account':
              h.container.read(viewerScopeProvider.notifier).change();
              await h.pump(t);
            case 'manager':
              await h.replace(t);
          }
          oldChange(4);
          oldClose();
          h.store.writeGate!.complete();
          await h.pump(t);
          if (event == 'cover') {
            expect(find.text('合成设置覆盖页'), findsOneWidget);
            await h.uncover(t);
          }
          if (sheet) {
            expect(find.byType(DownloadSettingsContent), findsNothing);
            await h.open(t);
          }
          expect(find.byType(DownloadSettingsContent), findsOneWidget);
          expect(h.key('downloads-settings-retry'), findsNothing);
          expect(h.key('downloads-settings-error'), findsNothing);
          expect(h.store.writes, 1);
          expect(h.manager.state.preferences.wifiOnly, isFalse);
          expect(h.currentManager.state.preferences.maxConcurrent, 2);
          expect(t.takeException(), isNull);
        },
      );
    }

    testWidgets('$surface old completion cannot release replacement save', (
      t,
    ) async {
      final h = DownloadSettingsHarness();
      await h.start(t, sheet: sheet);
      h.store.writeGate = Completer<void>();
      h.wifi(t)(true);
      await h.pump(t);
      final next = await h.replace(t);
      if (sheet) await h.open(t);
      next.store.writeGate = Completer<void>();
      h.concurrency(t)(4);
      await h.pump(t);
      h.store.writeGate!.complete();
      await h.pump(t);
      expect(
        t.widget<AppSwitch>(h.key('downloads-wifi-only')).onChanged,
        isNull,
      );
      expect(
        find.descendant(
          of: find.byType(DownloadSettingsContent),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(h.key('downloads-settings-retry'), findsNothing);
      next.store.writeGate!.complete();
      await h.pump(t);
      expect(next.manager.state.preferences.maxConcurrent, 4);
      expect(next.manager.state.preferences.wifiOnly, isFalse);
      expect(
        t.widget<AppSwitch>(h.key('downloads-wifi-only')).onChanged,
        isNotNull,
      );
    });

    testWidgets(
      '$surface close during save returns once and old completion stays local',
      (t) async {
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet);
        h.store.failWrite = true;
        h.store.writeGate = Completer<void>();
        h.wifi(t)(true);
        await h.pump(t);
        final close = h.close(t);
        close();
        close();
        await h.pump(t);
        expect(find.byType(DownloadSettingsContent), findsNothing);
        await h.open(t);
        h.store.writeGate!.complete();
        await h.pump(t);
        close();
        await h.pump(t);
        expect(find.byType(DownloadSettingsContent), findsOneWidget);
        expect(h.key('downloads-settings-retry'), findsNothing);
        expect(h.key('downloads-settings-error'), findsNothing);
        expect(h.store.writes, 1);
      },
    );

    testWidgets('$surface stale retry and close cannot act on covering route', (
      t,
    ) async {
      final h = DownloadSettingsHarness();
      await h.start(t, sheet: sheet);
      h.store.failWrite = true;
      h.wifi(t)(true);
      await h.pump(t);
      final retry = h.retry(t), close = h.close(t);
      await h.cover(t);
      retry();
      close();
      await h.pump(t);
      expect(find.text('合成设置覆盖页'), findsOneWidget);
      await h.uncover(t);
      if (sheet) await h.open(t);
      retry();
      close();
      await h.pump(t);
      expect(find.byType(DownloadSettingsContent), findsOneWidget);
      expect(h.store.writes, 1);
      expect(h.key('downloads-settings-retry'), findsNothing);
    });

    testWidgets(
      '$surface system back during pending success has no late navigation',
      (t) async {
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet);
        h.store.writeGate = Completer<void>();
        h.concurrency(t)(3);
        await h.pump(t);
        await h.navigator.maybePop();
        await h.pump(t);
        expect(find.byType(DownloadSettingsContent), findsNothing);
        h.store.writeGate!.complete();
        await h.pump(t);
        expect(h.store.preferences.maxConcurrent, 3);
        expect(find.byType(DownloadSettingsContent), findsNothing);
        await h.open(t);
        expect(
          t
              .widget<AppSegmentedControl<int>>(h.key('downloads-concurrent'))
              .value,
          3,
        );
        expect(h.key('downloads-settings-error'), findsNothing);
      },
    );
  }

  testWidgets(
    'rapid settings entry opens one sheet and allows explicit reopen',
    (t) async {
      final h = DownloadSettingsHarness();
      await h.start(t);
      h.close(t)();
      await h.pump(t);
      final context = t.element(find.byType(DownloadsPage));
      unawaited(showDownloadSettings(context));
      unawaited(showDownloadSettings(context));
      await settleImageWidgets(t);
      expect(find.byType(DownloadSettingsContent), findsOneWidget);
      h.close(t)();
      await h.pump(t);
      expect(find.byType(DownloadSettingsContent), findsNothing);
      await h.open(t);
      expect(find.byType(DownloadSettingsContent), findsOneWidget);
    },
  );

  for (final mode in ['barrier', 'drag']) {
    testWidgets(
      '$mode dismissal during save cannot leak into reopened settings',
      (t) async {
        final h = DownloadSettingsHarness();
        await h.start(t);
        h.store.failWrite = true;
        h.store.writeGate = Completer<void>();
        h.wifi(t)(true);
        await h.pump(t);
        if (mode == 'barrier') {
          await t.tapAt(const Offset(12, 120));
        } else {
          await t.flingFrom(
            t.getTopLeft(h.key('downloads-settings-sheet')) +
                const Offset(180, 20),
            const Offset(0, 500),
            1000,
          );
        }
        await h.pump(t);
        expect(find.byType(DownloadSettingsContent), findsNothing);
        await h.open(t);
        h.store.writeGate!.complete();
        await h.pump(t);
        expect(h.key('downloads-settings-error'), findsNothing);
        expect(h.key('downloads-settings-retry'), findsNothing);
      },
    );
  }
}

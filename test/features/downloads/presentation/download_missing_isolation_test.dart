import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../../support/download_missing_harness.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  for (final action in ['cancel', 'remove', 'retry', 'available']) {
    testWidgets('missing $action cannot close a covering route', (t) async {
      final h = DownloadMissingHarness();
      await h.start(t, partial: action == 'available');
      await h.missing(t);
      final old = h.action(t, action);
      await h.cover(t);
      old();
      await h.settle(t);
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(h.key('download-missing-dialog'), findsNothing);
      await h.uncover(t);
      expect(h.key('download-missing-dialog'), findsNothing);
      expect(h.store.jobs, contains('a'));
      expect(h.store.removals, isEmpty);
      expect(h.transport.started, isEmpty);
      expect(h.files.attempts, isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('missing $action stays expired after background and resume', (
      t,
    ) async {
      final h = DownloadMissingHarness();
      await h.start(t, partial: action == 'available');
      await h.missing(t);
      final old = h.action(t, action);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      old();
      await h.settle(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(t);
      await h.missing(t, id: 'b');
      old();
      await h.settle(t);
      expect(h.key('download-missing-dialog'), findsOneWidget);
      expect(h.store.jobs, contains('a'));
      expect(h.store.removals, isEmpty);
      expect(h.transport.started, isEmpty);
      expect(t.takeException(), isNull);
    });

    testWidgets('missing $action ignores a replacement manager', (t) async {
      final h = DownloadMissingHarness();
      await h.start(t, partial: action == 'available');
      await h.missing(t);
      final old = h.action(t, action);
      final replacement = await h.replace(t);
      await h.cover(t);
      old();
      await h.settle(t);
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(replacement.store.jobs, contains('a'));
      expect(h.store.removals, isEmpty);
      expect(replacement.transport.started, isEmpty);
      expect(t.takeException(), isNull);
    });
  }

  for (final invalidate in ['account', 'controller']) {
    testWidgets('missing callbacks expire on $invalidate generation', (
      t,
    ) async {
      final h = DownloadMissingHarness();
      await h.start(t);
      await h.missing(t);
      final old = h.action(t, 'remove');
      if (invalidate == 'account') {
        h.container.read(viewerScopeProvider.notifier).change();
      } else {
        h.container.invalidate(downloadControllerProvider);
      }
      old();
      await h.settle(t);
      expect(h.key('download-missing-dialog'), findsNothing);
      expect(h.store.removals, isEmpty);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('missing remove is consumed once and cannot pop the next route', (
    t,
  ) async {
    final h = DownloadMissingHarness();
    await h.start(t);
    await h.missing(t);
    final accept = h.action(t, 'remove');
    accept();
    accept();
    await h.settle(t);
    expect(h.store.removals, ['a']);
    expect(h.store.jobs, isNot(contains('a')));
    await h.cover(t);
    accept();
    await h.settle(t);
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(h.files.attempts, isEmpty);
    expect(h.files.deleted, isEmpty);
    expect(h.transport.started, isEmpty);
  });

  for (final action in ['remove', 'retry']) {
    testWidgets('missing $action rejects changed task before stream repaint', (
      t,
    ) async {
      final h = DownloadMissingHarness();
      await h.start(t, gif: action == 'retry');
      await h.missing(t);
      final old = h.action(t, action);
      await h.manager.cancel('a');
      old();
      await h.settle(t);
      expect(h.key('download-missing-dialog'), findsNothing);
      expect(find.text('synthetic GIF'), findsNothing);
      expect(h.store.removals, isEmpty);
      expect(h.transport.started, isEmpty);
      expect(
        h.store.jobs['a']!.pages.single.status,
        DownloadPageStatus.canceled,
      );
    });
  }

  testWidgets('missing available rejects files lost after preflight', (
    t,
  ) async {
    final h = DownloadMissingHarness();
    await h.start(t, partial: true, offline: true);
    await h.missing(t);
    final old = h.action(t, 'available');
    h.files.missingPaths.addAll(
      h.manager.state.jobs
          .firstWhere((j) => j.id == 'a')
          .pages
          .map((p) => p.relativePath)
          .whereType<String>(),
    );
    await h.manager.refresh();
    old();
    await h.settle(t);
    expect(find.text('synthetic offline a'), findsNothing);
    expect(h.key('download-missing-dialog'), findsNothing);
    expect(h.transport.started, isEmpty);
    expect(h.store.removals, isEmpty);
  });

  testWidgets('missing partial offline opens available pages without network', (
    t,
  ) async {
    final h = DownloadMissingHarness();
    await h.start(t, partial: true, offline: true);
    await h.missing(t);
    expect(h.key('download-missing-retry'), findsNothing);
    expect(h.key('download-missing-remove'), findsNothing);
    await h.tap(t, 'download-missing-available');
    expect(find.text('synthetic offline a'), findsOneWidget);
    expect(h.router.state.uri.queryParameters['offline'], 'true');
    expect(h.cache.requests, isEmpty);
    expect(h.transport.started, isEmpty);
    expect(h.files.deleted, isEmpty);
  });

  testWidgets('missing offline GIF only removes its record with no exporter', (
    t,
  ) async {
    final h = DownloadMissingHarness();
    await h.start(t, offline: true, gif: true);
    await h.missing(t);
    expect(h.key('download-missing-retry'), findsNothing);
    await h.tap(t, 'download-missing-remove');
    expect(h.store.removals, ['a']);
    expect(find.text('synthetic GIF'), findsNothing);
    expect(h.transport.started, isEmpty);
    expect(h.files.deleted, isEmpty);
  });

  testWidgets(
    'missing late preflight cannot open a covering page or new dialog',
    (t) async {
      final h = DownloadMissingHarness();
      await h.start(t, offline: true);
      final gate = h.files.openGate = Completer<void>();
      await h.tap(t, 'download-open-a');
      await h.cover(t);
      await h.uncover(t);
      h.files.openGate = null;
      gate.complete();
      await h.settle(t);
      expect(find.text('synthetic offline a'), findsNothing);
      await h.missing(t, id: 'b');
      expect(h.key('download-missing-dialog'), findsOneWidget);
      expect(h.transport.started, isEmpty);
    },
  );

  for (final action in ['remove', 'retry']) {
    testWidgets('missing late $action result leaves a newer dialog intact', (
      t,
    ) async {
      final h = DownloadMissingHarness();
      await h.start(t);
      await h.missing(t);
      final gate = Completer<void>();
      if (action == 'remove') {
        h.store.recordGate = gate;
        h.store.failRecordDeletes.add('a');
      } else {
        h.transport.startGate = gate;
      }
      await h.tap(t, 'download-missing-$action');
      final other = await h.replace(t);
      other.files.missingPaths.add(
        other.store.jobs['a']!.pages.single.relativePath!,
      );
      await h.tap(t, 'download-open-a');
      expect(h.key('download-missing-dialog'), findsOneWidget);
      gate.complete();
      await h.settle(t);
      expect(h.key('download-missing-dialog'), findsOneWidget);
      expect(other.store.jobs, contains('a'));
      expect(other.transport.started, isEmpty);
      expect(t.takeException(), isNull);
    });
  }
}

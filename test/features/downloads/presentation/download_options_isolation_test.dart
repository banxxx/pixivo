import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../../support/download_options_isolation_harness.dart';
import '../../../support/download_options_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  for (final mode in ['back', 'barrier', 'drag']) {
    testWidgets(
      'options $mode dismissal keeps old callbacks out of reopened draft',
      (t) async {
        final h = DownloadOptionsIsolationHarness();
        await h.start(t);
        await h.open(t);
        final old = h.submit(t);
        switch (mode) {
          case 'back':
            h.navigator.pop();
          case 'barrier':
            await t.tapAt(const Offset(5, 100));
          case 'drag':
            await t.drag(h.key('download-options-sheet'), const Offset(0, 700));
        }
        await h.settle(t);
        expect(h.key('download-options-sheet'), findsNothing);
        await h.open(t);
        old();
        await h.settle(t);
        expect(h.key('download-options-sheet'), findsOneWidget);
        expect(h.store.jobs, isEmpty);
      },
    );
  }
  testWidgets('late successful save cannot publish on a covering route', (
    t,
  ) async {
    final h = DownloadOptionsIsolationHarness();
    await h.start(t, count: 1);
    final gate = h.store.gate = Completer<void>();
    h.entry(t)();
    await h.settle(t);
    await h.cover(t);
    gate.complete();
    await h.settle(t);
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(h.manager.state.jobs, hasLength(1));
    expect(h.transport.started, hasLength(1));
  });
  testWidgets('old save completion cannot unlock a replacement pending save', (
    t,
  ) async {
    final h = DownloadOptionsIsolationHarness();
    await h.start(t, count: 1);
    final first = h.store.gate = Completer<void>();
    h.entry(t)();
    await h.settle(t);
    final other = DownloadOptionsIsolationHarness();
    await other.manager.initialize();
    h.extraManagers.add(other.manager);
    h.currentManager = other.manager;
    h.container.invalidate(downloadManagerProvider);
    await h.settle(t);
    final second = other.store.gate = Completer<void>();
    addTearDown(() {
      if (!second.isCompleted) second.complete();
    });
    h.entry(t)();
    await h.settle(t);
    first.complete();
    await h.settle(t);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    second.complete();
    await h.settle(t);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(other.manager.state.jobs, hasLength(1));
  });
  for (final event in [
    'cover',
    'background',
    'account',
    'controller',
    'manager',
    'detail',
    'page',
  ]) {
    testWidgets(
      'options callbacks expire after $event without affecting new sheet',
      (t) async {
        final h = DownloadOptionsIsolationHarness();
        await h.start(t);
        await h.open(t);
        await h.choice(t, '自定义');
        final submit = h.submit(t);
        final cancel = t
            .widget<TextButton>(h.key('download-options-cancel'))
            .onPressed!;
        final close = t
            .widget<IconButton>(h.key('download-options-close'))
            .onPressed!;
        final choice = t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'WebP'))
            .onSelected!;
        final input = t
            .widget<TextField>(h.key('download-from-page'))
            .onChanged!;
        switch (event) {
          case 'cover':
            await h.cover(t);
          case 'background':
            t.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.inactive,
            );
            await h.settle(t);
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await h.settle(t);
          case 'account':
            h.container.read(viewerScopeProvider.notifier).change();
            await h.settle(t);
          case 'controller':
            h.container.invalidate(downloadControllerProvider);
            await h.settle(t);
          case 'manager':
            await h.replace(t);
          case 'detail':
            h.detail.value = optionsDetail(count: 1);
            await h.settle(t);
          case 'page':
            h.page.value = 1;
            await h.settle(t);
        }
        submit();
        cancel();
        close();
        choice(true);
        input('4');
        await h.settle(t);
        expect(h.key('download-options-sheet'), findsNothing);
        if (event == 'cover') {
          expect(find.text('合成覆盖页'), findsOneWidget);
          await h.uncover(t);
        }
        await h.open(t);
        submit();
        cancel();
        close();
        choice(true);
        input('4');
        await h.settle(t);
        expect(h.key('download-options-sheet'), findsOneWidget);
        expect(
          t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'JPG')).selected,
          isTrue,
        );
        expect(h.store.jobs, isEmpty);
        expect(h.transport.started, isEmpty);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('options old submit and choice cannot replace an edited range', (
    t,
  ) async {
    final h = DownloadOptionsIsolationHarness();
    await h.start(t, count: 240);
    await h.open(t);
    final old = h.submit(t);
    final oldChoice = t
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'PNG'))
        .onSelected!;
    await h.choice(t, '自定义');
    await t.enterText(h.key('download-from-page'), '20');
    await t.enterText(h.key('download-to-page'), '10');
    await h.settle(t);
    old();
    oldChoice(true);
    await h.settle(t);
    expect(h.key('download-options-sheet'), findsOneWidget);
    expect(
      t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'JPG')).selected,
      isTrue,
    );
    expect(t.widget<FilledButton>(h.key('download-confirm')).onPressed, isNull);
    await t.enterText(h.key('download-from-page'), '2');
    await h.settle(t);
    await h.choice(t, '全部');
    await h.choice(t, '自定义');
    expect(
      t.widget<TextField>(h.key('download-from-page')).controller!.text,
      '2',
    );
    await h.choice(t, 'WebP');
    await h.tap(t, 'download-confirm');
    expect(h.manager.state.jobs.single.format, DownloadFormat.webp);
    expect(
      h.manager.state.jobs.single.pages.map((p) => p.index),
      List.generate(9, (i) => i + 1),
    );
  });
  testWidgets(
    'options repeated submit enqueues once and cannot close a new page',
    (t) async {
      final h = DownloadOptionsIsolationHarness();
      await h.start(t, count: 1);
      await h.open(t);
      final submit = h.submit(t);
      submit();
      submit();
      await h.settle(t);
      expect(h.manager.state.jobs, hasLength(1));
      expect(h.transport.started, hasLength(1));
      await h.cover(t);
      submit();
      await h.settle(t);
      expect(find.text('合成覆盖页'), findsOneWidget);
    },
  );
  for (final style in ['icon', 'detail', 'viewer']) {
    testWidgets('$style stale entry cannot act after cover and return', (
      t,
    ) async {
      final h = DownloadOptionsIsolationHarness();
      await h.start(t, variant: style, original: false);
      final save = h.entry(t), choose = h.entry(t, options: true);
      await h.cover(t);
      await h.uncover(t);
      save();
      choose();
      await h.settle(t);
      expect(h.key('download-options-sheet'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      await h.open(t);
      expect(h.store.jobs, isEmpty);
      expect(t.takeException(), isNull);
    });
  }
  for (final event in [
    'cover',
    'background',
    'controller',
    'manager',
    'detail',
    'page',
  ]) {
    testWidgets(
      'late save after $event cannot publish feedback or release new choices',
      (t) async {
        final h = DownloadOptionsIsolationHarness();
        await h.start(t, count: 2);
        final gate = h.store.gate = Completer<void>();
        h.store.failSaves = true;
        h.entry(t)();
        await h.settle(t);
        switch (event) {
          case 'cover':
            await h.cover(t);
            await h.uncover(t);
          case 'background':
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await t.pump();
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await h.settle(t);
          case 'controller':
            h.container.invalidate(downloadControllerProvider);
            await h.settle(t);
          case 'manager':
            await h.replace(t);
            await h.open(t);
          case 'detail':
            h.detail.value = optionsDetail(count: 1);
            await h.settle(t);
          case 'page':
            h.page.value = 1;
            await h.settle(t);
        }
        gate.complete();
        await h.settle(t);
        expect(find.byType(SnackBar), findsNothing);
        if (event == 'manager') {
          expect(h.key('download-options-sheet'), findsOneWidget);
        } else {
          await h.open(t);
        }
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final event in ['cover', 'background', 'new-choice', 'detail']) {
    testWidgets('save feedback navigation expires after $event', (t) async {
      final h = DownloadOptionsIsolationHarness();
      await h.start(t, count: 1);
      h.entry(t)();
      await h.settle(t);
      final old = t
          .widget<SnackBarAction>(find.byType(SnackBarAction))
          .onPressed;
      switch (event) {
        case 'cover':
          await h.cover(t);
        case 'background':
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pump();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await h.settle(t);
        case 'new-choice':
          await h.open(t);
        case 'detail':
          h.detail.value = optionsDetail(count: 2);
          await h.settle(t);
      }
      old();
      await h.settle(t);
      expect(h.router.state.uri.path, '/fixture');
      expect(find.byType(SnackBar), findsNothing);
      if (event == 'cover') expect(find.text('合成覆盖页'), findsOneWidget);
      if (event == 'new-choice') {
        expect(h.key('download-options-sheet'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('save feedback opens download management once while current', (
    t,
  ) async {
    final h = DownloadOptionsIsolationHarness();
    await h.start(t, count: 1);
    h.entry(t)();
    await h.settle(t);
    final open = t
        .widget<SnackBarAction>(find.byType(SnackBarAction))
        .onPressed;
    open();
    open();
    await h.settle(t);
    expect(h.router.state.uri.path, '/downloads');
    expect(h.manager.state.jobs, hasLength(1));
    expect(t.takeException(), isNull);
  });
  testWidgets('current failed save stays retryable and reopens choices', (
    t,
  ) async {
    final h = DownloadOptionsIsolationHarness();
    await h.start(t, count: 1);
    h.store.failSaves = true;
    h.entry(t)();
    await h.settle(t);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(SnackBarAction), findsNothing);
    h.store.failSaves = false;
    await h.open(t);
    await h.choice(t, 'PNG');
    await h.tap(t, 'download-confirm');
    expect(h.manager.state.jobs.single.format, DownloadFormat.png);
    expect(h.transport.started, hasLength(1));
  });
}

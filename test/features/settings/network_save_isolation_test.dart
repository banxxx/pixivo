import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_notice.dart';

import '../../support/network_save_harness.dart';

void main() {
  for (final field in ['quality', 'preload', 'autoplay']) {
    testWidgets(
      'failed $field restores confirmed value and retries only its field',
      (tester) async {
        final h = NetworkSaveHarness();
        await h.mount(tester);
        h.repo.failWrite = true;
        switch (field) {
          case 'quality':
            h.quality(tester).onChanged!(ListImageQuality.large);
          case 'preload':
            h.preload(tester).onChanged!(true);
          case 'autoplay':
            h.autoplay(tester).onChanged!(AnimationAutoplay.always);
        }
        await tester.pumpAndSettle();
        expect(h.quality(tester).value, ListImageQuality.medium);
        expect(h.preload(tester).value, isFalse);
        expect(h.autoplay(tester).value, AnimationAutoplay.never);
        expect(find.byType(AppNotice), findsOneWidget);
        h.repo.failWrite = false;
        await h.container
            .read(appPreferencesProvider.notifier)
            .update(
              h.repo.value.copyWith(
                listQuality: ListImageQuality.adaptive,
                cellularPreload: false,
                autoplay: AnimationAutoplay.wifi,
              ),
            );
        await tester.pumpAndSettle();
        h.retry(tester)();
        await tester.pumpAndSettle();
        expect(
          h.repo.value.listQuality,
          field == 'quality'
              ? ListImageQuality.large
              : ListImageQuality.adaptive,
        );
        expect(h.repo.value.cellularPreload, field == 'preload');
        expect(
          h.repo.value.autoplay,
          field == 'autoplay'
              ? AnimationAutoplay.always
              : AnimationAutoplay.wifi,
        );
        expect(find.byType(AppNotice), findsNothing);
        expect(h.repo.writes, hasLength(3));
        expect(h.probes.requests, isEmpty);
        expect(h.selection.writes, 0);
      },
    );
  }

  testWidgets(
    'repository replacement clears failure and rejects captured retry',
    (tester) async {
      final h = NetworkSaveHarness();
      await h.mount(tester);
      h.repo.failWrite = true;
      await h.chooseHigh(tester);
      final retry = h.retry(tester);
      final next = NetworkPreferencesMemory()
        ..readGate = Completer<void>()
        ..value = const AppPreferences(listQuality: ListImageQuality.adaptive);
      h.replace(next);
      retry();
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppNotice), findsNothing);
      expect(h.quality(tester).onChanged, isNull);
      next.readGate!.complete();
      await tester.pumpAndSettle();
      retry();
      await tester.pumpAndSettle();
      expect(next.writes, isEmpty);
      expect(h.quality(tester).value, ListImageQuality.adaptive);
    },
  );

  for (final fail in [false, true]) {
    testWidgets('late old result ($fail) preserves current failure and retry', (
      tester,
    ) async {
      final h = NetworkSaveHarness();
      await h.mount(tester);
      final old = h.repo
        ..failWrite = fail
        ..writeGate = Completer<void>();
      await h.chooseHigh(tester);
      final next = NetworkPreferencesMemory()
        ..failWrite = true
        ..value = const AppPreferences(cellularPreload: true);
      h.replace(next);
      await tester.pumpAndSettle();
      h.autoplay(tester).onChanged!(AnimationAutoplay.always);
      await tester.pumpAndSettle();
      final currentRetry = h.retry(tester);
      old.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(h.quality(tester).value, ListImageQuality.medium);
      expect(h.preload(tester).value, isTrue);
      expect(find.byType(AppNotice), findsOneWidget);
      next.failWrite = false;
      next.writeGate = Completer<void>();
      currentRetry();
      currentRetry();
      await tester.pump();
      expect(next.writes, hasLength(2));
      expect(h.autoplay(tester).onChanged, isNull);
      next.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(next.value.autoplay, AnimationAutoplay.always);
      expect(next.value.listQuality, ListImageQuality.medium);
      expect(find.byType(AppNotice), findsNothing);
    });
  }

  testWidgets(
    'same repository reload invalidates pending completion and old retry',
    (tester) async {
      final h = NetworkSaveHarness();
      await h.mount(tester);
      h.repo.failWrite = true;
      await h.chooseHigh(tester);
      final retry = h.retry(tester);
      h.repo.writeGate = Completer<void>();
      retry();
      await tester.pump();
      h.repo.readGate = Completer<void>();
      h.container.invalidate(appPreferencesProvider);
      await tester.pump();
      await tester.pump();
      h.repo.value = const AppPreferences(
        listQuality: ListImageQuality.adaptive,
      );
      h.repo.readGate!.complete();
      await tester.pumpAndSettle();
      h.repo.writeGate!.complete();
      await tester.pumpAndSettle();
      retry();
      await tester.pumpAndSettle();
      expect(h.repo.writes, hasLength(2));
      expect(h.quality(tester).value, ListImageQuality.adaptive);
      expect(find.byType(AppNotice), findsNothing);
    },
  );

  testWidgets(
    'failed reload clears old write error and recovers by explicit read',
    (tester) async {
      final h = NetworkSaveHarness();
      await h.mount(tester);
      h.repo.failWrite = true;
      await h.chooseHigh(tester);
      final retry = h.retry(tester);
      h.repo.failRead = true;
      h.container.invalidate(appPreferencesProvider);
      await tester.pumpAndSettle();
      expect(find.byType(AppNotice), findsNothing);
      expect(h.quality(tester).onChanged, isNull);
      retry();
      expect(h.repo.writes, hasLength(1));
      h.repo.failRead = false;
      h.repo.failWrite = false;
      h.repo.value = const AppPreferences(autoplay: AnimationAutoplay.wifi);
      await tester.ensureVisible(find.text('重新读取'));
      await tester.pumpAndSettle();
      expect(find.text('重新读取').hitTestable(), findsOneWidget);
      await tester.tap(find.text('重新读取'));
      await tester.pumpAndSettle();
      expect(h.autoplay(tester).value, AnimationAutoplay.wifi);
      await h.chooseHigh(tester);
      expect(h.repo.writes, hasLength(2));
      expect(h.repo.value.listQuality, ListImageQuality.large);
    },
  );

  testWidgets('cover and return invalidate shown retry and pending feedback', (
    tester,
  ) async {
    final h = NetworkSaveHarness();
    await h.mount(tester);
    h.repo.failWrite = true;
    await h.chooseHigh(tester);
    final retry = h.retry(tester);
    h.navigator.currentState!.pushNamed('/covered');
    await tester.pumpAndSettle();
    retry();
    expect(h.repo.writes, hasLength(1));
    h.navigator.currentState!.pop();
    await tester.pumpAndSettle();
    retry();
    expect(h.repo.writes, hasLength(1));
    expect(find.byType(AppNotice), findsNothing);
    h.repo.writeGate = Completer<void>();
    await h.chooseHigh(tester);
    h.navigator.currentState!.pushNamed('/covered');
    await tester.pumpAndSettle();
    h.navigator.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 400));
    h.repo.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppNotice), findsNothing);
    expect(h.repo.value.listQuality, ListImageQuality.medium);
  });

  testWidgets('disposed page ignores late failure', (tester) async {
    final h = NetworkSaveHarness();
    await h.mount(tester);
    h.repo.failWrite = true;
    h.repo.writeGate = Completer<void>();
    await h.chooseHigh(tester);
    h.navigator.currentState!.pop();
    await tester.pumpAndSettle();
    h.repo.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('合成起始页'), findsOneWidget);
    expect(find.byType(AppNotice), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('background and resume discard pending feedback', (tester) async {
    final h = NetworkSaveHarness();
    await h.mount(tester);
    h.repo.failWrite = true;
    h.repo.writeGate = Completer<void>();
    await h.chooseHigh(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    h.repo.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppNotice), findsNothing);
    expect(h.quality(tester).onChanged, isNotNull);
  });

  testWidgets(
    'pending save blocks duplicate controls and new choice invalidates old retry',
    (tester) async {
      final h = NetworkSaveHarness();
      await h.mount(tester);
      h.repo.failWrite = true;
      await h.chooseHigh(tester);
      final retry = h.retry(tester);
      h.repo.failWrite = false;
      h.repo.writeGate = Completer<void>();
      final choose = h.autoplay(tester).onChanged!;
      choose(AnimationAutoplay.wifi);
      choose(AnimationAutoplay.always);
      retry();
      await tester.pump();
      expect(h.repo.writes, hasLength(2));
      expect(h.quality(tester).onChanged, isNull);
      expect(h.preload(tester).onChanged, isNull);
      expect(h.autoplay(tester).onChanged, isNull);
      h.repo.writeGate!.complete();
      await tester.pumpAndSettle();
      retry();
      expect(h.repo.writes, hasLength(2));
      expect(h.repo.value.autoplay, AnimationAutoplay.wifi);
      expect(h.repo.value.listQuality, ListImageQuality.medium);
    },
  );

  testWidgets('failure spacing follows live font scaling and rotation', (
    tester,
  ) async {
    final h = NetworkSaveHarness();
    await h.mount(tester);
    h.repo.failWrite = true;
    await h.chooseHigh(tester);
    await tester.pumpAndSettle();
    for (final (size, scale) in [
      (const Size(390, 1098), 2.0),
      (const Size(568, 320), 2.0),
      (const Size(320, 568), 2.0),
      (const Size(320, 568), 1.0),
    ]) {
      h.viewport(tester, size, scale: scale);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -4000));
      await tester.pumpAndSettle();
      final notice = tester.getRect(find.byType(AppNotice));
      final last = tester.getRect(find.widgetWithText(TextButton, '始终'));
      expect(notice.top - last.bottom, inInclusiveRange(8, 50));
      expect(notice.bottom, size.height - 50);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'narrow dark large text failure leaves last control reachable above notice',
    (tester) async {
      final h = NetworkSaveHarness()..dark.value = true;
      await h.mount(tester, size: const Size(320, 568), scale: 2);
      final always = find.widgetWithText(TextButton, '始终');
      await tester.ensureVisible(always);
      await tester.pumpAndSettle();
      h.repo.failWrite = true;
      await tester.tap(always);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -2500));
      await tester.pumpAndSettle();
      final notice = tester.getRect(find.byType(AppNotice));
      expect(tester.getRect(always).bottom, lessThanOrEqualTo(notice.top - 8));
      expect(always.hitTestable(), findsOneWidget);
      expect(notice.bottom, 568 - 34 - 16);
      expect(notice.height, greaterThan(80));
      expect(tester.takeException(), isNull);
      h.repo.failWrite = false;
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(h.repo.value.autoplay, AnimationAutoplay.always);
      expect(find.byType(AppNotice), findsNothing);
    },
  );
}

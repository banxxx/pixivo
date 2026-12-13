import 'dart:async';

import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../support/storage_concurrency_harness.dart';

void main() {
  testWidgets('storage concurrency targets stay distinct and at least 48px', (
    tester,
  ) async {
    final h = StorageConcurrencyHarness();
    await h.mount(tester);
    for (final width in [390.0, 360.0, 320.0, 240.0]) {
      h.viewport(tester, Size(width, 980));
      await tester.pumpAndSettle();
      final rects = <Rect>[];
      for (final value in [1, 2, 3, 4]) {
        await h.reveal(tester, value);
        final rect = tester.getRect(h.option(value));
        expect(rect.width, greaterThanOrEqualTo(48), reason: '$width/$value');
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
        // Exercise the expanded edge, not only the numeral in the center.
        await tester.tapAt(rect.topLeft + const Offset(2, 2));
        await tester.pumpAndSettle();
        expect(h.fixture.store.preferences.maxConcurrent, value);
        expect(h.fixture.transport.preferences.maxConcurrent, value);
        expect(
          tester.takeException(),
          isNull,
          reason: 'viewport=$width, value=$value',
        );
      }
      await h.reveal(tester, 4);
      for (final value in [1, 2, 3, 4]) {
        rects.add(tester.getRect(h.option(value)));
      }
      for (var i = 1; i < rects.length; i++) {
        expect(rects[i - 1].overlaps(rects[i]), isFalse);
      }
    }
    expect(h.fixture.transport.started, isEmpty);
  });

  testWidgets(
    'storage concurrency has individual selected semantics in large text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final h = StorageConcurrencyHarness();
        await h.mount(tester);
        h.dark.value = true;
        h.viewport(tester, const Size(320, 640), scale: 2);
        await tester.pumpAndSettle();
        SemanticsData nodeFor(int value) => tester
            .getSemantics(
              find
                  .ancestor(
                    of: h.option(value),
                    matching: find.byType(MergeSemantics),
                  )
                  .first,
            )
            .getSemanticsData();
        for (final value in [1, 2, 3, 4]) {
          await h.reveal(tester, value);
          final rect = tester.getRect(h.option(value));
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
          final node = nodeFor(value);
          expect(node.flagsCollection.isButton, isTrue);
          expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          expect(
            node.flagsCollection.isChecked,
            value == 2 ? ui.CheckedState.isTrue : ui.CheckedState.isFalse,
          );
          expect(node.label, '$value');
          expect(node.hasAction(ui.SemanticsAction.tap), isTrue);
        }
        await tester.tap(h.option(4));
        await tester.pumpAndSettle();
        expect(nodeFor(4).flagsCollection.isChecked, ui.CheckedState.isTrue);
        final bottom = find.byKey(const ValueKey('storage-clean-downloads'));
        await tester.ensureVisible(bottom);
        await tester.pumpAndSettle();
        expect(tester.getRect(bottom).bottom, lessThanOrEqualTo(606));
        final groupLabel = find.text('存储');
        await tester.ensureVisible(groupLabel);
        await tester.pumpAndSettle();
        expect(tester.getSize(groupLabel).height, greaterThanOrEqualTo(38));
        final labelBox = find
            .ancestor(of: groupLabel, matching: find.byType(ConstrainedBox))
            .first;
        expect(
          tester.getSize(labelBox).height,
          greaterThanOrEqualTo(tester.getSize(groupLabel).height),
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'storage concurrency pending save keeps confirmed choice and disables taps',
    (tester) async {
      final h = StorageConcurrencyHarness();
      await h.mount(tester);
      await h.reveal(tester, 4);
      final gate = Completer<void>();
      h.fixture.store.writeGate = gate;
      await tester.tap(h.option(4));
      await tester.pump();
      expect(h.fixture.manager.state.preferences.maxConcurrent, 2);
      for (final value in [1, 2, 3, 4]) {
        expect(tester.widget<TextButton>(h.option(value)).onPressed, isNull);
      }
      await tester.tap(h.option(1));
      await tester.pump();
      expect(h.fixture.store.writes, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(h.fixture.store.preferences.maxConcurrent, 4);
      expect(tester.widget<TextButton>(h.option(1)).onPressed, isNotNull);
    },
  );

  testWidgets('storage concurrency failure retries only the chosen field', (
    tester,
  ) async {
    final h = StorageConcurrencyHarness();
    await h.mount(tester);
    await h.reveal(tester, 3);
    h.fixture.store.failWrite = true;
    await tester.tap(h.option(3));
    await tester.pumpAndSettle();
    expect(h.fixture.manager.state.preferences.maxConcurrent, 2);
    expect(find.byKey(const ValueKey('storage-save-error')), findsOneWidget);
    h.fixture.store.failWrite = false;
    await h.fixture.manager.setPreferences(
      h.fixture.manager.state.preferences.copyWith(
        quality: DownloadQuality.large,
        wifiOnly: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(h.fixture.store.preferences.maxConcurrent, 3);
    expect(h.fixture.store.preferences.quality, DownloadQuality.large);
    expect(h.fixture.store.preferences.wifiOnly, isTrue);
    expect(find.byKey(const ValueKey('storage-save-error')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

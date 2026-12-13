import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

import '../../support/startup_sheet_harness.dart';

void main() {
  testWidgets(
    'startup sheet title and close fit narrow large text and rotation',
    (tester) async {
      final h = StartupSheetHarness();
      await h.mount(tester);
      h.dark.value = true;
      h.viewport(tester, const Size(320, 568), scale: 2);
      await tester.pumpAndSettle();
      await h.open(tester);
      for (final size in [const Size(320, 568), const Size(568, 320)]) {
        h.viewport(tester, size, scale: 2);
        await tester.pumpAndSettle();
        final title = tester.getRect(find.text('启动首屏'));
        final header = tester.getRect(
          find.byKey(const ValueKey('startup-sheet-header')),
        );
        expect(header.height, greaterThanOrEqualTo(69.6));
        expect(header.contains(title.topLeft), isTrue);
        expect(title.bottom, lessThanOrEqualTo(header.bottom));
        final close = tester.getRect(find.byTooltip('关闭'));
        expect(close.width, greaterThanOrEqualTo(48));
        expect(close.height, greaterThanOrEqualTo(48));
        expect(close.overlaps(title), isFalse);
        final last = find.byKey(const ValueKey('startup-lastHome'));
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(tester.getRect(last).bottom, lessThanOrEqualTo(size.height));
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      expect(h.repo.writes, 0);
      expect(find.byKey(const ValueKey('startup-sheet')), findsNothing);
    },
  );

  testWidgets('startup failure remains in sheet and retries only its field', (
    tester,
  ) async {
    final h = StartupSheetHarness();
    await h.mount(tester);
    await h.open(tester);
    h.repo.fail = true;
    await h.choose(tester, 'manga');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('startup-save-error')), findsOneWidget);
    expect(find.byKey(const ValueKey('interaction-save-error')), findsNothing);
    expect(h.repo.value.interaction.startup, StartupDestination.recommended);
    final semantics = tester.ensureSemantics();
    try {
      final row = find.byKey(const ValueKey('startup-recommended'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final merge = find
          .ancestor(of: row, matching: find.byType(MergeSemantics))
          .first;
      final data = tester.getSemantics(merge).getSemanticsData();
      expect(data.flagsCollection.isChecked, ui.CheckedState.isTrue);
      expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    } finally {
      semantics.dispose();
    }
    h.repo.fail = false;
    await h.container
        .read(appPreferencesProvider.notifier)
        .update(
          h.repo.value.copyWith(
            interaction: h.repo.value.interaction.copyWith(
              bookmarkNotice: false,
            ),
          ),
        );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(h.repo.value.interaction.startup, StartupDestination.manga);
    expect(h.repo.value.interaction.bookmarkNotice, isFalse);
    expect(find.byKey(const ValueKey('startup-sheet')), findsNothing);
    expect(find.text('漫画'), findsOneWidget);
  });

  testWidgets('startup pending save blocks repeated choices close and back', (
    tester,
  ) async {
    final h = StartupSheetHarness();
    await h.mount(tester);
    await h.open(tester);
    h.repo.gate = Completer<void>();
    await h.choose(tester, 'manga');
    expect(h.repo.value.interaction.startup, StartupDestination.recommended);
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '关闭'),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<InkWell>(find.byKey(const ValueKey('startup-novel'))).onTap,
      isNull,
    );
    await tester.tapAt(const Offset(10, 100));
    await tester.pumpAndSettle();
    await h.navigator.currentState!.maybePop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('startup-sheet')), findsOneWidget);
    expect(h.repo.writes, 1);
    h.repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(h.repo.value.interaction.startup, StartupDestination.manga);
    expect(find.byKey(const ValueKey('startup-sheet')), findsNothing);
  });

  testWidgets('startup late result cannot pop a newer route', (tester) async {
    final h = StartupSheetHarness();
    await h.mount(tester);
    await h.open(tester);
    h.repo.gate = Completer<void>();
    await h.choose(tester, 'manga');
    h.navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Synthetic destination')),
      ),
    );
    await tester.pumpAndSettle();
    h.repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Synthetic destination'), findsOneWidget);
    expect(h.repo.value.interaction.startup, StartupDestination.manga);
  });

  testWidgets(
    'startup repository replacement clears stale retry and pending result',
    (tester) async {
      final h = StartupSheetHarness();
      await h.mount(tester);
      await h.open(tester);
      h.repo.fail = true;
      await h.choose(tester, 'novel');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('startup-save-error')), findsOneWidget);
      final replacement = StartupPreferencesFixture();
      h.container.updateOverrides([
        appPreferencesRepositoryProvider.overrideWithValue(replacement),
      ]);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('startup-save-error')), findsNothing);
      replacement.gate = Completer<void>();
      await h.choose(tester, 'manga');
      final finalRepo = StartupPreferencesFixture();
      h.container.updateOverrides([
        appPreferencesRepositoryProvider.overrideWithValue(finalRepo),
      ]);
      await tester.pumpAndSettle();
      replacement.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('startup-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('startup-save-error')), findsNothing);
      expect(finalRepo.writes, 0);
    },
  );

  testWidgets('interaction page failure still offers explicit retry', (
    tester,
  ) async {
    final h = StartupSheetHarness();
    await h.mount(tester);
    h.repo.fail = true;
    await tester.tap(find.byKey(const ValueKey('interaction-direct')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('interaction-save-error')),
      findsOneWidget,
    );
    expect(h.repo.value.interaction.directBookmark, isTrue);
    h.repo.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(h.repo.value.interaction.directBookmark, isFalse);
  });
}

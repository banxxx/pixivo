import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/application/image_source_editor_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';
import 'package:pixivo/features/settings/presentation/image_source_editor_page.dart';

import '../../support/mirror_editor_harness.dart';

void main() {
  for (final remove in [false, true]) {
    for (final fail in [false, true]) {
      testWidgets(
        'covered editor completion remove=$remove fail=$fail preserves top route',
        (tester) async {
          final h = MirrorEditorHarness();
          await h.mount(tester);
          h.repo.gate = Completer<void>();
          h.repo.failWrite = fail;
          if (remove) {
            await h.tap(tester, 'mirror-remove');
            await tester.pumpAndSettle();
            await h.tap(tester, 'mirror-remove-confirm');
          } else {
            await h.name(tester, '新名称');
            h.save(tester)();
            await tester.pump();
          }
          expect(h.repo.writes, 1);
          h.navigator.currentState!.pushNamed('/covered');
          await tester.pumpAndSettle();
          h.repo.gate!.complete();
          await tester.pumpAndSettle();
          expect(find.text('合成覆盖页'), findsOneWidget);
          h.navigator.currentState!.pop();
          await tester.pumpAndSettle();
          if (fail) {
            expect(find.byType(ImageSourceEditorPage), findsOneWidget);
            expect(h.state.saving, isFalse);
            expect(h.state.failure, ImageSourceWriteFailure.storage);
            expect(h.repo.value.sources.single.label, '我的图片源');
          } else {
            expect(find.text('合成网络页'), findsOneWidget);
            expect(find.byType(ImageSourceEditorPage), findsNothing);
            expect(h.repo.value.sources.length, remove ? 0 : 1);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final fail in [false, true]) {
    testWidgets(
      'repository replacement drops draft and old result fail=$fail',
      (tester) async {
        final h = MirrorEditorHarness();
        await h.mount(tester);
        await h.name(tester, '旧草稿');
        final old = h.repo
          ..gate = Completer<void>()
          ..failWrite = fail;
        h.save(tester)();
        await tester.pump();
        final next = MirrorConfigurationMemory(label: '新的公开来源')
          ..readGate = Completer<void>();
        h.replace(next);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const ValueKey('mirror-save')), findsNothing);
        next.readGate!.complete();
        await tester.pumpAndSettle();
        expect(h.field(tester, 'mirror-name'), '新的公开来源');
        await h.name(tester, '新草稿');
        next.gate = Completer<void>();
        next.failWrite = true;
        h.save(tester)();
        await tester.pump();
        old.gate!.complete();
        await tester.pumpAndSettle();
        expect(h.state.saving, isTrue);
        expect(h.state.failure, isNull);
        expect(h.field(tester, 'mirror-name'), '新草稿');
        next.gate!.complete();
        await tester.pumpAndSettle();
        expect(h.state.failure, ImageSourceWriteFailure.storage);
        expect(next.writes, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'same repository controller reload isolates old save and resets fields',
    (tester) async {
      final h = MirrorEditorHarness();
      await h.mount(tester);
      await h.name(tester, '旧草稿');
      h.repo.gate = Completer<void>();
      h.repo.failWrite = true;
      h.save(tester)();
      await tester.pump();
      h.container.invalidate(imageSourceControllerProvider);
      await tester.pumpAndSettle();
      expect(h.field(tester, 'mirror-name'), '我的图片源');
      h.repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(h.state.failure, isNull);
      expect(h.state.saving, isFalse);
      expect(find.byType(ImageSourceEditorPage), findsOneWidget);
    },
  );

  testWidgets(
    'old removal confirmation cannot remove replacement repository source',
    (tester) async {
      final h = MirrorEditorHarness();
      await h.mount(tester);
      final remove = tester
          .widget<TextButton>(find.byKey(const ValueKey('mirror-remove')))
          .onPressed!;
      remove();
      remove();
      await tester.pumpAndSettle();
      expect(find.byType(ImageSourceRemoveDialog), findsOneWidget);
      final next = MirrorConfigurationMemory(label: '替换来源');
      h.replace(next);
      await tester.pumpAndSettle();
      await h.tap(tester, 'mirror-remove-confirm');
      await tester.pumpAndSettle();
      expect(next.writes, 0);
      expect(next.value.sources, hasLength(1));
      expect(h.field(tester, 'mirror-name'), '替换来源');
    },
  );

  testWidgets(
    'changed selection rejects stale removal and requires a fresh confirmation',
    (tester) async {
      final h = MirrorEditorHarness();
      await h.mount(tester);
      await h.tap(tester, 'mirror-remove');
      await tester.pumpAndSettle();
      await h.container
          .read(imageSourceControllerProvider.notifier)
          .select('source-2');
      await tester.pumpAndSettle();
      await h.tap(tester, 'mirror-remove-confirm');
      await tester.pumpAndSettle();
      expect(h.repo.value.sources, hasLength(1));
      expect(h.state.failure, ImageSourceWriteFailure.conflict);
      expect(h.repo.writes, 1);
      await h.tap(tester, 'mirror-remove');
      await tester.pumpAndSettle();
      await h.tap(tester, 'mirror-remove-confirm');
      await tester.pumpAndSettle();
      expect(h.repo.value.sources, isEmpty);
      expect(h.repo.value.selection.preferredId, 'source-2');
      expect(find.text('合成网络页'), findsOneWidget);
    },
  );

  testWidgets(
    'pending save blocks duplicate callback and back until failure allows retry',
    (tester) async {
      final h = MirrorEditorHarness();
      await h.mount(tester);
      await h.name(tester, '保留草稿');
      h.repo.gate = Completer<void>();
      h.repo.failWrite = true;
      final save = h.save(tester);
      save();
      save();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(h.repo.writes, 1);
      expect(find.byType(ImageSourceEditorPage), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-name')))
            .readOnly,
        isTrue,
      );
      h.repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(h.field(tester, 'mirror-name'), '保留草稿');
      h.repo.failWrite = false;
      h.save(tester)();
      await tester.pumpAndSettle();
      expect(h.repo.writes, 2);
      expect(find.text('合成网络页'), findsOneWidget);
    },
  );

  testWidgets('late reload cannot replace new repository fields', (
    tester,
  ) async {
    final h = MirrorEditorHarness();
    await h.mount(tester);
    await h.name(tester, '旧草稿');
    final old = h.repo..readGate = Completer<void>();
    final reload = h.editor.reload();
    await tester.pump();
    final next = MirrorConfigurationMemory(label: '新来源');
    h.replace(next);
    await tester.pumpAndSettle();
    await h.name(tester, '新来源草稿');
    old.readGate!.complete();
    await tester.pumpAndSettle();
    expect(await reload, isFalse);
    expect(h.field(tester, 'mirror-name'), '新来源草稿');
    expect(h.state.failure, isNull);
    expect(next.writes, 0);
  });

  testWidgets(
    'invalidated editor ignores old completion while new draft remains editable',
    (tester) async {
      final h = MirrorEditorHarness();
      await h.mount(tester);
      await h.name(tester, '旧草稿');
      h.repo.gate = Completer<void>();
      h.repo.failWrite = true;
      h.save(tester)();
      await tester.pump();
      h.container.invalidate(imageSourceEditorProvider(h.id));
      await tester.pumpAndSettle();
      await h.name(tester, '重新编辑');
      h.repo.gate!.complete();
      await tester.pumpAndSettle();
      expect(h.field(tester, 'mirror-name'), '重新编辑');
      expect(h.state.failure, isNull);
      expect(find.byType(ImageSourceEditorPage), findsOneWidget);
    },
  );
}

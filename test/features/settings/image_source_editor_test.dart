import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/application/image_source_editor_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';

import '../../support/editor_fakes.dart';

void main() {
  Future<EditorFixture> setup({
    String? id,
    int customs = 0,
    bool configured = true,
    bool automatic = true,
    bool selected = false,
  }) async {
    final f = EditorFixture(
      id: id,
      customs: customs,
      configured: configured,
      automatic: automatic,
      selected: selected,
    );
    addTearDown(f.dispose);
    await f.start();
    return f;
  }

  test('draft validity, normalization and separate mode buffers', () {
    const empty = ImageSourceDraft();
    expect(empty.label, '');
    expect(empty.mapping, isNull);
    final draft = empty.copyWith(
      baseAddress: ' https://EXAMPLE.com:443/path/ ',
      template: 'https://example.com/?url={url_encoded}',
    );
    expect(draft.mapping!.canonical, 'base:https://example.com/path');
    expect(
      draft
          .copyWith(mode: ImageMappingMode.template)
          .copyWith(mode: ImageMappingMode.base)
          .baseAddress,
      draft.baseAddress,
    );
    expect(draft.copyWith(baseAddress: 'http://example.com').mapping, isNull);
  });
  test('unconfigured public fixtures never enable tests or save', () async {
    final f = await setup(configured: false);
    f.fill();
    expect(f.editor.canTest, isFalse);
    await f.editor.test();
    expect(f.transport.cancellations, isEmpty);
    expect(await f.editor.save(), isFalse);
  });
  for (final automatic in [true, false]) {
    test(
      'new source becomes active only after one commit, automatic=$automatic',
      () async {
        final f = await setup(automatic: automatic);
        f.fill();
        expect(await f.editor.save(), isFalse);
        await f.editor.test();
        f.repo.gate = Completer<void>();
        final save = f.editor.save();
        expect(f.repo.value.sources, isEmpty);
        expect(
          f.container.read(imageRoutePlanProvider)!.selection.preferredId,
          'source-1',
        );
        f.repo.gate!.complete();
        expect(await save, isTrue);
        expect(f.repo.writes, 1);
        expect(f.repo.value.selection.selectedId, 'custom-new');
        expect(f.repo.value.selection.automatic, automatic);
        expect(
          f.container
              .read(imageSourceRegistryProvider)
              .source('custom-new')!
              .selectable,
          isTrue,
        );
      },
    );
  }
  test(
    'storage failure keeps live plan and draft; retry commits once',
    () async {
      final f = await setup();
      f.fill();
      await f.editor.test();
      final before = f.container.read(imageRoutePlanProvider);
      f.repo.failWrite = true;
      expect(await f.editor.save(), isFalse);
      expect(f.state.failure, ImageSourceWriteFailure.storage);
      expect(f.container.read(imageRoutePlanProvider), same(before));
      expect(f.repo.value.sources, isEmpty);
      expect(f.state.draft.name, '我的图片源');
      f.repo.failWrite = false;
      expect(await f.editor.save(), isTrue);
    },
  );
  test(
    'stale configuration conflicts without overwriting another saved source',
    () async {
      final f = await setup();
      f.fill();
      await f.editor.test();
      final routing = f.container.read(imageSourceControllerProvider.notifier);
      await routing.select('source-2');
      expect(await f.editor.save(), isFalse);
      expect(f.state.failure, ImageSourceWriteFailure.conflict);
      expect(f.repo.value.selection.preferredId, 'source-2');
      expect(f.repo.value.sources, isEmpty);
    },
  );
  test(
    'duplicate canonical addresses and capacity rechecked at save',
    () async {
      final duplicate = await setup(customs: 1);
      duplicate.editor.update(
        const ImageSourceDraft(
          baseAddress: 'https://CUSTOM-1.example.invalid:443/',
        ),
      );
      await duplicate.editor.test();
      expect(await duplicate.editor.save(), isFalse);
      expect(duplicate.state.failure, ImageSourceWriteFailure.duplicate);
      final full = await setup(customs: 5);
      full.fill();
      await full.editor.test();
      expect(await full.editor.save(), isFalse);
      expect(full.state.failure, ImageSourceWriteFailure.capacity);
      expect(full.repo.writes, 0);
    },
  );
  test(
    'editing noncurrent name or backup needs no retest and never selects it',
    () async {
      final f = await setup(id: 'custom-1', customs: 1);
      expect(f.editor.canSave, isFalse);
      f.editor.update(f.state.draft.copyWith(name: '重命名', allowBackup: true));
      expect(f.editor.canSave, isTrue);
      expect(await f.editor.save(), isTrue);
      expect(f.repo.value.selection.preferredId, 'source-1');
      expect(f.repo.value.sources.single.allowBackup, isTrue);
      expect(f.repo.value.sources.single.label, '重命名');
      expect(f.transport.cancellations, isEmpty);
    },
  );
  test('mapping change, catalog replacement and ten minute expiry invalidate receipt', () async {
    final f = await setup();
    f.fill();
    await f.editor.test();
    f.editor.update(f.state.draft.copyWith(name: '重命名', allowBackup: true));
    expect(f.editor.canSave, isTrue);
    f.now = f.now.add(const Duration(minutes: 10));
    expect(f.editor.canSave, isFalse);
    expect(await f.editor.save(), isFalse);
    expect(f.state.status, CustomImageTestStatus.stale);
    await f.editor.test();
    expect(f.editor.canSave, isTrue);
    f.fixtures = syntheticCustomFixtures(revision: 'v2');
    f.container.invalidate(customImageFixturesProvider);
    f.container.read(customImageFixturesProvider);
    expect(f.editor.canSave, isFalse);
    await f.editor.test();
    f.editor.update(
      f.state.draft.copyWith(baseAddress: 'https://changed.example.invalid'),
    );
    expect(f.editor.canSave, isFalse);
  });
  for (final cause in ['leave', 'network', 'edit', 'cancel']) {
    test('cancellation on $cause ignores late success', () async {
      final f = await setup();
      f.fill();
      f.transport.gate = Completer<CustomImageTestResult>();
      final result = f.editor.test();
      expect(f.state.running, isTrue);
      if (cause == 'leave') f.editor.setForeground(false);
      if (cause == 'network') {
        f.network = const ProbeNetwork(
          connection: ProbeConnection.cellular,
          generation: 2,
        );
        f.changes.add(f.network);
        await Future<void>.delayed(Duration.zero);
      }
      if (cause == 'edit') {
        f.editor.update(
          f.state.draft.copyWith(baseAddress: 'https://new.example.invalid'),
        );
      }
      if (cause == 'cancel') f.editor.cancel();
      expect(f.transport.cancellations.single.isCancelled, isTrue);
      f.transport.gate!.complete(
        const CustomImageTestResult(CustomImageTestStatus.passed),
      );
      await result;
      expect(f.editor.canSave, isFalse);
      expect(f.state.receipt, isNull);
      expect(f.repo.writes, 0);
    });
  }
  for (final automatic in [true, false]) {
    test(
      'current source removal confirms fallback, preserves mode, rolls back failure: $automatic',
      () async {
        final f = await setup(
          id: 'custom-1',
          customs: 1,
          selected: true,
          automatic: automatic,
        );
        final plan = f.editor.removal()!;
        expect(plan.replacement!.id, 'source-1');
        expect(plan.inUse, isTrue);
        expect(f.repo.value.sources, hasLength(1));
        f.repo.failWrite = true;
        expect(await f.editor.remove(plan), isFalse);
        expect(f.repo.value.selection.preferredId, 'custom-1');
        expect(f.repo.value.sources, hasLength(1));
        f.repo.failWrite = false;
        expect(await f.editor.remove(plan), isTrue);
        expect(f.repo.value.sources, isEmpty);
        expect(f.repo.value.selection.selectedId, 'source-1');
        expect(f.repo.value.selection.automatic, automatic);
      },
    );
  }
  test('remove noncurrent source preserves selection, changed confirmation is rejected', () async {
    final f = await setup(id: 'custom-1', customs: 1);
    final plan = f.editor.removal()!;
    expect(plan.inUse, isFalse);
    final router = f.container.read(imageSourceControllerProvider.notifier);
    router.report(
      f.container.read(imageRoutePlanProvider)!,
      0,
      ImageRouteResult(
        attempted: ['source-1', 'custom-1'],
        actualId: 'custom-1',
      ),
    );
    expect(await f.editor.remove(plan), isFalse);
    expect(f.state.failure, ImageSourceWriteFailure.conflict);
    router.reloadImages();
    expect(await f.editor.remove(f.editor.removal()!), isTrue);
    expect(f.repo.value.selection.preferredId, 'source-1');
  });
  test('public test requires both image sizes for every registered host', () {
    final fixtures = syntheticCustomFixtures();
    expect(fixtures.covers({'i.pximg.net', 's.pximg.net'}), isTrue);
    expect(
      CustomImageFixtures(
        revision: 'missing',
        images: fixtures.images.take(1).toList(),
      ).covers({'i.pximg.net'}),
      isFalse,
    );
    expect(
      () => CustomImageFixture(
        uri: Uri.parse('https://i.pximg.net/a.png?key=synthetic'),
        kind: CustomImageFixtureKind.original,
      ),
      throwsFormatException,
    );
  });

  test('offline pauses test availability and keeps source selection', () async {
    final f = await setup();
    f.fill();
    f.changes.add(
      const ProbeNetwork(connection: ProbeConnection.offline, generation: 2),
    );
    await Future<void>.delayed(Duration.zero);
    expect(f.editor.offline, isTrue);
    expect(f.editor.canTest, isFalse);
    await f.editor.test();
    expect(f.transport.cancellations, isEmpty);
    expect(f.repo.value.selection.preferredId, 'source-1');
  });
}

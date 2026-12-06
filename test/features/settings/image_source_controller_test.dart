import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/data/image_source_selection_repository.dart';

import '../../support/source_fakes.dart';

void main() {
  late MemorySourceSelection repo;
  late ProviderContainer container;
  late ImageSourceController controller;
  Object scope = 1;
  setUp(() async {
    repo = MemorySourceSelection();
    scope = 1;
    container = ProviderContainer(
      overrides: [
        imageSourceSelectionRepositoryProvider.overrideWithValue(repo),
        imageSourceBaseRegistryProvider.overrideWith(
          (_) => syntheticSources(customs: 1),
        ),
        imageSourceScopeProvider.overrideWith((_) => scope),
      ],
    );
    controller = container.read(imageSourceControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
  });
  tearDown(() => container.dispose());
  ImageSourceState state() => container.read(imageSourceControllerProvider);
  void report(String actual) => controller.report(
    container.read(imageRoutePlanProvider)!,
    scope,
    ImageRouteResult(attempted: ['source-1', actual], actualId: actual),
  );

  test('selection persists before activation, failed write leaves old plan then retries', () async {
    final old = container.read(imageRoutePlanProvider);
    repo.pendingWrite = Completer<void>();
    repo.failWrite = true;
    final pending = controller.select('source-2');
    expect(state().selection.preferredId, 'source-1');
    expect(identical(container.read(imageRoutePlanProvider), old), isTrue);
    expect(await controller.select('source-3'), isFalse);
    repo.pendingWrite!.complete();
    expect(await pending, isFalse);
    expect(state().writeFailed, isTrue);
    repo.failWrite = false;
    expect(await controller.retrySave(), isTrue);
    expect(repo.value.preferredId, 'source-2');
    expect(state().selection.preferredId, 'source-2');
  });
  test(
    'turning auto off pins actual source without rewriting preferred',
    () async {
      report('source-2');
      await controller.setAutomatic(false);
      expect(state().selection.preferredId, 'source-1');
      expect(state().selection.selectedId, 'source-2');
      await controller.setAutomatic(true);
      expect(state().selection.selectedId, 'source-1');
    },
  );
  test('probe activity cannot change preferred or actual source', () {
    report('source-2');
    container.read(imageProbeControllerProvider.notifier).cancel();
    expect(state().selection.preferredId, 'source-1');
    expect(state().result!.actualId, 'source-2');
    expect(repo.writes, 0);
  });
  test('old configuration and account reports are ignored', () async {
    final oldPlan = container.read(imageRoutePlanProvider)!;
    await controller.select('source-3');
    controller.report(
      oldPlan,
      scope,
      ImageRouteResult(attempted: ['source-2'], actualId: 'source-2'),
    );
    expect(state().result, isNull);
    report('source-3');
    scope = 2;
    container.invalidate(imageSourceScopeProvider);
    container.read(imageSourceScopeProvider);
    expect(state().result, isNull);
    controller.report(
      container.read(imageRoutePlanProvider)!,
      1,
      ImageRouteResult(attempted: ['source-2'], actualId: 'source-2'),
    );
    expect(state().result, isNull);
  });
  test('reload preserves selection and changes request generation only', () {
    report('source-2');
    controller.reloadImages();
    expect(state().retryGeneration, 1);
    expect(state().selection.preferredId, 'source-1');
    expect(state().result, isNull);
    expect(repo.writes, 0);
  });
  test('failed save across account change never restores the previous actual source', () async {
    report('source-2');
    repo.pendingWrite = Completer<void>();
    repo.failWrite = true;
    final pending = controller.select('source-3');
    scope = 2;
    container.invalidate(imageSourceScopeProvider);
    container.read(imageSourceScopeProvider);
    repo.pendingWrite!.complete();
    await pending;
    expect(state().result, isNull);
    expect(state().selection.preferredId, 'source-1');
  });
  test(
    'invalid selection is refused and restoration failure keeps routing closed',
    () async {
      expect(await controller.select('missing'), isFalse);
      repo.failRead = true;
      container.invalidate(imageSourceControllerProvider);
      expect(container.read(imageRoutePlanProvider), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(state().readFailed, isTrue);
      expect(container.read(imageRoutePlanProvider), isNull);
    },
  );
  test('codec contains only IDs and policy; unknown versions are rejected', () {
    final value = const ImageSourceSelection(
      preferredId: 'source-1',
      fixedId: 'source-2',
    );
    final encoded = StoredImageSourceSelection.encode(value);
    expect(StoredImageSourceSelection.decode(encoded).selectedId, 'source-2');
    expect(encoded.contains('https'), isFalse);
    expect(
      () => StoredImageSourceSelection.decode('{"version":2}'),
      throwsFormatException,
    );
    expect(
      () => StoredImageSourceSelection.decode(
        '{"version":1,"preferred":"https://invalid","automatic":false}',
      ),
      throwsFormatException,
    );
  });
}

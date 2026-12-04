import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/domain/viewing_preferences_repository.dart';

void main() {
  ProviderContainer createContainer([
    ViewingPreferencesRepository? repository,
  ]) {
    final container = ProviderContainer(
      overrides: [
        viewingPreferencesRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.read(immersiveArtworkProvider);
    return container;
  }

  test('isolated in-memory mode preserves the boolean interface', () async {
    final container = createContainer();
    expect(container.read(immersiveArtworkProvider), isTrue);
    await container.read(immersiveArtworkProvider.notifier).setEnabled(false);
    expect(container.read(immersiveArtworkProvider), isFalse);
    expect(container.read(viewingPreferencesProvider).isSaving, isFalse);
  });

  test(
    'restoration keeps a stable default until the saved value is ready',
    () async {
      final repository = _ControlledRepository();
      final container = createContainer(repository);
      expect(container.read(immersiveArtworkProvider), isTrue);
      expect(container.read(viewingPreferencesProvider).isRestoring, isTrue);
      await _settle(container);
      repository.read.complete(false);
      await _settle(container);
      expect(container.read(immersiveArtworkProvider), isFalse);
      expect(container.read(viewingPreferencesProvider).isRestoring, isFalse);
      expect(repository.writes, isEmpty);
    },
  );

  test(
    'a selection during restoration wins over the late stored value',
    () async {
      final repository = _ControlledRepository();
      final container = createContainer(repository);
      final notifier = container.read(immersiveArtworkProvider.notifier);
      final first = notifier.setEnabled(false);
      final latest = notifier.setEnabled(true);
      await _settle(container);
      expect(repository.writes, isEmpty);
      repository.read.complete(false);
      await _settle(container);
      expect(container.read(immersiveArtworkProvider), isTrue);
      expect(repository.writes.map((write) => write.value), [true]);
      repository.writes.single.completion.complete();
      await Future.wait([first, latest]);
      expect(container.read(viewingPreferencesProvider).isSaving, isFalse);
    },
  );

  test(
    'writes run serially and the latest pending intent is retained',
    () async {
      final repository = _ControlledRepository()..read.complete(true);
      final container = createContainer(repository);
      await _settle(container);
      final notifier = container.read(immersiveArtworkProvider.notifier);
      final first = notifier.setEnabled(false);
      final second = notifier.setEnabled(false);
      final latest = notifier.setEnabled(true);
      expect(repository.writes.map((write) => write.value), [false]);
      expect(container.read(immersiveArtworkProvider), isTrue);
      repository.writes.first.completion.complete();
      await _settle(container);
      expect(repository.writes.map((write) => write.value), [false, true]);
      expect(container.read(viewingPreferencesProvider).isSaving, isTrue);
      repository.writes.last.completion.complete();
      await Future.wait([first, second, latest]);
      expect(container.read(immersiveArtworkProvider), isTrue);
      expect(container.read(viewingPreferencesProvider).isSaving, isFalse);
    },
  );

  test(
    'a failed write restores the last saved value and can be retried',
    () async {
      final repository = _ControlledRepository()..read.complete(false);
      final container = createContainer(repository);
      await _settle(container);
      final notifier = container.read(immersiveArtworkProvider.notifier);
      final saving = notifier.setEnabled(true);
      repository.writes.last.completion.completeError(
        StateError('synthetic write failure'),
      );
      await saving;
      expect(container.read(immersiveArtworkProvider), isFalse);
      expect(
        container.read(viewingPreferencesProvider).failure,
        ViewingPreferencesFailure.save,
      );
      final retry = notifier.setEnabled(true);
      repository.writes.last.completion.complete();
      await retry;
      expect(container.read(immersiveArtworkProvider), isTrue);
      expect(container.read(viewingPreferencesProvider).failure, isNull);
    },
  );

  test('an older failed write cannot roll back a newer selection', () async {
    final repository = _ControlledRepository()..read.complete(true);
    final container = createContainer(repository);
    await _settle(container);
    final notifier = container.read(immersiveArtworkProvider.notifier);
    final older = notifier.setEnabled(false);
    final latest = notifier.setEnabled(true);
    repository.writes.first.completion.completeError(
      StateError('synthetic old failure'),
    );
    await _settle(container);
    expect(container.read(immersiveArtworkProvider), isTrue);
    expect(container.read(viewingPreferencesProvider).failure, isNull);
    expect(container.read(viewingPreferencesProvider).isSaving, isTrue);
    expect(repository.writes.map((write) => write.value), [false, true]);
    repository.writes.last.completion.complete();
    await Future.wait([older, latest]);
    expect(container.read(immersiveArtworkProvider), isTrue);
  });

  test(
    'restoration failure keeps the default and allows a later write',
    () async {
      final repository = _ControlledRepository();
      final container = createContainer(repository);
      await _settle(container);
      repository.read.completeError(StateError('synthetic read failure'));
      await _settle(container);
      expect(container.read(immersiveArtworkProvider), isTrue);
      expect(
        container.read(viewingPreferencesProvider).failure,
        ViewingPreferencesFailure.restore,
      );
      final saving = container
          .read(immersiveArtworkProvider.notifier)
          .setEnabled(false);
      repository.writes.single.completion.complete();
      await saving;
      expect(container.read(immersiveArtworkProvider), isFalse);
      expect(container.read(viewingPreferencesProvider).failure, isNull);
    },
  );

  test('replacing a repository ignores the old restoration result', () async {
    final original = _ControlledRepository();
    final replacement = _ControlledRepository();
    final container = createContainer(original);
    await _settle(container);
    container.updateOverrides([
      viewingPreferencesRepositoryProvider.overrideWithValue(replacement),
    ]);
    container.read(immersiveArtworkProvider);
    await _settle(container);
    replacement.read.complete(false);
    await _settle(container);
    original.read.complete(true);
    await _settle(container);
    expect(container.read(immersiveArtworkProvider), isFalse);
  });

  test('a recreated controller restores the previously saved value', () async {
    final repository = _MemoryRepository();
    final first = createContainer(repository);
    await _settle(first);
    await first.read(immersiveArtworkProvider.notifier).setEnabled(false);
    final recreated = createContainer(repository);
    await _settle(recreated);
    expect(recreated.read(immersiveArtworkProvider), isFalse);
  });

  test(
    'disposing a controller releases callers waiting for an old write',
    () async {
      final repository = _ControlledRepository()..read.complete(true);
      final container = ProviderContainer(
        overrides: [
          viewingPreferencesRepositoryProvider.overrideWithValue(repository),
        ],
      );
      container.read(immersiveArtworkProvider);
      await _settle(container);
      final pending = container
          .read(immersiveArtworkProvider.notifier)
          .setEnabled(false);
      container.dispose();
      await pending;
      repository.writes.single.completion.complete();
      await Future<void>.delayed(Duration.zero);
    },
  );
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

final class _ControlledRepository implements ViewingPreferencesRepository {
  final read = Completer<bool?>();
  final writes = <_Write>[];

  @override
  Future<bool?> readImmersiveArtwork() => read.future;

  @override
  Future<void> writeImmersiveArtwork(bool enabled) {
    final write = _Write(enabled);
    writes.add(write);
    return write.completion.future;
  }
}

final class _Write {
  _Write(this.value);

  final bool value;
  final completion = Completer<void>();
}

final class _MemoryRepository implements ViewingPreferencesRepository {
  bool? value;

  @override
  Future<bool?> readImmersiveArtwork() async => value;

  @override
  Future<void> writeImmersiveArtwork(bool enabled) async {
    value = enabled;
  }
}

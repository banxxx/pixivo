import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/settings/application/cache_cleanup_controller.dart';

import '../../support/system_dialog_fakes.dart';

void main() {
  Future<SystemDialogFixture> setup() async {
    final f = SystemDialogFixture();
    addTearDown(f.dispose);
    f.container.listen(cacheCleanupProvider, (_, _) {});
    await f.container.read(historyControllerProvider.notifier).reload();
    return f;
  }

  test(
    'default cache cleanup preserves browsing searches snapshots and downloads',
    () async {
      final f = await setup();
      final controller = f.container.read(cacheCleanupProvider.notifier);
      await controller.clear();
      await controller.clear();
      expect(f.cacheCalls, 1);
      expect(f.history.browsing, hasLength(1));
      expect(f.history.searches, hasLength(1));
      expect(f.history.snapshotClears, 0);
      expect(f.storage.files.deleted, isEmpty);
      expect(f.container.read(cacheCleanupProvider).complete, isTrue);
    },
  );
  test(
    'cache failure stops history and retry performs requested stages once',
    () async {
      final f = await setup();
      f.failCache = true;
      final controller = f.container.read(cacheCleanupProvider.notifier)
        ..includeHistory(true);
      await controller.clear();
      expect(f.history.clears, 0);
      expect(
        f.container.read(cacheCleanupProvider).error,
        CacheCleanupError.cache,
      );
      controller.includeHistory(false);
      expect(f.container.read(cacheCleanupProvider).includeHistory, isTrue);
      f.failCache = false;
      await controller.clear();
      expect(f.cacheCalls, 2);
      expect(f.history.clears, 1);
      expect(f.history.browsing, isEmpty);
      expect(f.history.searches, hasLength(1));
      expect(f.container.read(cacheCleanupProvider).complete, isTrue);
    },
  );
  test(
    'partial failure retries only history and never repeats cache cleanup',
    () async {
      final f = await setup();
      f.history.fail = true;
      final controller = f.container.read(cacheCleanupProvider.notifier)
        ..includeHistory(true);
      await controller.clear();
      expect(f.container.read(cacheCleanupProvider).cacheDone, isTrue);
      expect(
        f.container.read(cacheCleanupProvider).error,
        CacheCleanupError.history,
      );
      f.history.fail = false;
      await controller.clear();
      expect(f.cacheCalls, 1);
      expect(f.history.clears, 2);
      expect(f.container.read(cacheCleanupProvider).complete, isTrue);
    },
  );
  test(
    'pending cache suppresses duplicate submission and option changes',
    () async {
      final f = await setup();
      f.cacheGate = Completer();
      final controller = f.container.read(cacheCleanupProvider.notifier);
      final pending = controller.clear();
      controller.includeHistory(true);
      await controller.clear();
      expect(f.cacheCalls, 1);
      expect(f.container.read(cacheCleanupProvider).includeHistory, isFalse);
      f.cacheGate!.complete();
      await pending;
      expect(f.history.clears, 0);
    },
  );
  test(
    'switch before confirmation expires the old dialog without writes',
    () async {
      final f = await setup();
      f.container.read(dialogAccountProvider.notifier).change();
      await f.container.read(cacheCleanupProvider.notifier).clear();
      expect(f.cacheCalls, 0);
      expect(
        f.container.read(cacheCleanupProvider).error,
        CacheCleanupError.expired,
      );
    },
  );
  test(
    'switch during cache cleanup never starts history or claims success',
    () async {
      final f = await setup();
      f.cacheGate = Completer();
      final controller = f.container.read(cacheCleanupProvider.notifier)
        ..includeHistory(true);
      final pending = controller.clear();
      f.container.read(dialogAccountProvider.notifier).change();
      f.cacheGate!.complete();
      await pending;
      expect(f.history.clears, 0);
      expect(
        f.container.read(cacheCleanupProvider).error,
        CacheCleanupError.expired,
      );
      expect(f.container.read(cacheCleanupProvider).complete, isFalse);
    },
  );
  test('switch during history cleanup discards late completion', () async {
    final f = await setup();
    f.history.gate = Completer();
    final controller = f.container.read(cacheCleanupProvider.notifier)
      ..includeHistory(true);
    final pending = controller.clear();
    for (var i = 0; i < 20 && f.history.clears == 0; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(f.history.clears, 1);
    f.container.read(dialogAccountProvider.notifier).change();
    f.history.gate!.complete();
    await pending;
    expect(f.container.read(cacheCleanupProvider).complete, isFalse);
    expect(
      f.container.read(cacheCleanupProvider).error,
      CacheCleanupError.expired,
    );
  });
  test(
    'disposing the dialog while a stage completes does not publish',
    () async {
      final f = SystemDialogFixture();
      f.container.listen(cacheCleanupProvider, (_, _) {});
      f.cacheGate = Completer();
      final pending = f.container.read(cacheCleanupProvider.notifier).clear();
      f.dispose();
      f.cacheGate!.complete();
      await pending;
      expect(f.history.clears, 0);
    },
  );
}

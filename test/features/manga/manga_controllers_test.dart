import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';

import '../../support/manga_fakes.dart';

Future<void> drain() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

MangaReadingProgress progress(int page) => MangaReadingProgress(
  artwork: demoMangaDetails.first.artwork,
  pageIndex: page,
  pageCount: 4,
  updatedAt: DateTime.utc(2026, 12, 4, 0, 0, page),
);

void main() {
  late ProviderContainer container;
  late FakeMangaRepository remote;
  late FakeMangaReadingRepository local;
  setUp(() {
    remote = FakeMangaRepository();
    local = FakeMangaReadingRepository();
    container = ProviderContainer(
      overrides: [
        mangaRepositoryProvider.overrideWithValue(remote),
        mangaReadingRepositoryProvider.overrideWithValue(local),
        currentUserIdProvider.overrideWithValue('synthetic-reader'),
      ],
    );
  });
  tearDown(() => container.dispose());

  test('reading restoration finishes before progress writes', () async {
    local.readGate = Completer();
    container.read(mangaReadingProvider);
    expect(
      await container.read(mangaReadingProvider.notifier).record(progress(2)),
      isFalse,
    );
    expect(local.writes, isEmpty);
    local.readGate!.complete(MangaReadingLibrary(entries: [progress(1)]));
    await drain();
    expect(
      container.read(mangaReadingProvider).library!.entries.single.pageIndex,
      1,
    );
  });
  test(
    'rapid progress writes persist in order and latest value wins',
    () async {
      container.read(mangaReadingProvider);
      await drain();
      local.writeGate = Completer();
      final controller = container.read(mangaReadingProvider.notifier);
      final first = controller.record(progress(1));
      final last = controller.record(progress(3));
      await drain();
      expect(local.writes.map((entry) => entry.pageIndex), [1]);
      local.writeGate!.complete();
      expect(await first, isTrue);
      expect(await last, isTrue);
      expect(local.writes.map((entry) => entry.pageIndex), [1, 3]);
      expect(local.library.entries.single.pageIndex, 3);
    },
  );
  test('failed progress remains in memory for explicit retry', () async {
    container.read(mangaReadingProvider);
    await drain();
    local.failWrite = true;
    final controller = container.read(mangaReadingProvider.notifier);
    expect(await controller.record(progress(2)), isFalse);
    expect(
      container.read(mangaReadingProvider).library!.entries.single.pageIndex,
      2,
    );
    expect(container.read(mangaReadingProvider).unsavedIds, {'demo-chapter-1'});
    local.failWrite = false;
    expect(await controller.record(progress(2)), isTrue);
    expect(container.read(mangaReadingProvider).unsavedIds, isEmpty);
  });
  test('preference failure retains previously effective direction', () async {
    container.read(mangaReadingProvider);
    await drain();
    local.failWrite = true;
    expect(
      await container
          .read(mangaReadingProvider.notifier)
          .savePreferences(
            const MangaReadingPreferences(mode: MangaReadingMode.continuous),
          ),
      isFalse,
    );
    expect(
      container.read(mangaReadingProvider).library!.preferences.mode,
      MangaReadingMode.rightToLeft,
    );
  });
  test('late reading restoration cannot populate another account', () async {
    local.readGate = Completer();
    container.read(mangaReadingProvider);
    await drain();
    final oldGate = local.readGate!;
    final replacement = FakeMangaReadingRepository();
    container.updateOverrides([
      mangaRepositoryProvider.overrideWithValue(remote),
      mangaReadingRepositoryProvider.overrideWithValue(replacement),
      currentUserIdProvider.overrideWithValue('synthetic-reader'),
    ]);
    container.read(mangaReadingProvider);
    await drain();
    oldGate.complete(MangaReadingLibrary(entries: [progress(3)]));
    await drain();
    expect(container.read(mangaReadingProvider).library!.entries, isEmpty);
  });
  test(
    'switching account discards queued progress and late completion',
    () async {
      container.read(mangaReadingProvider);
      await drain();
      local.writeGate = Completer();
      final controller = container.read(mangaReadingProvider.notifier);
      final first = controller.record(progress(1));
      final second = controller.record(progress(2));
      await drain();
      final replacement = FakeMangaReadingRepository();
      container.updateOverrides([
        mangaRepositoryProvider.overrideWithValue(remote),
        mangaReadingRepositoryProvider.overrideWithValue(replacement),
        currentUserIdProvider.overrideWithValue('synthetic-reader'),
      ]);
      container.read(mangaReadingProvider);
      await drain();
      local.writeGate!.complete();
      expect(await first, isFalse);
      expect(await second, isFalse);
      expect(replacement.writes, isEmpty);
      expect(local.writes.length, 1);
      expect(container.read(mangaReadingProvider).library!.entries, isEmpty);
    },
  );
  test(
    'duplicate watch taps cause one write and shared shelf refresh',
    () async {
      final subscription = container.listen(mangaWatchlistProvider, (_, _) {});
      addTearDown(subscription.close);
      container.read(mangaWatchProvider('demo-manga'));
      container.read(mangaWatchlistProvider);
      await drain();
      remote.writeGate = Completer();
      final controller = container.read(
        mangaWatchProvider('demo-manga').notifier,
      );
      final first = controller.setWatching(true);
      expect(await controller.setWatching(true), isFalse);
      expect(remote.writes, 1);
      remote.writeGate!.complete();
      expect(await first, isTrue);
      await drain();
      expect(container.read(mangaWatchProvider('demo-manga')).watching, isTrue);
      expect(
        container.read(mangaWatchlistProvider).items.single.id,
        'demo-manga',
      );
    },
  );
  test(
    'lost watch response is confirmed with read without another POST',
    () async {
      container.read(mangaWatchProvider('demo-manga'));
      await drain();
      remote.lostResponse = true;
      expect(
        await container
            .read(mangaWatchProvider('demo-manga').notifier)
            .setWatching(true),
        isTrue,
      );
      expect(remote.writes, 1);
      expect(container.read(mangaWatchProvider('demo-manga')).watching, isTrue);
    },
  );
  test('failed verification locks writes until read succeeds', () async {
    container.read(mangaWatchProvider('demo-manga'));
    await drain();
    remote.failVerification = true;
    final controller = container.read(
      mangaWatchProvider('demo-manga').notifier,
    );
    expect(await controller.setWatching(true), isFalse);
    expect(
      container.read(mangaWatchProvider('demo-manga')).needsVerification,
      isTrue,
    );
    expect(await controller.setWatching(false), isFalse);
    expect(remote.writes, 1);
    remote.failVerification = false;
    await controller.verify();
    expect(
      container.read(mangaWatchProvider('demo-manga')).needsVerification,
      isFalse,
    );
    expect(container.read(mangaWatchProvider('demo-manga')).watching, isTrue);
  });
  test('permission failure retains confirmed remote watch state', () async {
    container.read(mangaWatchProvider('demo-manga'));
    await drain();
    remote.failWrite = true;
    expect(
      await container
          .read(mangaWatchProvider('demo-manga').notifier)
          .setWatching(true),
      isFalse,
    );
    final state = container.read(mangaWatchProvider('demo-manga'));
    expect(state.watching, isFalse);
    expect(state.needsVerification, isFalse);
    expect(state.failure, isNotNull);
  });
  test(
    'watch removal preserves local reading and clears remote shelf',
    () async {
      remote.watching = true;
      local.library = MangaReadingLibrary(entries: [progress(2)]);
      container.read(mangaReadingProvider);
      container.read(mangaWatchProvider('demo-manga'));
      container.read(mangaWatchlistProvider);
      await drain();
      await container
          .read(mangaWatchProvider('demo-manga').notifier)
          .setWatching(false);
      await drain();
      expect(
        container.read(mangaReadingProvider).library!.entries.single.pageIndex,
        2,
      );
      expect(container.read(mangaWatchlistProvider).items, isEmpty);
    },
  );
  test('late watch write cannot update another account', () async {
    container.dispose();
    container = ProviderContainer(
      overrides: [
        mangaRepositoryProvider.overrideWithValue(remote),
        mangaReadingRepositoryProvider.overrideWithValue(local),
        currentUserIdProvider.overrideWithValue('synthetic-reader'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-old',
            accountEpoch: 1,
          ),
        ),
      ],
    );
    container.read(mangaWatchProvider('demo-manga'));
    await drain();
    remote.writeGate = Completer();
    final pending = container
        .read(mangaWatchProvider('demo-manga').notifier)
        .setWatching(true);
    container.updateOverrides([
      mangaRepositoryProvider.overrideWithValue(remote),
      mangaReadingRepositoryProvider.overrideWithValue(local),
      currentUserIdProvider.overrideWithValue('synthetic-reader'),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(
          accountScope: 'synthetic-new',
          accountEpoch: 2,
        ),
      ),
    ]);
    container.read(mangaWatchProvider('demo-manga'));
    await drain();
    remote.writeGate!.complete();
    expect(await pending, isFalse);
    expect(container.read(mangaWatchProvider('demo-manga')).watching, isFalse);
  });
  test('series ignores late refresh response', () async {
    final subscription = container.listen(
      mangaSeriesProvider('demo-manga'),
      (_, _) {},
    );
    addTearDown(subscription.close);
    remote.readGate = Completer<MangaSeriesPage>();
    await drain();
    final old = remote.readGate!;
    remote.readGate = null;
    await container.read(mangaSeriesProvider('demo-manga').notifier).refresh();
    remote.failRead = true;
    old.complete(
      MangaSeriesPage(
        series: const MangaSeries(id: 'wrong', title: '迟到响应'),
        chapters: remote.page().chapters,
      ),
    );
    await drain();
    expect(
      container.read(mangaSeriesProvider('demo-manga')).series!.id,
      'demo-manga',
    );
  });
}

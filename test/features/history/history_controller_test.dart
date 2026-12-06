import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/history/domain/history_repository.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../support/artwork_scenarios.dart';

void main() {
  final first = artworkScenarios()[0].artwork;
  final second = artworkScenarios()[1].artwork;
  final now = DateTime.utc(2026, 12, 4);

  ProviderContainer create({HistoryRepository? repository}) {
    final container = ProviderContainer(
      overrides: [
        historyRepositoryProvider.overrideWithValue(repository),
        historyClockProvider.overrideWithValue(() => now),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-one',
            accountEpoch: 1,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(historyControllerProvider);
    return container;
  }

  test(
    'memory history records most recent visits and removes stale relations',
    () async {
      final container = create();
      final controller = container.read(historyControllerProvider.notifier);
      await controller.recordArtwork(first.withBookmark(true));
      await controller.recordArtwork(second);
      await controller.recordArtwork(first.withBookmark(true));
      final entries = container.read(historyControllerProvider).browsing;
      expect(entries.map((entry) => entry.artwork.id), [first.id, second.id]);
      expect(entries.first.visitedAt, now);
      expect(entries.first.artwork.isBookmarked, isNull);
      expect(entries.first.artwork.artist.isFollowed, isNull);
    },
  );

  test('search normalization deduplicates by word and kind', () async {
    final container = create();
    final controller = container.read(historyControllerProvider.notifier);
    await controller.recordSearch('  合成   风景 ');
    await controller.recordSearch('合成 风景', kind: SearchHistoryKind.artists);
    await controller.recordSearch('合成\n风景');
    await controller.recordSearch('  ');
    final entries = container.read(historyControllerProvider).searches;
    expect(entries, hasLength(2));
    expect(entries.map((entry) => entry.word), ['合成 风景', '合成 风景']);
    expect(entries.map((entry) => entry.kind), [
      SearchHistoryKind.artworks,
      SearchHistoryKind.artists,
    ]);
  });

  test(
    'recording switches preserve records and stop future additions',
    () async {
      final container = create();
      final controller = container.read(historyControllerProvider.notifier);
      await controller.recordArtwork(first);
      await controller.recordSearch('保留');
      await controller.setRecording(browsing: false);
      await controller.setRecording(search: false);
      await controller.recordArtwork(second);
      await controller.recordSearch('忽略');
      final state = container.read(historyControllerProvider);
      expect(state.browsing.single.artwork.id, first.id);
      expect(state.searches.single.word, '保留');
      expect(state.preferences.browsingEnabled, isFalse);
      expect(state.preferences.searchEnabled, isFalse);
      await controller.setRecording(search: true);
      await controller.recordSearch('继续');
      expect(
        container.read(historyControllerProvider).searches.first.word,
        '继续',
      );
    },
  );

  test('remove and clear actions affect their own history', () async {
    final container = create();
    final controller = container.read(historyControllerProvider.notifier);
    await controller.recordArtwork(first);
    await controller.recordArtwork(second);
    await controller.recordSearch('一');
    await controller.recordSearch('二');
    await controller.removeArtwork(first.id);
    await controller.removeSearch(
      container.read(historyControllerProvider).searches.last,
    );
    expect(
      container.read(historyControllerProvider).browsing.single.artwork.id,
      second.id,
    );
    expect(container.read(historyControllerProvider).searches.single.word, '二');
    await controller.clearBrowsing();
    expect(container.read(historyControllerProvider).browsing, isEmpty);
    expect(container.read(historyControllerProvider).searches, hasLength(1));
    await controller.clearSearches();
    expect(container.read(historyControllerProvider).searches, isEmpty);
  });

  test('scope changes synchronously remove old visible history', () async {
    final container = create();
    final controller = container.read(historyControllerProvider.notifier);
    await controller.recordArtwork(first);
    await controller.recordSearch('旧账号');
    container.updateOverrides([
      historyRepositoryProvider.overrideWithValue(null),
      historyClockProvider.overrideWithValue(() => now),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(
          accountScope: 'synthetic-two',
          accountEpoch: 2,
        ),
      ),
    ]);
    final state = container.read(historyControllerProvider);
    expect(state.browsing, isEmpty);
    expect(state.searches, isEmpty);
  });

  test('restoration is serialized before an early recording change', () async {
    final repository = _Repository()
      ..preferences = const HistoryPreferences(searchEnabled: false)
      ..readGate = Completer<void>();
    final container = create(repository: repository);
    final controller = container.read(historyControllerProvider.notifier);
    final change = controller.setRecording(browsing: false);
    await _settle(container);
    expect(repository.preferenceWrites, isEmpty);
    repository.readGate!.complete();
    repository.readGate = null;
    await change;
    final state = container.read(historyControllerProvider);
    expect(state.preferences.browsingEnabled, isFalse);
    expect(state.preferences.searchEnabled, isFalse);
    expect(state.isLoading, isFalse);
    expect(state.isSaving, isFalse);
  });

  test(
    'queued writes serialize and latest success clears an earlier failure',
    () async {
      final repository = _Repository();
      final container = create(repository: repository);
      await _settle(container);
      repository.writeGate = Completer<void>();
      repository.failNextWrite = true;
      final controller = container.read(historyControllerProvider.notifier);
      final firstWrite = controller.recordSearch('失败');
      final secondWrite = controller.recordSearch('成功');
      await _settle(container);
      expect(repository.searchWrites, ['失败']);
      repository.writeGate!.complete();
      repository.writeGate = null;
      await Future.wait([firstWrite, secondWrite]);
      expect(repository.searchWrites, ['失败', '成功']);
      final state = container.read(historyControllerProvider);
      expect(state.searches.single.word, '成功');
      expect(state.error, isNull);
      expect(state.isSaving, isFalse);
    },
  );

  test('failed write keeps existing data and supports retry', () async {
    final repository = _Repository();
    final container = create(repository: repository);
    final controller = container.read(historyControllerProvider.notifier);
    await controller.recordSearch('已有');
    repository.failNextWrite = true;
    await controller.recordSearch('待写');
    expect(
      container.read(historyControllerProvider).searches.single.word,
      '已有',
    );
    expect(
      container.read(historyControllerProvider).error?.kind,
      AppFailureKind.storage,
    );
    await controller.recordSearch('待写');
    expect(container.read(historyControllerProvider).searches.first.word, '待写');
    expect(container.read(historyControllerProvider).error, isNull);
  });

  test('failed restoration reports error and reload recovers', () async {
    final repository = _Repository()..failReads = true;
    final container = create(repository: repository);
    await _settle(container);
    expect(
      container.read(historyControllerProvider).error?.kind,
      AppFailureKind.storage,
    );
    expect(container.read(historyControllerProvider).isLoading, isFalse);
    repository.failReads = false;
    await container.read(historyControllerProvider.notifier).reload();
    expect(container.read(historyControllerProvider).error, isNull);
  });

  test('account switch releases pending calls and discards old read', () async {
    final oldRepository = _Repository()..readGate = Completer<void>();
    final nextRepository = _Repository()
      ..preferences = const HistoryPreferences(browsingEnabled: false);
    final container = create(repository: oldRepository);
    final pending = container
        .read(historyControllerProvider.notifier)
        .recordSearch('旧账号');
    await _settle(container);
    container.updateOverrides([
      historyRepositoryProvider.overrideWithValue(nextRepository),
      historyClockProvider.overrideWithValue(() => now),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(
          accountScope: 'synthetic-two',
          accountEpoch: 2,
        ),
      ),
    ]);
    container.read(historyControllerProvider);
    await pending;
    oldRepository.readGate!.complete();
    await _settle(container);
    expect(oldRepository.searchWrites, isEmpty);
    expect(
      container.read(historyControllerProvider).preferences.browsingEnabled,
      isFalse,
    );
    expect(container.read(historyControllerProvider).searches, isEmpty);
  });

  test(
    'account switch during preference read never starts its old write',
    () async {
      final repository = _Repository();
      final container = create(repository: repository);
      await _settle(container);
      repository.readGate = Completer<void>();
      final pending = container
          .read(historyControllerProvider.notifier)
          .setRecording(search: false);
      await _settle(container);
      container.updateOverrides([
        historyRepositoryProvider.overrideWithValue(null),
        historyClockProvider.overrideWithValue(() => now),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-two',
            accountEpoch: 2,
          ),
        ),
      ]);
      container.read(historyControllerProvider);
      await pending;
      repository.readGate!.complete();
      await _settle(container);
      expect(repository.preferenceWrites, isEmpty);
      expect(
        container.read(historyControllerProvider).preferences.searchEnabled,
        isTrue,
      );
    },
  );

  test(
    'privacy pauses both histories while retaining per-account preferences',
    () async {
      final c = create();
      final history = c.read(historyControllerProvider.notifier);
      await history.recordArtwork(first);
      await history.recordSearch('retained');
      await history.setRecording(search: false);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(privacyMode: true));
      await history.recordArtwork(second);
      await history.recordSearch('skipped');
      await history.setRecording(search: true);
      expect(
        c.read(historyControllerProvider).browsing.single.artwork.id,
        first.id,
      );
      expect(
        c.read(historyControllerProvider).searches.single.word,
        'retained',
      );
      expect(
        c.read(historyControllerProvider).preferences.searchEnabled,
        isFalse,
      );
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences());
      await history.recordArtwork(second);
      await history.recordSearch('still disabled');
      expect(c.read(historyControllerProvider).browsing, hasLength(2));
      expect(c.read(historyControllerProvider).searches, hasLength(1));
    },
  );

  test('queued and in-flight writes stay discarded after privacy is switched off again', () async {
    final repository = _Repository();
    final c = create(repository: repository);
    await _settle(c);
    repository.writeGate = Completer<void>();
    final history = c.read(historyControllerProvider.notifier);
    final active = history.recordSearch('active');
    final queued = history.recordArtwork(first);
    await _settle(c);
    expect(repository.searchWrites, ['active']);
    await c
        .read(appPreferencesProvider.notifier)
        .update(const AppPreferences(privacyMode: true));
    await c
        .read(appPreferencesProvider.notifier)
        .update(const AppPreferences());
    repository.writeGate!.complete();
    await Future.wait([active, queued]);
    expect(repository.searches, isEmpty);
    expect(repository.browsing, isEmpty);
    await history.recordSearch('later');
    expect(repository.searches.single.word, 'later');
  });

  test('privacy remains active when account scope changes', () async {
    final c = create();
    await c
        .read(appPreferencesProvider.notifier)
        .update(const AppPreferences(privacyMode: true));
    c.updateOverrides([
      historyRepositoryProvider.overrideWithValue(null),
      historyClockProvider.overrideWithValue(() => now),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(
          accountScope: 'synthetic-next',
          accountEpoch: 2,
        ),
      ),
    ]);
    await c.read(historyControllerProvider.notifier).recordSearch('skipped');
    expect(c.read(historyControllerProvider).searches, isEmpty);
    expect(c.read(appPreferencesProvider).value.privacyMode, isTrue);
  });

  test('clearing snapshots leaves history and preferences available', () async {
    final repository = _Repository();
    final container = create(repository: repository);
    final controller = container.read(historyControllerProvider.notifier);
    await controller.recordSearch('保留');
    await controller.setRecording(browsing: false);
    await controller.clearSnapshots();
    expect(repository.snapshotClears, 1);
    expect(
      container.read(historyControllerProvider).searches.single.word,
      '保留',
    );
    expect(
      container.read(historyControllerProvider).preferences.browsingEnabled,
      isFalse,
    );
  });
}

Future<void> _settle(ProviderContainer container) async {
  for (var count = 0; count < 8; count++) {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
  }
}

class _Repository implements HistoryRepository {
  HistoryPreferences preferences = const HistoryPreferences();
  final List<HistoryEntry> browsing = [];
  final List<SearchHistoryEntry> searches = [];
  final List<String> searchWrites = [];
  final List<HistoryPreferences> preferenceWrites = [];
  Completer<void>? readGate;
  Completer<void>? writeGate;
  bool failReads = false;
  bool failNextWrite = false;
  int snapshotClears = 0;

  @override
  Future<HistoryPreferences> readPreferences() async {
    await readGate?.future;
    if (failReads) throw StateError('synthetic read failure');
    return preferences;
  }

  @override
  Future<void> writePreferences(HistoryPreferences value) async {
    preferenceWrites.add(value);
    preferences = value;
  }

  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async => List.of(browsing);

  @override
  Future<void> recordArtwork(
    HistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {
    if (!preferences.browsingEnabled || shouldWrite?.call() == false) return;
    browsing.removeWhere((item) => item.artwork.id == entry.artwork.id);
    browsing.insert(0, entry);
  }

  @override
  Future<void> removeArtwork(String id) async =>
      browsing.removeWhere((entry) => entry.artwork.id == id);

  @override
  Future<void> clearBrowsing() async => browsing.clear();

  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async =>
      List.of(searches);

  @override
  Future<void> recordSearch(
    SearchHistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {
    searchWrites.add(entry.word);
    await writeGate?.future;
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('synthetic write failure');
    }
    if (!preferences.searchEnabled || shouldWrite?.call() == false) return;
    searches.removeWhere(
      (item) => item.word == entry.word && item.kind == entry.kind,
    );
    searches.insert(0, entry);
  }

  @override
  Future<void> removeSearch(SearchHistoryEntry entry) async =>
      searches.removeWhere(
        (item) => item.word == entry.word && item.kind == entry.kind,
      );

  @override
  Future<void> clearSearches() async => searches.clear();

  @override
  Future<void> clearSnapshots() async => snapshotClears++;
}

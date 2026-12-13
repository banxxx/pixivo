import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

/// App composition supplies storage. Isolated previews keep data in memory.
final historyRepositoryProvider = Provider<HistoryRepository?>((ref) => null);

final historyRecordingAllowedProvider = Provider<bool>(
  (ref) => ref.watch(appPreferencesProvider).historyRecordingAllowed,
);

final historyClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Page hints exist only for this demo session, never in stored history.
final samplePagesProvider = NotifierProvider<SamplePages, Map<String, int>>(
  SamplePages.new,
);

class SamplePages extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    if (!ref.watch(demoInteractionsProvider)) {
      return const {};
    }
    ref.watch(artworkAccountScopeProvider);
    ref.watch(historyRecordingAllowedProvider);
    ref.listen(historyControllerProvider, (_, next) {
      if (next.isLoading || next.error != null) {
        return;
      }
      final ids = next.browsing.map((item) => item.artwork.id).toSet();
      state = {
        for (final entry in state.entries)
          if (ids.contains(entry.key) && next.preferences.browsingEnabled)
            entry.key: entry.value,
      };
    });
    return const {};
  }

  void remember(String id, int index) {
    if (!ref.read(demoInteractionsProvider) ||
        !ref.read(historyRecordingAllowedProvider)) {
      return;
    }
    final history = ref.read(historyControllerProvider);
    if (!history.preferences.browsingEnabled ||
        !history.browsing.any((item) => item.artwork.id == id)) {
      return;
    }
    state = {...state, id: index};
  }
}

final historyControllerProvider =
    NotifierProvider<HistoryController, HistoryState>(HistoryController.new);

final class HistoryState {
  HistoryState({
    List<HistoryEntry> browsing = const [],
    List<SearchHistoryEntry> searches = const [],
    this.preferences = const HistoryPreferences(),
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  }) : browsing = List.unmodifiable(browsing),
       searches = List.unmodifiable(searches);

  final List<HistoryEntry> browsing;
  final List<SearchHistoryEntry> searches;
  final HistoryPreferences preferences;
  final bool isLoading;
  final bool isSaving;
  final AppFailure? error;

  HistoryState copyWith({
    List<HistoryEntry>? browsing,
    List<SearchHistoryEntry>? searches,
    HistoryPreferences? preferences,
    bool? isLoading,
    bool? isSaving,
    AppFailure? error,
    bool clearError = false,
  }) => HistoryState(
    browsing: browsing ?? this.browsing,
    searches: searches ?? this.searches,
    preferences: preferences ?? this.preferences,
    isLoading: isLoading ?? this.isLoading,
    isSaving: isSaving ?? this.isSaving,
    error: clearError ? null : error ?? this.error,
  );
}

final class HistoryRemovalResult {
  HistoryRemovalResult({
    required Iterable<String> removed,
    required Iterable<String> failed,
    required this.cancelled,
  }) : removed = Set.unmodifiable(removed),
       failed = Set.unmodifiable(failed);
  final Set<String> removed, failed;
  final bool cancelled;
}

final class HistoryController extends Notifier<HistoryState> {
  late HistoryRepository _repository;
  HistoryRepository? _injectedRepository;
  late ArtworkAccountScope _scope;
  Future<void> _tail = Future.value();
  final Set<Completer<void>> _pending = {};
  int _generation = 0;
  int _recordingGeneration = 0;
  int get generation => _generation;

  @override
  HistoryState build() {
    final repository = ref.watch(historyRepositoryProvider);
    _injectedRepository = repository;
    _scope = ref.watch(artworkAccountScopeProvider);
    _repository = repository ?? _MemoryHistoryRepository();
    final generation = ++_generation;
    // Listen without rebuilding: app privacy changes must not replace the
    // memory repository or discard this account's saved recording choices.
    ref.listen(appPreferencesProvider, (previous, preferences) {
      if (!preferences.historyRecordingAllowed) _recordingGeneration++;
    });
    _releasePending();
    _tail = Future.value();
    ref.onDispose(() {
      _generation++;
      _releasePending();
    });
    if (repository != null) {
      final scope = _scope;
      _tail = _tail.then((_) async {
        if (!_isCurrent(generation, scope)) return;
        try {
          await _read(repository, generation, scope);
        } on RequestCancelled {
          // The owning account or storage session has been replaced.
        } catch (error) {
          if (_isCurrent(generation, scope)) {
            state = state.copyWith(error: _failure(error));
          }
        } finally {
          if (_isCurrent(generation, scope)) {
            state = state.copyWith(isLoading: false);
          }
        }
      });
    }
    return HistoryState(isLoading: repository != null);
  }

  Future<void> reload() => _enqueue((_) async {}, loading: true);

  Future<void> recordArtwork(Artwork artwork) {
    if (!ref.read(historyRecordingAllowedProvider)) return Future.value();
    final entry = HistoryEntry(
      artwork: artwork,
      visitedAt: ref.read(historyClockProvider)(),
    );
    final allowed = _recordingGuard();
    return _enqueue((repository) async {
      if (allowed()) {
        await repository.recordArtwork(entry, shouldWrite: allowed);
      }
    });
  }

  Future<void> recordSearch(
    String word, {
    SearchHistoryKind kind = SearchHistoryKind.artworks,
  }) {
    final normalized = word.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty || !ref.read(historyRecordingAllowedProvider)) {
      return Future.value();
    }
    final entry = SearchHistoryEntry(
      word: normalized,
      kind: kind,
      searchedAt: ref.read(historyClockProvider)(),
    );
    final allowed = _recordingGuard();
    return _enqueue((repository) async {
      if (allowed()) await repository.recordSearch(entry, shouldWrite: allowed);
    });
  }

  bool Function() _recordingGuard() {
    final generation = _generation;
    final recordingGeneration = _recordingGeneration;
    final scope = _scope;
    return () =>
        _isCurrent(generation, scope) &&
        recordingGeneration == _recordingGeneration &&
        ref.read(historyRecordingAllowedProvider);
  }

  Future<void> removeArtwork(String artworkId) =>
      _enqueue((repository) => repository.removeArtwork(artworkId));

  /// Local deletion is idempotent. Continue independent items and return exact
  /// outcomes so refresh errors cannot cause already removed IDs to be retried.
  Future<HistoryRemovalResult> removeArtworks(
    Iterable<String> artworkIds,
  ) async {
    final ids = artworkIds.toSet();
    final generation = _generation, scope = _scope;
    final removed = <String>{}, failed = <String>{};
    final snapshots = {for (final e in state.browsing) e.artwork.id: e};
    AppFailure? failure;
    await _enqueue((repository) async {
      for (final id in ids) {
        if (!_isCurrent(generation, scope)) return;
        try {
          await repository.removeArtwork(id);
          if (!_isCurrent(generation, scope)) return;
          removed.add(id);
          state = state.copyWith(
            browsing: state.browsing
                .where((entry) => entry.artwork.id != id)
                .toList(),
          );
        } on RequestCancelled {
          rethrow;
        } catch (error) {
          if (!_isCurrent(generation, scope)) return;
          failed.add(id);
          failure ??= _failure(error);
        }
      }
    });
    final cancelled = !_isCurrent(generation, scope);
    if (!cancelled && failed.isNotEmpty) {
      final present = state.browsing.map((e) => e.artwork.id).toSet();
      state = state.copyWith(
        error: failure,
        browsing: [
          ...state.browsing,
          for (final id in failed)
            if (!present.contains(id) && snapshots[id] != null) snapshots[id]!,
        ],
      );
    }
    return HistoryRemovalResult(
      removed: removed,
      failed: {...failed, ...ids.difference(removed).difference(failed)},
      cancelled: cancelled,
    );
  }

  Future<void> removeSearch(SearchHistoryEntry entry) =>
      _enqueue((repository) => repository.removeSearch(entry));

  Future<void> clearBrowsing() =>
      _enqueue((repository) => repository.clearBrowsing());

  /// A composite cleanup must not mistake cancellation for successful deletion.
  Future<bool> clearBrowsingWithResult() async {
    var success = false;
    await _enqueue(
      (repository) => repository.clearBrowsing(),
      onOutcome: (value) => success = value,
    );
    return success;
  }

  Future<void> clearSearches() =>
      _enqueue((repository) => repository.clearSearches());

  Future<void> clearSnapshots() async {
    await clearSnapshotsWithResult();
  }

  Future<bool> clearSnapshotsWithResult() async {
    final generation = _generation;
    final scope = _scope;
    var success = false;
    await _enqueue((repository) async {
      await repository.clearSnapshots();
      if (!_isCurrent(generation, scope)) return;
      ref.invalidate(artworkProvider);
      ref.invalidate(artworkFeedProvider);
    }, onOutcome: (value) => success = value);
    return success && _isCurrent(generation, scope);
  }

  Future<void> setRecording({bool? browsing, bool? search}) {
    if (!ref.read(historyRecordingAllowedProvider)) return Future.value();
    final generation = _generation;
    final scope = _scope;
    return _enqueue((repository) async {
      final current = await repository.readPreferences();
      if (!_isCurrent(generation, scope) ||
          !ref.read(historyRecordingAllowedProvider)) {
        return;
      }
      await repository.writePreferences(
        HistoryPreferences(
          browsingEnabled: browsing ?? current.browsingEnabled,
          searchEnabled: search ?? current.searchEnabled,
        ),
      );
    });
  }

  Future<void> _enqueue(
    Future<void> Function(HistoryRepository) operation, {
    bool loading = false,
    void Function(bool)? onOutcome,
  }) {
    final generation = _generation;
    final scope = _scope;
    final repository = _repository;
    if (!_isCurrent(generation, scope)) return Future.value();
    final completion = Completer<void>();
    _pending.add(completion);
    state = state.copyWith(
      isLoading: loading || state.isLoading,
      isSaving: true,
      clearError: true,
    );
    _tail = _tail.then((_) async {
      var success = false;
      try {
        if (!_isCurrent(generation, scope)) return;
        state = state.copyWith(clearError: true);
        await operation(repository);
        if (!_isCurrent(generation, scope)) return;
        await _read(repository, generation, scope);
        success = _isCurrent(generation, scope);
      } on RequestCancelled {
        // Cancellation never becomes a storage failure in the new account.
      } catch (error) {
        if (_isCurrent(generation, scope)) {
          state = state.copyWith(error: _failure(error));
        }
      } finally {
        onOutcome?.call(success);
        if (_isCurrent(generation, scope)) {
          _pending.remove(completion);
          state = state.copyWith(
            isLoading: false,
            isSaving: _pending.isNotEmpty,
          );
        }
        if (!completion.isCompleted) completion.complete();
      }
    });
    return completion.future;
  }

  Future<void> _read(
    HistoryRepository repository,
    int generation,
    ArtworkAccountScope scope,
  ) async {
    final preferences = await repository.readPreferences();
    if (!_isCurrent(generation, scope)) return;
    final browsing = await repository.readBrowsingHistory();
    if (!_isCurrent(generation, scope)) return;
    final searches = await repository.readSearchHistory();
    if (!_isCurrent(generation, scope)) return;
    state = state.copyWith(
      preferences: preferences,
      browsing: browsing,
      searches: searches,
      clearError: true,
    );
  }

  bool _isCurrent(int generation, ArtworkAccountScope scope) =>
      ref.mounted &&
      generation == _generation &&
      scope == ref.read(artworkAccountScopeProvider) &&
      identical(_injectedRepository, ref.read(historyRepositoryProvider));

  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(AppFailureKind.storage);

  void _releasePending() {
    for (final completion in _pending) {
      if (!completion.isCompleted) completion.complete();
    }
    _pending.clear();
  }
}

final class _MemoryHistoryRepository implements HistoryRepository {
  HistoryPreferences _preferences = const HistoryPreferences();
  final List<HistoryEntry> _browsing = [];
  final List<SearchHistoryEntry> _searches = [];

  @override
  Future<HistoryPreferences> readPreferences() async => _preferences;

  @override
  Future<void> writePreferences(HistoryPreferences preferences) async {
    _preferences = preferences;
  }

  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async =>
      List.unmodifiable(_browsing);

  @override
  Future<void> recordArtwork(
    HistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {
    if (!_preferences.browsingEnabled || shouldWrite?.call() == false) return;
    _browsing.removeWhere((item) => item.artwork.id == entry.artwork.id);
    final artwork = entry.artwork;
    _browsing.insert(
      0,
      HistoryEntry(
        artwork: Artwork(
          id: artwork.id,
          title: artwork.title,
          artist: Artist(
            id: artwork.artist.id,
            name: artwork.artist.name,
            avatarUrl: artwork.artist.avatarUrl,
          ),
          images: artwork.images,
          kind: artwork.kind,
          size: artwork.size,
          pageCount: artwork.pageCount,
          tags: artwork.tags,
          createdAt: artwork.createdAt,
          bookmarkCount: artwork.bookmarkCount,
          viewCount: artwork.viewCount,
          commentCount: artwork.commentCount,
        ),
        visitedAt: entry.visitedAt,
      ),
    );
    if (_browsing.length > 500) _browsing.removeLast();
  }

  @override
  Future<void> removeArtwork(String artworkId) async {
    _browsing.removeWhere((entry) => entry.artwork.id == artworkId);
  }

  @override
  Future<void> clearBrowsing() async => _browsing.clear();

  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async =>
      List.unmodifiable(_searches);

  @override
  Future<void> recordSearch(
    SearchHistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {
    if (!_preferences.searchEnabled || shouldWrite?.call() == false) return;
    _searches.removeWhere(
      (item) => item.word == entry.word && item.kind == entry.kind,
    );
    _searches.insert(0, entry);
    if (_searches.length > 50) _searches.removeLast();
  }

  @override
  Future<void> removeSearch(SearchHistoryEntry entry) async {
    _searches.removeWhere(
      (item) => item.word == entry.word && item.kind == entry.kind,
    );
  }

  @override
  Future<void> clearSearches() async => _searches.clear();

  @override
  Future<void> clearSnapshots() async {}
}

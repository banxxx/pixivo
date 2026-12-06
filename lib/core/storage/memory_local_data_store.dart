import '../errors/app_failure.dart';
import 'local_data_store.dart';

/// The default application test store never opens platform storage.
final class MemoryLocalDataStore implements LocalDataStore {
  final _preferences = <String, LocalHistoryPreferences>{};
  final _contentControls = <String, String>{};
  final _readingStates = <String, Map<String, StoredReadingState>>{};
  final _visits = <String, Map<String, StoredArtworkVisit>>{};
  final _searches = <String, Map<(String, String), StoredSearchEntry>>{};
  final _snapshots = <String, Map<String, StoredSnapshot>>{};
  bool _closed = false;

  void _checkOpen() {
    if (_closed) throw const AppFailure(AppFailureKind.storage);
  }

  @override
  Future<List<StoredReadingState>> readReadingStates(String scope) async {
    _checkOpen();
    return [...?_readingStates[scope]?.values]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<void> writeReadingState(String scope, StoredReadingState value) async {
    _checkOpen();
    final entries = _readingStates.putIfAbsent(scope, () => {});
    if (entries[value.key]?.updatedAt.isAfter(value.updatedAt) == true) return;
    entries[value.key] = value;
    final prefix =
        value.key.startsWith('novel:') || value.key == 'novel-preferences'
        ? 'novel:'
        : 'artwork:';
    final ordered = (await readReadingStates(scope))
        .where((entry) => entry.key.startsWith(prefix));
    for (final entry in ordered.skip(readingProgressLimit)) {
      entries.remove(entry.key);
    }
  }

  @override
  Future<void> removeReadingState(String scope, String key) async {
    _checkOpen();
    _readingStates[scope]?.remove(key);
  }

  @override
  Future<String?> readContentControls(String scope) async {
    _checkOpen();
    return _contentControls[scope];
  }

  @override
  Future<void> writeContentControls(String scope, String payload) async {
    _checkOpen();
    _contentControls[scope] = payload;
  }

  @override
  Future<LocalHistoryPreferences> readPreferences(String scope) async {
    _checkOpen();
    return _preferences[scope] ?? const LocalHistoryPreferences();
  }

  @override
  Future<void> writePreferences(
    String scope,
    LocalHistoryPreferences value,
  ) async {
    _checkOpen();
    _preferences[scope] = value;
  }

  @override
  Future<List<StoredArtworkVisit>> readBrowsingHistory(String scope) async {
    _checkOpen();
    return List.unmodifiable(_sortedVisits(scope));
  }

  List<StoredArtworkVisit> _sortedVisits(String scope) =>
      [...?_visits[scope]?.values]..sort((a, b) {
        final time = b.visitedAt.compareTo(a.visitedAt);
        return time == 0 ? a.artworkId.compareTo(b.artworkId) : time;
      });

  @override
  Future<void> recordArtwork(
    String scope,
    StoredArtworkVisit visit, {
    bool Function()? shouldWrite,
  }) async {
    _checkOpen();
    if (!(_preferences[scope]?.browsingEnabled ?? true) ||
        shouldWrite?.call() == false) {
      return;
    }
    final visits = _visits.putIfAbsent(scope, () => {});
    final previous = visits[visit.artworkId];
    if (previous != null && previous.visitedAt.isAfter(visit.visitedAt)) return;
    visits[visit.artworkId] = visit;
    for (final expired in _sortedVisits(scope).skip(browsingHistoryLimit)) {
      visits.remove(expired.artworkId);
    }
  }

  @override
  Future<void> removeArtwork(String scope, String artworkId) async {
    _checkOpen();
    _visits[scope]?.remove(artworkId);
  }

  @override
  Future<void> clearBrowsing(String scope) async {
    _checkOpen();
    _visits.remove(scope);
  }

  @override
  Future<List<StoredSearchEntry>> readSearchHistory(String scope) async {
    _checkOpen();
    return List.unmodifiable(_sortedSearches(scope));
  }

  List<StoredSearchEntry> _sortedSearches(String scope) =>
      [...?_searches[scope]?.values]..sort((a, b) {
        final time = b.searchedAt.compareTo(a.searchedAt);
        if (time != 0) return time;
        final word = a.word.compareTo(b.word);
        return word == 0 ? a.kind.compareTo(b.kind) : word;
      });

  @override
  Future<void> recordSearch(
    String scope,
    StoredSearchEntry entry, {
    bool Function()? shouldWrite,
  }) async {
    _checkOpen();
    if (entry.word.isEmpty ||
        !(_preferences[scope]?.searchEnabled ?? true) ||
        shouldWrite?.call() == false) {
      return;
    }
    final searches = _searches.putIfAbsent(scope, () => {});
    final key = (entry.word, entry.kind);
    final previous = searches[key];
    if (previous != null && previous.searchedAt.isAfter(entry.searchedAt)) {
      return;
    }
    searches[key] = entry;
    for (final expired in _sortedSearches(scope).skip(searchHistoryLimit)) {
      searches.remove((expired.word, expired.kind));
    }
  }

  @override
  Future<void> removeSearch(String scope, String word, String kind) async {
    _checkOpen();
    _searches[scope]?.remove((normalizeHistoryWord(word), kind));
  }

  @override
  Future<void> clearSearches(String scope) async {
    _checkOpen();
    _searches.remove(scope);
  }

  @override
  Future<StoredSnapshot?> readSnapshot(String scope, String key) async {
    _checkOpen();
    return _snapshots[scope]?[key];
  }

  @override
  Future<void> writeSnapshot(String scope, StoredSnapshot snapshot) async {
    _checkOpen();
    final snapshots = _snapshots.putIfAbsent(scope, () => {});
    final previous = snapshots[snapshot.key];
    if (previous != null && previous.savedAt.isAfter(snapshot.savedAt)) return;
    snapshots[snapshot.key] = snapshot;
    final matching =
        snapshots.values.where((entry) => entry.kind == snapshot.kind).toList()
          ..sort((a, b) {
            final time = b.savedAt.compareTo(a.savedAt);
            return time == 0 ? a.key.compareTo(b.key) : time;
          });
    final limit = snapshot.kind == 'detail'
        ? detailSnapshotLimit
        : feedSnapshotLimit;
    for (final expired in matching.skip(limit)) {
      snapshots.remove(expired.key);
    }
  }

  @override
  Future<void> deleteSnapshot(String scope, String key) async {
    _checkOpen();
    _snapshots[scope]?.remove(key);
  }

  @override
  Future<void> clearSnapshots(String scope) async {
    _checkOpen();
    _snapshots.remove(scope);
  }

  @override
  Future<void> close() async {
    _closed = true;
    _preferences.clear();
    _contentControls.clear();
    _visits.clear();
    _searches.clear();
    _snapshots.clear();
  }
}

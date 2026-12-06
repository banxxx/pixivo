/// Structured local data is partitioned by an application-supplied account key.
abstract interface class LocalDataStore {
  Future<LocalHistoryPreferences> readPreferences(String scope);
  Future<void> writePreferences(String scope, LocalHistoryPreferences value);
  Future<String?> readContentControls(String scope);
  Future<void> writeContentControls(String scope, String payload);
  Future<List<StoredReadingState>> readReadingStates(String scope);
  Future<void> writeReadingState(String scope, StoredReadingState value);
  Future<void> removeReadingState(String scope, String key);

  Future<List<StoredArtworkVisit>> readBrowsingHistory(String scope);
  Future<void> recordArtwork(
    String scope,
    StoredArtworkVisit visit, {
    bool Function()? shouldWrite,
  });
  Future<void> removeArtwork(String scope, String artworkId);
  Future<void> clearBrowsing(String scope);

  Future<List<StoredSearchEntry>> readSearchHistory(String scope);
  Future<void> recordSearch(
    String scope,
    StoredSearchEntry entry, {
    bool Function()? shouldWrite,
  });
  Future<void> removeSearch(String scope, String word, String kind);
  Future<void> clearSearches(String scope);

  Future<StoredSnapshot?> readSnapshot(String scope, String key);
  Future<void> writeSnapshot(String scope, StoredSnapshot snapshot);
  Future<void> deleteSnapshot(String scope, String key);
  Future<void> clearSnapshots(String scope);
  Future<void> close();
}

const browsingHistoryLimit = 500;
const searchHistoryLimit = 50;
const feedSnapshotLimit = 50;
const detailSnapshotLimit = 200;
const readingProgressLimit = 200;

final class StoredReadingState {
  const StoredReadingState({
    required this.key,
    required this.payload,
    required this.updatedAt,
  });
  final String key;
  final String payload;
  final DateTime updatedAt;
}

String normalizeHistoryWord(String word) =>
    word.trim().replaceAll(RegExp(r'\s+'), ' ');

final class LocalHistoryPreferences {
  const LocalHistoryPreferences({
    this.browsingEnabled = true,
    this.searchEnabled = true,
  });

  final bool browsingEnabled;
  final bool searchEnabled;

  LocalHistoryPreferences copyWith({
    bool? browsingEnabled,
    bool? searchEnabled,
  }) => LocalHistoryPreferences(
    browsingEnabled: browsingEnabled ?? this.browsingEnabled,
    searchEnabled: searchEnabled ?? this.searchEnabled,
  );

  @override
  bool operator ==(Object other) =>
      other is LocalHistoryPreferences &&
      browsingEnabled == other.browsingEnabled &&
      searchEnabled == other.searchEnabled;

  @override
  int get hashCode => Object.hash(browsingEnabled, searchEnabled);
}

final class StoredArtworkVisit {
  StoredArtworkVisit({
    required this.artworkId,
    required this.payload,
    required DateTime visitedAt,
  }) : visitedAt = visitedAt.toUtc();

  final String artworkId;
  final String payload;
  final DateTime visitedAt;
}

final class StoredSearchEntry {
  StoredSearchEntry({
    required String word,
    required this.kind,
    required DateTime searchedAt,
  }) : word = normalizeHistoryWord(word),
       searchedAt = searchedAt.toUtc();

  final String word;
  final String kind;
  final DateTime searchedAt;
}

final class StoredSnapshot {
  StoredSnapshot({
    required this.key,
    required this.kind,
    required this.payload,
    required DateTime savedAt,
  }) : savedAt = savedAt.toUtc();

  final String key;
  final String kind;
  final String payload;
  final DateTime savedAt;
}

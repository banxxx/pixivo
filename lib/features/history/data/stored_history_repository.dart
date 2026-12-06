import '../../../core/storage/local_data_store.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../artworks/data/artwork_snapshot_codec.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';

final class StoredHistoryRepository implements HistoryRepository {
  StoredHistoryRepository({required this._storage});

  final LocalStorageSession _storage;
  final ArtworkSnapshotCodec _codec = ArtworkSnapshotCodec();

  @override
  Future<HistoryPreferences> readPreferences() async {
    final preferences = await _storage.readPreferences();
    return HistoryPreferences(
      browsingEnabled: preferences.browsingEnabled,
      searchEnabled: preferences.searchEnabled,
    );
  }

  @override
  Future<void> writePreferences(HistoryPreferences preferences) =>
      _storage.writePreferences(
        LocalHistoryPreferences(
          browsingEnabled: preferences.browsingEnabled,
          searchEnabled: preferences.searchEnabled,
        ),
      );

  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async {
    final rows = await _storage.readBrowsingHistory();
    final entries = <HistoryEntry>[];
    for (final row in rows) {
      try {
        final artwork = _codec.decodeArtwork(row.payload);
        if (artwork.id != row.artworkId) continue;
        entries.add(HistoryEntry(artwork: artwork, visitedAt: row.visitedAt));
      } on FormatException {
        // A damaged cached summary must not hide the other history entries.
      }
    }
    return List.unmodifiable(entries);
  }

  @override
  Future<void> recordArtwork(
    HistoryEntry entry, {
    bool Function()? shouldWrite,
  }) => _storage.recordArtwork(
    StoredArtworkVisit(
      artworkId: entry.artwork.id,
      payload: _codec.encodeArtwork(entry.artwork),
      visitedAt: entry.visitedAt,
    ),
    shouldWrite: shouldWrite,
  );

  @override
  Future<void> removeArtwork(String artworkId) =>
      _storage.removeArtwork(artworkId);

  @override
  Future<void> clearBrowsing() => _storage.clearBrowsing();

  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async {
    final rows = await _storage.readSearchHistory();
    return List.unmodifiable([
      for (final row in rows)
        if (SearchHistoryKind.values.any((kind) => kind.name == row.kind))
          SearchHistoryEntry(
            word: row.word,
            kind: SearchHistoryKind.values.byName(row.kind),
            searchedAt: row.searchedAt,
          ),
    ]);
  }

  @override
  Future<void> recordSearch(
    SearchHistoryEntry entry, {
    bool Function()? shouldWrite,
  }) => _storage.recordSearch(
    StoredSearchEntry(
      word: entry.word,
      kind: entry.kind.name,
      searchedAt: entry.searchedAt,
    ),
    shouldWrite: shouldWrite,
  );

  @override
  Future<void> removeSearch(SearchHistoryEntry entry) =>
      _storage.removeSearch(entry.word, entry.kind.name);

  @override
  Future<void> clearSearches() => _storage.clearSearches();

  @override
  Future<void> clearSnapshots() => _storage.clearSnapshots();
}

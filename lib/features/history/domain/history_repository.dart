import 'history_entry.dart';

abstract interface class HistoryRepository {
  Future<HistoryPreferences> readPreferences();
  Future<void> writePreferences(HistoryPreferences preferences);
  Future<List<HistoryEntry>> readBrowsingHistory();

  /// Recheck the gate immediately before committing a queued record.
  Future<void> recordArtwork(
    HistoryEntry entry, {
    bool Function()? shouldWrite,
  });
  Future<void> removeArtwork(String artworkId);
  Future<void> clearBrowsing();
  Future<List<SearchHistoryEntry>> readSearchHistory();
  Future<void> recordSearch(
    SearchHistoryEntry entry, {
    bool Function()? shouldWrite,
  });
  Future<void> removeSearch(SearchHistoryEntry entry);
  Future<void> clearSearches();
  Future<void> clearSnapshots();
}

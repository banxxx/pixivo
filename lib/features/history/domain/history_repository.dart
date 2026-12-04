import 'history_entry.dart';

abstract interface class HistoryRepository {
  Future<HistoryPreferences> readPreferences();
  Future<void> writePreferences(HistoryPreferences preferences);
  Future<List<HistoryEntry>> readBrowsingHistory();
  Future<void> recordArtwork(HistoryEntry entry);
  Future<void> removeArtwork(String artworkId);
  Future<void> clearBrowsing();
  Future<List<SearchHistoryEntry>> readSearchHistory();
  Future<void> recordSearch(SearchHistoryEntry entry);
  Future<void> removeSearch(SearchHistoryEntry entry);
  Future<void> clearSearches();
  Future<void> clearSnapshots();
}

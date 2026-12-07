import '../../artworks/domain/artwork.dart';

final class HistoryEntry {
  HistoryEntry({required this.artwork, required DateTime visitedAt})
    : visitedAt = visitedAt.toUtc();

  final Artwork artwork;
  final DateTime visitedAt;
}

enum SearchHistoryKind { artworks, artists, manga, novels }

final class SearchHistoryEntry {
  SearchHistoryEntry({
    required this.word,
    required this.kind,
    required DateTime searchedAt,
  }) : searchedAt = searchedAt.toUtc();

  final String word;
  final SearchHistoryKind kind;
  final DateTime searchedAt;
}

final class HistoryPreferences {
  const HistoryPreferences({
    this.browsingEnabled = true,
    this.searchEnabled = true,
  });

  final bool browsingEnabled;
  final bool searchEnabled;
}

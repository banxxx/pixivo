import 'novel.dart';

enum NovelTheme { paper, sepia, night }

final class NovelReadingPreferences {
  const NovelReadingPreferences({
    this.fontSize = 19,
    this.theme = NovelTheme.paper,
  });
  final double fontSize;
  final NovelTheme theme;
}

final class NovelProgress {
  const NovelProgress({
    required this.novel,
    required this.offset,
    required this.fingerprint,
    required this.updatedAt,
    this.completed = false,
  });
  final Novel novel;
  final int offset;
  final String fingerprint;
  final DateTime updatedAt;
  final bool completed;
}

final class NovelLibrary {
  NovelLibrary({
    this.preferences = const NovelReadingPreferences(),
    List<NovelProgress> entries = const [],
  }) : entries = List.unmodifiable(entries);
  final NovelReadingPreferences preferences;
  final List<NovelProgress> entries;
  NovelProgress? forNovel(String id) =>
      entries.where((entry) => entry.novel.id == id).firstOrNull;
  NovelProgress? forSeries(String id) =>
      entries.where((entry) => entry.novel.seriesId == id).firstOrNull;
}

abstract interface class NovelReadingRepository {
  Future<NovelLibrary> read();
  Future<void> savePreferences(NovelReadingPreferences value);
  Future<void> saveProgress(NovelProgress value);
  Future<void> removeProgress(String id);
}

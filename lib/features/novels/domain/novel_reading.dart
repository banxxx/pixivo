import 'novel.dart';

enum NovelTheme { paper, sepia, night, gray }

final class NovelReadingPreferences {
  const NovelReadingPreferences({
    this.fontSize = 14,
    this.theme = NovelTheme.paper,
    this.lineHeight = 1.9,
  });
  final double fontSize;
  final NovelTheme theme;
  final double lineHeight;

  NovelReadingPreferences copyWith({
    double? fontSize,
    NovelTheme? theme,
    double? lineHeight,
  }) => NovelReadingPreferences(
    fontSize: fontSize ?? this.fontSize,
    theme: theme ?? this.theme,
    lineHeight: lineHeight ?? this.lineHeight,
  );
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

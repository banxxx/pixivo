import '../../artworks/domain/feed_query.dart';

enum RankingType { artworks, manga }

enum RankingCategory { general, male, female, original, newcomer }

/// Only registered server modes can produce a query. Unsupported combinations
/// remain a draft, never silently fall back to another ranking.
final class RankingFilters {
  const RankingFilters({
    this.type = RankingType.artworks,
    this.period = RankingMode.day,
    this.category = RankingCategory.general,
    this.date,
    this.showAi = true,
  });
  final RankingType type;
  final RankingMode period;
  final RankingCategory category;
  final String? date;
  final bool showAi;

  RankingMode? get mode {
    if (type == RankingType.manga) {
      return period == RankingMode.day && category == RankingCategory.general
          ? RankingMode.dayManga
          : null;
    }
    return switch (category) {
      RankingCategory.general => switch (period) {
        RankingMode.day || RankingMode.week || RankingMode.month => period,
        _ => null,
      },
      RankingCategory.male =>
        period == RankingMode.day ? RankingMode.dayMale : null,
      RankingCategory.female =>
        period == RankingMode.day ? RankingMode.dayFemale : null,
      RankingCategory.original =>
        period == RankingMode.week ? RankingMode.weekOriginal : null,
      RankingCategory.newcomer =>
        period == RankingMode.week ? RankingMode.weekRookie : null,
    };
  }

  int get tab => switch (category) {
    RankingCategory.newcomer => 3,
    RankingCategory.original => 4,
    _ => period.index,
  };

  RankingFilters copyWith({
    RankingType? type,
    RankingMode? period,
    RankingCategory? category,
    String? date,
    bool clearDate = false,
    bool? showAi,
  }) => RankingFilters(
    type: type ?? this.type,
    period: period ?? this.period,
    category: category ?? this.category,
    date: clearDate ? null : date ?? this.date,
    showAi: showAi ?? this.showAi,
  );
}

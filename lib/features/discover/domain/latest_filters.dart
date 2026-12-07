import '../../artworks/domain/artwork.dart';

enum LatestKind { all, illustration, manga, ugoira }

enum LatestPeriod { all, day, threeDays, week }

enum LatestAi { all, nonAi, generated }

final class LatestFilters {
  const LatestFilters({
    this.kind = LatestKind.all,
    this.period = LatestPeriod.all,
    this.ai = LatestAi.all,
    this.showRestricted = false,
    this.multiplePagesOnly = false,
  });
  final LatestKind kind;
  final LatestPeriod period;
  final LatestAi ai;
  final bool showRestricted, multiplePagesOnly;

  LatestFilters copyWith({
    LatestKind? kind,
    LatestPeriod? period,
    LatestAi? ai,
    bool? showRestricted,
    bool? multiplePagesOnly,
  }) => LatestFilters(
    kind: kind ?? this.kind,
    period: period ?? this.period,
    ai: ai ?? this.ai,
    showRestricted: showRestricted ?? this.showRestricted,
    multiplePagesOnly: multiplePagesOnly ?? this.multiplePagesOnly,
  );

  bool includes(Artwork artwork, DateTime now) {
    if (kind != LatestKind.all && artwork.kind.name != kind.name) return false;
    if (!showRestricted && artwork.isSensitive) return false;
    if (ai == LatestAi.generated && !artwork.isAiGenerated) return false;
    // Unknown metadata is not evidence that an artwork was made without AI.
    if (ai == LatestAi.nonAi && artwork.aiType != 1) return false;
    if (multiplePagesOnly && (artwork.pageCount ?? 0) < 2) return false;
    if (period != LatestPeriod.all) {
      final time = artwork.createdAt;
      final days = switch (period) {
        LatestPeriod.day => 1,
        LatestPeriod.threeDays => 3,
        LatestPeriod.week => 7,
        LatestPeriod.all => 0,
      };
      if (time == null ||
          time.isAfter(now) ||
          time.isBefore(now.subtract(Duration(days: days)))) {
        return false;
      }
    }
    return true;
  }
}

import 'dart:math' as math;

enum ArtworkInfoPosition { below, inside }

enum ArtworkTypePosition { below, inside, hidden }

/// Application-scoped presentation only; content policy and viewer preferences
/// are deliberately owned by their existing, separate repositories.
final class ArtworkDisplayPreferences {
  const ArtworkDisplayPreferences({
    this.compactColumns = 2,
    this.expandedColumns = 4,
    this.pureImages = false,
    this.showTitle = true,
    this.showAuthor = true,
    this.showBookmark = true,
    this.infoPosition = ArtworkInfoPosition.below,
    this.typePosition = ArtworkTypePosition.below,
  }) : assert(compactColumns >= 1 && compactColumns <= 3),
       assert(expandedColumns >= 2 && expandedColumns <= 5);

  final int compactColumns, expandedColumns;
  final bool pureImages, showTitle, showAuthor, showBookmark;
  final ArtworkInfoPosition infoPosition;
  final ArtworkTypePosition typePosition;

  static bool isExpanded(double windowWidth) => windowWidth >= 600;

  int preferredColumns(double windowWidth) =>
      isExpanded(windowWidth) ? expandedColumns : compactColumns;

  int effectiveColumns({
    required double windowWidth,
    required double availableWidth,
    required double textScale,
  }) => math.min(
    preferredColumns(windowWidth),
    math.max(
      1,
      ((availableWidth + 12) / (104 * math.max(1, textScale) + 12)).floor(),
    ),
  );

  ArtworkDisplayPreferences copyWith({
    int? compactColumns,
    int? expandedColumns,
    bool? pureImages,
    bool? showTitle,
    bool? showAuthor,
    bool? showBookmark,
    ArtworkInfoPosition? infoPosition,
    ArtworkTypePosition? typePosition,
  }) => ArtworkDisplayPreferences(
    compactColumns: compactColumns ?? this.compactColumns,
    expandedColumns: expandedColumns ?? this.expandedColumns,
    pureImages: pureImages ?? this.pureImages,
    showTitle: showTitle ?? this.showTitle,
    showAuthor: showAuthor ?? this.showAuthor,
    showBookmark: showBookmark ?? this.showBookmark,
    infoPosition: infoPosition ?? this.infoPosition,
    typePosition: typePosition ?? this.typePosition,
  );
}

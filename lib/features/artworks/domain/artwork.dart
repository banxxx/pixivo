import 'artist.dart';
import 'artwork_tag.dart';
import 'artwork_series.dart';
import 'image_size.dart';
import 'image_variants.dart';

enum ArtworkKind { illustration, manga, ugoira, unknown }

final class Artwork {
  Artwork({
    required this.id,
    required this.title,
    required this.artist,
    required this.images,
    this.kind = ArtworkKind.unknown,
    this.size,
    this.pageCount,
    List<ArtworkTag> tags = const [],
    this.isBookmarked,
    DateTime? createdAt,
    this.bookmarkCount,
    this.viewCount,
    this.commentCount,
    this.aiType,
    this.ageRestriction,
    this.sanityLevel,
    this.isMuted,
    this.series,
  }) : tags = List<ArtworkTag>.unmodifiable(tags),
       createdAt = createdAt?.toUtc() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'A work must have an ID.');
    }
    if (pageCount != null && pageCount! <= 0) {
      throw ArgumentError.value(pageCount, 'pageCount', 'Must be positive.');
    }
    for (final count in [bookmarkCount, viewCount, commentCount]) {
      if (count != null && count < 0) {
        throw ArgumentError('Artwork statistics must be non-negative.');
      }
    }
  }

  final String id;
  final String title;
  final Artist artist;
  final ArtworkKind kind;
  final ImageVariants images;
  final ImageSize? size;
  final int? pageCount;
  final List<ArtworkTag> tags;
  final bool? isBookmarked;
  final DateTime? createdAt;
  final int? bookmarkCount;
  final int? viewCount;
  final int? commentCount;
  final int? aiType;
  final int? ageRestriction;
  final int? sanityLevel;
  final bool? isMuted;
  final ArtworkSeries? series;

  bool get isAiGenerated => aiType == 2;
  bool get isSensitive => (ageRestriction ?? 0) > 0 || (sanityLevel ?? 0) >= 4;

  Artwork withBookmark(bool? value, {int? bookmarkCount}) => Artwork(
    id: id,
    title: title,
    artist: artist,
    images: images,
    kind: kind,
    size: size,
    pageCount: pageCount,
    tags: tags,
    isBookmarked: value,
    createdAt: createdAt,
    bookmarkCount: bookmarkCount ?? this.bookmarkCount,
    viewCount: viewCount,
    commentCount: commentCount,
    aiType: aiType,
    ageRestriction: ageRestriction,
    sanityLevel: sanityLevel,
    isMuted: isMuted,
    series: series,
  );
}

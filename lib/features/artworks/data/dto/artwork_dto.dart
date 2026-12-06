import 'package:json_annotation/json_annotation.dart';

part 'artwork_dto.g.dart';

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ArtworkDto {
  const ArtworkDto({
    required this.id,
    required this.title,
    required this.caption,
    this.type,
    this.imageUrls,
    this.width,
    this.height,
    this.pageCount,
    this.user,
    required this.tags,
    this.metaSinglePage,
    required this.metaPages,
    this.isBookmarked,
    this.createdAt,
    this.bookmarkCount,
    this.viewCount,
    this.commentCount,
    this.visible,
    this.aiType,
    this.ageRestriction,
    this.sanityLevel,
    this.isMuted,
    this.series,
  });

  factory ArtworkDto.fromJson(Map<String, dynamic> json) =>
      _$ArtworkDtoFromJson(json);

  @JsonKey(fromJson: _requiredId)
  final String id;

  @JsonKey(fromJson: _text)
  final String title;

  @JsonKey(fromJson: _text)
  final String caption;

  @JsonKey(fromJson: _optionalText)
  final String? type;

  @JsonKey(fromJson: _imageUrls)
  final ImageUrlsDto? imageUrls;

  @JsonKey(fromJson: _positiveInt)
  final int? width;

  @JsonKey(fromJson: _positiveInt)
  final int? height;

  @JsonKey(fromJson: _positiveInt)
  final int? pageCount;

  @JsonKey(fromJson: _artist)
  final ArtistDto? user;

  @JsonKey(fromJson: _tags)
  final List<ArtworkTagDto> tags;

  @JsonKey(fromJson: _singlePage)
  final SinglePageDto? metaSinglePage;

  @JsonKey(fromJson: _pages)
  final List<ArtworkPageDto?> metaPages;

  @JsonKey(fromJson: _boolean)
  final bool? isBookmarked;

  @JsonKey(name: 'create_date', fromJson: _optionalText)
  final String? createdAt;

  @JsonKey(name: 'total_bookmarks', fromJson: _nonNegativeInt)
  final int? bookmarkCount;

  @JsonKey(name: 'total_view', fromJson: _nonNegativeInt)
  final int? viewCount;

  @JsonKey(name: 'total_comments', fromJson: _nonNegativeInt)
  final int? commentCount;

  @JsonKey(fromJson: _boolean)
  final bool? visible;

  @JsonKey(name: 'illust_ai_type', fromJson: _nonNegativeInt)
  final int? aiType;

  @JsonKey(name: 'x_restrict', fromJson: _nonNegativeInt)
  final int? ageRestriction;

  @JsonKey(fromJson: _nonNegativeInt)
  final int? sanityLevel;

  @JsonKey(fromJson: _boolean)
  final bool? isMuted;

  @JsonKey(fromJson: _series)
  final Map<String, dynamic>? series;
}

Map<String, dynamic>? _series(Object? value) =>
    value is Map<String, dynamic> ? value : null;

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ImageUrlsDto {
  const ImageUrlsDto({
    this.squareMedium,
    this.medium,
    this.large,
    this.original,
  });

  factory ImageUrlsDto.fromJson(Map<String, dynamic> json) =>
      _$ImageUrlsDtoFromJson(json);

  @JsonKey(fromJson: _optionalText)
  final String? squareMedium;

  @JsonKey(fromJson: _optionalText)
  final String? medium;

  @JsonKey(fromJson: _optionalText)
  final String? large;

  @JsonKey(fromJson: _optionalText)
  final String? original;
}

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ArtistDto {
  const ArtistDto({
    this.id,
    required this.name,
    this.profileImageUrls,
    this.isFollowed,
  });

  factory ArtistDto.fromJson(Map<String, dynamic> json) =>
      _$ArtistDtoFromJson(json);

  @JsonKey(fromJson: _optionalId)
  final String? id;

  @JsonKey(fromJson: _text)
  final String name;

  @JsonKey(fromJson: _imageUrls)
  final ImageUrlsDto? profileImageUrls;

  @JsonKey(fromJson: _boolean)
  final bool? isFollowed;
}

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ArtworkTagDto {
  const ArtworkTagDto({required this.name, this.translatedName});

  factory ArtworkTagDto.fromJson(Map<String, dynamic> json) =>
      _$ArtworkTagDtoFromJson(json);

  @JsonKey(fromJson: _text)
  final String name;

  @JsonKey(fromJson: _optionalText)
  final String? translatedName;
}

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class SinglePageDto {
  const SinglePageDto({this.originalImageUrl});

  factory SinglePageDto.fromJson(Map<String, dynamic> json) =>
      _$SinglePageDtoFromJson(json);

  @JsonKey(fromJson: _optionalText)
  final String? originalImageUrl;
}

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class ArtworkPageDto {
  const ArtworkPageDto({this.imageUrls, this.width, this.height});

  factory ArtworkPageDto.fromJson(Map<String, dynamic> json) =>
      _$ArtworkPageDtoFromJson(json);

  @JsonKey(fromJson: _imageUrls)
  final ImageUrlsDto? imageUrls;

  @JsonKey(fromJson: _positiveInt)
  final int? width;

  @JsonKey(fromJson: _positiveInt)
  final int? height;
}

String _requiredId(Object? value) {
  final id = _optionalId(value);
  if (id == null) {
    throw const FormatException('Missing valid artwork ID');
  }
  return id;
}

String? _optionalId(Object? value) {
  if (value is int && value > 0) return value.toString();
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

String _text(Object? value) => value is String ? value : '';

String? _optionalText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int? _positiveInt(Object? value) => value is int && value > 0 ? value : null;

int? _nonNegativeInt(Object? value) =>
    value is int && value >= 0 ? value : null;

bool? _boolean(Object? value) => value is bool ? value : null;

ImageUrlsDto? _imageUrls(Object? value) =>
    value is Map<String, dynamic> ? ImageUrlsDto.fromJson(value) : null;

ArtistDto? _artist(Object? value) =>
    value is Map<String, dynamic> ? ArtistDto.fromJson(value) : null;

SinglePageDto? _singlePage(Object? value) =>
    value is Map<String, dynamic> ? SinglePageDto.fromJson(value) : null;

List<ArtworkTagDto> _tags(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<Map<String, dynamic>>()
      .map(ArtworkTagDto.fromJson)
      .where((tag) => tag.name.trim().isNotEmpty)
      .toList(growable: false);
}

List<ArtworkPageDto?> _pages(Object? value) {
  if (value is! List) return const [];
  // A missing page retains its array position so later indexes remain correct.
  return value
      .map(
        (page) =>
            page is Map<String, dynamic> ? ArtworkPageDto.fromJson(page) : null,
      )
      .toList(growable: false);
}

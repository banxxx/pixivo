// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'artwork_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ArtworkDto _$ArtworkDtoFromJson(Map<String, dynamic> json) => ArtworkDto(
  id: _requiredId(json['id']),
  title: _text(json['title']),
  caption: _text(json['caption']),
  type: _optionalText(json['type']),
  imageUrls: _imageUrls(json['image_urls']),
  width: _positiveInt(json['width']),
  height: _positiveInt(json['height']),
  pageCount: _positiveInt(json['page_count']),
  user: _artist(json['user']),
  tags: _tags(json['tags']),
  metaSinglePage: _singlePage(json['meta_single_page']),
  metaPages: _pages(json['meta_pages']),
  isBookmarked: _boolean(json['is_bookmarked']),
  createdAt: _optionalText(json['create_date']),
  bookmarkCount: _nonNegativeInt(json['total_bookmarks']),
  viewCount: _nonNegativeInt(json['total_view']),
  commentCount: _nonNegativeInt(json['total_comments']),
  visible: _boolean(json['visible']),
  aiType: _nonNegativeInt(json['illust_ai_type']),
  ageRestriction: _nonNegativeInt(json['x_restrict']),
  sanityLevel: _nonNegativeInt(json['sanity_level']),
  isMuted: _boolean(json['is_muted']),
  series: _series(json['series']),
);

ImageUrlsDto _$ImageUrlsDtoFromJson(Map<String, dynamic> json) => ImageUrlsDto(
  squareMedium: _optionalText(json['square_medium']),
  medium: _optionalText(json['medium']),
  large: _optionalText(json['large']),
  original: _optionalText(json['original']),
);

ArtistDto _$ArtistDtoFromJson(Map<String, dynamic> json) => ArtistDto(
  id: _optionalId(json['id']),
  name: _text(json['name']),
  profileImageUrls: _imageUrls(json['profile_image_urls']),
  isFollowed: _boolean(json['is_followed']),
);

ArtworkTagDto _$ArtworkTagDtoFromJson(Map<String, dynamic> json) =>
    ArtworkTagDto(
      name: _text(json['name']),
      translatedName: _optionalText(json['translated_name']),
    );

SinglePageDto _$SinglePageDtoFromJson(Map<String, dynamic> json) =>
    SinglePageDto(originalImageUrl: _optionalText(json['original_image_url']));

ArtworkPageDto _$ArtworkPageDtoFromJson(Map<String, dynamic> json) =>
    ArtworkPageDto(
      imageUrls: _imageUrls(json['image_urls']),
      width: _positiveInt(json['width']),
      height: _positiveInt(json['height']),
    );

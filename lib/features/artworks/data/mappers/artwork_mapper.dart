import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../../../../core/errors/app_failure.dart';
import '../../../../core/pagination/page_result.dart';
import '../../domain/artist.dart';
import '../../domain/artwork.dart';
import '../../domain/artwork_detail.dart';
import '../../domain/artwork_page.dart';
import '../../domain/artwork_tag.dart';
import '../../domain/artwork_series.dart';
import '../../domain/feed_query.dart';
import '../../domain/image_size.dart';
import '../../domain/image_variants.dart';
import '../dto/artwork_dto.dart';
import 'pixiv_page_cursor.dart';

class ArtworkMapper {
  ArtworkMapper({
    Set<String> allowedImageHosts = const {'i.pximg.net'},
    Set<String> allowedApiHosts = const {'app-api.pixiv.net'},
  }) : _allowedImageHosts = Set.unmodifiable(allowedImageHosts),
       _allowedApiHosts = Set.unmodifiable(allowedApiHosts);

  final Set<String> _allowedImageHosts;
  final Set<String> _allowedApiHosts;

  Artwork mapArtwork(Map<String, dynamic> json) => _artwork(_parse(json));

  ArtworkDetail mapDetailResponse(Object? response) {
    final envelope = _responseObject(response);
    final rawArtwork = envelope['illust'];
    if (rawArtwork is! Map<String, dynamic>) {
      throw const AppFailure(AppFailureKind.invalidData);
    }

    final dto = _parse(rawArtwork);
    final artwork = _artwork(dto);
    final pages = <ArtworkPage>[];
    if (dto.metaPages.isEmpty) {
      if (_hasImages(artwork.images)) {
        pages.add(
          ArtworkPage(index: 0, images: artwork.images, size: artwork.size),
        );
      }
    } else {
      for (var index = 0; index < dto.metaPages.length; index++) {
        final page = dto.metaPages[index];
        if (page == null) continue;
        final images = _images(page.imageUrls);
        if (!_hasImages(images)) continue;
        pages.add(
          ArtworkPage(
            index: index,
            images: images,
            size:
                _size(page.width, page.height) ??
                (index == 0 ? artwork.size : null),
          ),
        );
      }
    }

    return ArtworkDetail(
      artwork: artwork,
      pages: pages,
      caption: _plainText(dto.caption),
    );
  }

  PageResult<Artwork> mapFeedResponse(
    Object? response, {
    required FeedQuery query,
    required String accountScope,
    required int accountEpoch,
  }) {
    final envelope = _responseObject(response);
    final rawItems = envelope['illusts'];
    if (rawItems is! List) {
      throw const AppFailure(AppFailureKind.invalidData);
    }

    final items = <Artwork>[];
    var validRecords = 0;
    for (final rawItem in rawItems) {
      if (rawItem is! Map<String, dynamic>) continue;
      try {
        final dto = _parse(rawItem);
        validRecords++;
        // A hidden record is valid metadata, but has no accessible artwork.
        if (dto.visible == false) continue;
        items.add(_artwork(dto));
      } on AppFailure catch (failure) {
        if (failure.kind != AppFailureKind.invalidData) rethrow;
      }
    }
    if (rawItems.isNotEmpty && validRecords == 0) {
      throw const AppFailure(AppFailureKind.invalidData);
    }

    final rawNextUrl = envelope['next_url'];
    final cursor = rawNextUrl == null
        ? null
        : PixivPageCursor.fromNextUrl(
            rawNextUrl,
            query: query,
            accountScope: accountScope,
            accountEpoch: accountEpoch,
            allowedApiHosts: _allowedApiHosts,
          );
    return PageResult(items: items, nextCursor: cursor);
  }

  ArtworkDto _parse(Map<String, dynamic> json) {
    try {
      return ArtworkDto.fromJson(json);
    } on FormatException {
      throw const AppFailure(AppFailureKind.invalidData);
    } on TypeError {
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  Artwork _artwork(ArtworkDto dto) {
    if (dto.visible == false) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final user = dto.user;
    final images = _images(
      dto.imageUrls,
      original: dto.metaSinglePage?.originalImageUrl,
    );
    return Artwork(
      id: dto.id,
      title: dto.title,
      artist: Artist(
        id: user?.id,
        name: user?.name ?? '',
        avatarUrl: _imageUri(user?.profileImageUrls?.medium),
        isFollowed: user?.isFollowed,
      ),
      kind: switch (dto.type) {
        'illust' => ArtworkKind.illustration,
        'manga' => ArtworkKind.manga,
        'ugoira' => ArtworkKind.ugoira,
        _ => ArtworkKind.unknown,
      },
      images: images,
      size: _size(dto.width, dto.height),
      pageCount: dto.pageCount,
      tags: dto.tags
          .map(
            (tag) =>
                ArtworkTag(name: tag.name, translatedName: tag.translatedName),
          )
          .toList(growable: false),
      isBookmarked: dto.isBookmarked,
      createdAt: _createdAt(dto.createdAt),
      bookmarkCount: dto.bookmarkCount,
      viewCount: dto.viewCount,
      commentCount: dto.commentCount,
      aiType: dto.aiType,
      ageRestriction: dto.ageRestriction,
      sanityLevel: dto.sanityLevel,
      isMuted: dto.isMuted,
      series: _artworkSeries(dto.series),
    );
  }

  ImageVariants _images(ImageUrlsDto? dto, {String? original}) => ImageVariants(
    squareMedium: _imageUri(dto?.squareMedium),
    medium: _imageUri(dto?.medium),
    large: _imageUri(dto?.large),
    original: _imageUri(original) ?? _imageUri(dto?.original),
  );

  Uri? _imageUri(String? value) {
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        !_allowedImageHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path.isEmpty) {
      return null;
    }
    return uri;
  }
}

ArtworkSeries? _artworkSeries(Map<String, dynamic>? value) {
  final rawId = value?['id'];
  final id = rawId is int && rawId > 0
      ? rawId.toString()
      : rawId is String && rawId.trim().isNotEmpty
      ? rawId.trim()
      : null;
  if (id == null) return null;
  return ArtworkSeries(
    id: id,
    title: value?['title'] is String ? value!['title'] as String : '',
  );
}

Map<String, dynamic> _responseObject(Object? response) {
  if (response is! Map<String, dynamic>) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  final error = response['error'];
  if (error != null && error != false) {
    throw const AppFailure(AppFailureKind.unknown);
  }
  return response;
}

ImageSize? _size(int? width, int? height) => width == null || height == null
    ? null
    : ImageSize(width: width, height: height);

bool _hasImages(ImageVariants images) =>
    images.squareMedium != null ||
    images.medium != null ||
    images.large != null ||
    images.original != null;

final _apiTimestampPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})'
  r'(?:\.\d+)?(?:Z|([+-])(\d{2}):(\d{2}))$',
);

DateTime? _createdAt(String? value) {
  if (value == null) return null;
  // Server timestamps carry an explicit offset, so parsing is timezone neutral.
  final match = _apiTimestampPattern.firstMatch(value);
  if (match == null) return null;

  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final hour = int.parse(match[4]!);
  final minute = int.parse(match[5]!);
  final second = int.parse(match[6]!);
  final offsetHour = int.parse(match[8] ?? '0');
  final offsetMinute = int.parse(match[9] ?? '0');
  final calendarTime = DateTime.utc(year, month, day, hour, minute, second);

  // DateTime normalizes overflow. Validate the original calendar components.
  if (year < 1 ||
      calendarTime.year != year ||
      calendarTime.month != month ||
      calendarTime.day != day ||
      calendarTime.hour != hour ||
      calendarTime.minute != minute ||
      calendarTime.second != second ||
      offsetHour > 23 ||
      offsetMinute > 59) {
    return null;
  }
  return DateTime.tryParse(value)?.toUtc();
}

String _plainText(String caption) {
  final fragment = html.parseFragment(caption);
  final output = StringBuffer();
  const blockTags = {
    'p',
    'div',
    'section',
    'article',
    'blockquote',
    'li',
    'ul',
    'ol',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'pre',
    'tr',
  };

  void visit(dom.Node node) {
    if (node is dom.Text) {
      output.write(node.data);
      return;
    }
    if (node is dom.Element) {
      final tag = node.localName;
      if (tag == 'script' || tag == 'style') return;
      if (tag == 'br') {
        output.writeln();
        return;
      }
      if (blockTags.contains(tag)) output.writeln();
      for (final child in node.nodes) {
        visit(child);
      }
      if (blockTags.contains(tag)) output.writeln();
      return;
    }
    for (final child in node.nodes) {
      visit(child);
    }
  }

  visit(fragment);
  return output
      .toString()
      .replaceAll('\u00a0', ' ')
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

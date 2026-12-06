import 'dart:convert';

import '../domain/artist.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_page.dart';
import '../domain/artwork_tag.dart';
import '../domain/artwork_series.dart';
import '../domain/image_size.dart';
import '../domain/image_variants.dart';

/// Versioned local metadata. Relationship flags always require a fresh read.
final class ArtworkSnapshotCodec {
  ArtworkSnapshotCodec({Set<String> allowedImageHosts = const {'i.pximg.net'}})
    : _allowedImageHosts = Set.unmodifiable(allowedImageHosts);

  final Set<String> _allowedImageHosts;

  String encodeArtwork(Artwork artwork) =>
      jsonEncode({'version': 1, 'artwork': _artworkJson(artwork)});

  Artwork decodeArtwork(String payload) =>
      _readArtwork(_envelope(payload)['artwork']);

  String encodeFeed(List<Artwork> artworks) => jsonEncode({
    'version': 1,
    'items': artworks.map(_artworkJson).toList(growable: false),
  });

  List<Artwork> decodeFeed(String payload) {
    final items = _envelope(payload)['items'];
    if (items is! List) throw _invalidSnapshot;
    return items.map(_readArtwork).toList(growable: false);
  }

  String encodeDetail(ArtworkDetail detail) => jsonEncode({
    'version': 1,
    'artwork': _artworkJson(detail.artwork),
    'caption': detail.caption,
    'pages': [
      for (final page in detail.pages)
        {
          'index': page.index,
          'images': _imagesJson(page.images),
          'size': _sizeJson(page.size),
        },
    ],
  });

  ArtworkDetail decodeDetail(String payload, {DateTime? snapshotSavedAt}) {
    final value = _envelope(payload);
    final rawPages = value['pages'];
    final pages = <ArtworkPage>[];
    final seen = <int>{};
    if (rawPages is List) {
      for (final raw in rawPages) {
        final page = _object(raw);
        final index = _nonNegativeInt(page['index']);
        if (index == null || !seen.add(index)) throw _invalidSnapshot;
        pages.add(
          ArtworkPage(
            index: index,
            images: _readImages(page['images']),
            size: _readSize(page['size']),
          ),
        );
      }
    } else if (rawPages != null) {
      throw _invalidSnapshot;
    }
    pages.sort((left, right) => left.index.compareTo(right.index));
    return ArtworkDetail(
      artwork: _readArtwork(value['artwork']),
      pages: pages,
      caption: _string(value['caption']) ?? '',
      snapshotSavedAt: snapshotSavedAt?.toUtc(),
    );
  }

  Artwork _readArtwork(Object? raw) {
    final value = _object(raw);
    final id = _string(value['id']);
    if (id == null || id.trim().isEmpty) throw _invalidSnapshot;
    final rawArtist = value['artist'];
    final artist = rawArtist == null ? <String, dynamic>{} : _object(rawArtist);
    final tags = <ArtworkTag>[];
    if (value['tags'] case final List rawTags) {
      for (final raw in rawTags) {
        if (raw is! Map<String, dynamic>) continue;
        final name = _string(raw['name']);
        if (name == null || name.trim().isEmpty) continue;
        tags.add(
          ArtworkTag(
            name: name,
            translatedName: _string(raw['translatedName']),
          ),
        );
      }
    }
    return Artwork(
      id: id,
      title: _string(value['title']) ?? '',
      artist: Artist(
        id: _string(artist['id']),
        name: _string(artist['name']) ?? '',
        avatarUrl: _imageUri(artist['avatarUrl']),
      ),
      kind:
          ArtworkKind.values
              .where((kind) => kind.name == value['kind'])
              .firstOrNull ??
          ArtworkKind.unknown,
      images: _readImages(value['images']),
      size: _readSize(value['size']),
      pageCount: _positiveInt(value['pageCount']),
      tags: tags,
      createdAt: DateTime.tryParse(_string(value['createdAt']) ?? '')?.toUtc(),
      bookmarkCount: _nonNegativeInt(value['bookmarkCount']),
      viewCount: _nonNegativeInt(value['viewCount']),
      commentCount: _nonNegativeInt(value['commentCount']),
      aiType: _nonNegativeInt(value['aiType']),
      ageRestriction: _nonNegativeInt(value['ageRestriction']),
      sanityLevel: _nonNegativeInt(value['sanityLevel']),
      series: _readSeries(value['series']),
      // Account relationship state is deliberately absent from snapshots.
    );
  }

  ImageVariants _readImages(Object? raw) {
    if (raw == null) return const ImageVariants();
    final value = _object(raw);
    return ImageVariants(
      squareMedium: _imageUri(value['squareMedium']),
      medium: _imageUri(value['medium']),
      large: _imageUri(value['large']),
      original: _imageUri(value['original']),
    );
  }

  Uri? _imageUri(Object? raw) {
    final value = _string(raw);
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.userInfo.isNotEmpty || uri.hasFragment) return null;
    if (uri.scheme == 'asset' &&
        uri.host.isEmpty &&
        !uri.hasQuery &&
        uri.path.startsWith('/assets/demo/') &&
        !uri.pathSegments.contains('..')) {
      return uri;
    }
    if (uri.scheme == 'https' &&
        _allowedImageHosts.contains(uri.host) &&
        uri.port == 443 &&
        uri.path.isNotEmpty) {
      return uri;
    }
    return null;
  }
}

const _invalidSnapshot = FormatException('Invalid artwork snapshot.');

ArtworkSeries? _readSeries(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final id = _string(raw['id']);
  return id == null || id.trim().isEmpty
      ? null
      : ArtworkSeries(id: id, title: _string(raw['title']) ?? '');
}

Map<String, dynamic> _envelope(String payload) {
  Object? decoded;
  try {
    decoded = jsonDecode(payload);
  } on FormatException {
    throw _invalidSnapshot;
  }
  final value = _object(decoded);
  if (value['version'] != 1) throw _invalidSnapshot;
  return value;
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) throw _invalidSnapshot;
  return value;
}

String? _string(Object? value) => value is String ? value : null;

int? _nonNegativeInt(Object? value) =>
    value is int && value >= 0 ? value : null;

int? _positiveInt(Object? value) => value is int && value > 0 ? value : null;

ImageSize? _readSize(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final width = _positiveInt(raw['width']);
  final height = _positiveInt(raw['height']);
  return width == null || height == null
      ? null
      : ImageSize(width: width, height: height);
}

Map<String, Object?> _artworkJson(Artwork artwork) => {
  'id': artwork.id,
  'title': artwork.title,
  'artist': {
    'id': artwork.artist.id,
    'name': artwork.artist.name,
    'avatarUrl': artwork.artist.avatarUrl?.toString(),
  },
  'kind': artwork.kind.name,
  'images': _imagesJson(artwork.images),
  'size': _sizeJson(artwork.size),
  'pageCount': artwork.pageCount,
  if (artwork.series != null)
    'series': {'id': artwork.series!.id, 'title': artwork.series!.title},
  'tags': [
    for (final tag in artwork.tags)
      {'name': tag.name, 'translatedName': tag.translatedName},
  ],
  'createdAt': artwork.createdAt?.toUtc().toIso8601String(),
  'bookmarkCount': artwork.bookmarkCount,
  'viewCount': artwork.viewCount,
  'commentCount': artwork.commentCount,
  'aiType': artwork.aiType,
  'ageRestriction': artwork.ageRestriction,
  'sanityLevel': artwork.sanityLevel,
};

Map<String, Object?> _imagesJson(ImageVariants images) => {
  'squareMedium': images.squareMedium?.toString(),
  'medium': images.medium?.toString(),
  'large': images.large?.toString(),
  'original': images.original?.toString(),
};

Map<String, int>? _sizeJson(ImageSize? size) =>
    size == null ? null : {'width': size.width, 'height': size.height};

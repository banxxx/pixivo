import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/data/artwork_snapshot_codec.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  final codec = ArtworkSnapshotCodec();
  final image = Uri.parse('https://i.pximg.net/synthetic/image.jpg');
  final artwork = Artwork(
    id: 'synthetic-artwork',
    title: '合成作品',
    artist: Artist(
      id: 'synthetic-artist',
      name: '合成作者',
      avatarUrl: image,
      isFollowed: true,
    ),
    images: ImageVariants(large: image),
    kind: ArtworkKind.manga,
    size: ImageSize(width: 600, height: 900),
    pageCount: 3,
    tags: [ArtworkTag(name: '合成标签', translatedName: 'Synthetic tag')],
    createdAt: DateTime.utc(2026, 12, 1),
    isBookmarked: true,
    bookmarkCount: 0,
    viewCount: 10,
  );

  test('round trips metadata and excludes relationship flags', () {
    final payload = codec.encodeArtwork(artwork);
    expect(payload, isNot(contains('isBookmarked')));
    expect(payload, isNot(contains('isFollowed')));
    final restored = codec.decodeArtwork(payload);
    expect(restored.id, artwork.id);
    expect(restored.title, artwork.title);
    expect(restored.artist.name, artwork.artist.name);
    expect(restored.artist.avatarUrl, image);
    expect(restored.images.large, image);
    expect(restored.kind, ArtworkKind.manga);
    expect(restored.size, artwork.size);
    expect(restored.pageCount, 3);
    expect(restored.tags.single.translatedName, 'Synthetic tag');
    expect(restored.bookmarkCount, 0);
    expect(restored.viewCount, 10);
    expect(restored.commentCount, isNull);
    expect(restored.createdAt, artwork.createdAt);
    expect(restored.isBookmarked, isNull);
    expect(restored.artist.isFollowed, isNull);
  });

  test('older payload flags are ignored and missing optional fields work', () {
    final restored = codec.decodeArtwork(
      jsonEncode({
        'version': 1,
        'artwork': {
          'id': 'synthetic-old',
          'isBookmarked': true,
          'artist': {'isFollowed': true},
          'kind': 'future-kind',
          'pageCount': 0,
          'bookmarkCount': -1,
          'size': {'width': 0, 'height': 200},
        },
      }),
    );
    expect(restored.title, isEmpty);
    expect(restored.isBookmarked, isNull);
    expect(restored.artist.isFollowed, isNull);
    expect(restored.kind, ArtworkKind.unknown);
    expect(restored.pageCount, isNull);
    expect(restored.bookmarkCount, isNull);
    expect(restored.size, isNull);
  });

  test('detail preserves sparse page indexes and snapshot time', () {
    final detail = ArtworkDetail(
      artwork: artwork,
      caption: '合成说明\n第二段',
      pages: [
        ArtworkPage(index: 2, images: ImageVariants(original: image)),
        ArtworkPage(index: 0, images: artwork.images, size: artwork.size),
      ],
    );
    final savedAt = DateTime.utc(2026, 12, 4);
    final restored = codec.decodeDetail(
      codec.encodeDetail(detail),
      snapshotSavedAt: savedAt,
    );
    expect(restored.pages.map((page) => page.index), [0, 2]);
    expect(restored.pages.last.images.original, image);
    expect(restored.caption, detail.caption);
    expect(restored.snapshotSavedAt, savedAt);
    expect(restored.artwork.isBookmarked, isNull);
  });

  test('feed supports an empty successful first page', () {
    expect(codec.decodeFeed(codec.encodeFeed([])), isEmpty);
    final restored = codec.decodeFeed(codec.encodeFeed([artwork]));
    expect(restored.single.id, artwork.id);
    expect(restored.single.isBookmarked, isNull);
  });

  test('invalid payloads raise safe format errors', () {
    for (final payload in [
      '{invalid synthetic payload',
      '{}',
      '{"version":2,"artwork":{"id":"synthetic"}}',
      '{"version":1,"artwork":{}}',
      '{"version":1,"artwork":{"id":" "}}',
      '{"version":1,"artwork":{"id":"synthetic","artist":[]}}',
    ]) {
      expect(
        () => codec.decodeArtwork(payload),
        throwsA(
          isA<FormatException>().having(
            (error) => error.source,
            'source',
            isNull,
          ),
        ),
      );
    }
    expect(
      () => codec.decodeFeed('{"version":1,"items":{}}'),
      throwsFormatException,
    );
  });

  test('duplicate and negative detail indexes invalidate the snapshot', () {
    for (final indexes in [
      [0, 0],
      [-1],
    ]) {
      final payload = jsonDecode(
        codec.encodeDetail(ArtworkDetail(artwork: artwork)),
      ) as Map<String, dynamic>;
      payload['pages'] = [
        for (final index in indexes) {'index': index},
      ];
      expect(
        () => codec.decodeDetail(jsonEncode(payload)),
        throwsFormatException,
      );
    }
  });

  test('unsafe image addresses are discarded when restored', () {
    for (final address in [
      'http://i.pximg.net/synthetic.jpg',
      'https://untrusted.invalid/synthetic.jpg',
      'https://i.pximg.net:444/synthetic.jpg',
      'https://i.pximg.net/synthetic.jpg#fragment',
      'file:///synthetic.jpg',
      'asset:///private/synthetic.jpg',
      'asset:///assets/demo/../private.jpg',
    ]) {
      final restored = codec.decodeArtwork(
        jsonEncode({
          'version': 1,
          'artwork': {
            'id': 'synthetic',
            'images': {'large': address},
          },
        }),
      );
      expect(restored.images.large, isNull);
    }
    final local = Artwork(
      id: 'synthetic-local',
      title: '',
      artist: const Artist(),
      images: ImageVariants(
        large: Uri.parse('asset:///assets/demo/night.webp'),
      ),
    );
    expect(
      codec.decodeArtwork(codec.encodeArtwork(local)).images.large,
      local.images.large,
    );
  });
}

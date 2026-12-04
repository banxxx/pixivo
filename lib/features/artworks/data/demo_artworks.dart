import '../domain/artist.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_page.dart';
import '../domain/artwork_tag.dart';
import '../domain/image_size.dart';
import '../domain/image_variants.dart';

/// Design samples with local resources and synthetic identifiers.
final demoArtworkDetails = List<ArtworkDetail>.unmodifiable([
  _sample(
    id: 'night',
    title: '夜行电车',
    artistId: 'demo-artist-rabbit',
    artistName: '神秘大兔',
    width: 768,
    height: 1376,
    tags: ['夜景', '人物'],
  ),
  _sample(
    id: 'lace',
    title: '午后花园',
    artistId: 'demo-artist-ann',
    artistName: 'Ann',
    width: 768,
    height: 1376,
    tags: ['日常', '人物'],
  ),
  _sample(
    id: 'pumpkin',
    title: 'グレーターポムケン',
    artistId: 'demo-artist-suke',
    artistName: 'SukeP',
    width: 768,
    height: 1376,
    tags: ['奇幻', '原创'],
  ),
  _sample(
    id: 'silver',
    title: '蓝调肖像',
    artistId: 'demo-artist-asylum',
    artistName: '冰宫 Asylum',
    width: 1024,
    height: 1024,
    tags: ['人物', '原创'],
  ),
  _sample(
    id: 'window',
    title: '窗边的午后',
    artistId: 'demo-artist-shirakawa',
    artistName: '白川',
    width: 768,
    height: 1376,
    tags: ['日常', '人物'],
  ),
  _sample(
    id: 'twins',
    title: '双子的花园',
    artistId: 'demo-artist-ann',
    artistName: 'Ann',
    width: 1100,
    height: 467,
    tags: ['奇幻', '原创'],
  ),
]);

ArtworkDetail _sample({
  required String id,
  required String title,
  required String artistId,
  required String artistName,
  required int width,
  required int height,
  required List<String> tags,
}) {
  final resource = Uri.parse('asset:///assets/demo/$id.webp');
  final images = ImageVariants(
    medium: resource,
    large: resource,
    original: resource,
  );
  final size = ImageSize(width: width, height: height);
  return ArtworkDetail(
    artwork: Artwork(
      id: id,
      title: title,
      artist: Artist(id: artistId, name: artistName),
      kind: ArtworkKind.illustration,
      images: images,
      size: size,
      pageCount: 1,
      tags: tags.map((name) => ArtworkTag(name: name)).toList(),
      isBookmarked: false,
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

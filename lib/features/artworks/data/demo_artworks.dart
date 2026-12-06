import '../domain/artist.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_page.dart';
import '../domain/artwork_tag.dart';
import '../domain/artwork_series.dart';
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

/// Reader-only samples reuse existing assets without changing the main feed.
final demoUgoiraDetail = ArtworkDetail(
  artwork: Artwork(
    id: 'demo-ugoira',
    title: '画纸上的轨迹',
    artist: const Artist(id: 'demo-animation-artist', name: 'Pixivo 动图示例'),
    images: ImageVariants(
      medium: Uri.parse('asset:///assets/demo/ugoira.png'),
      large: Uri.parse('asset:///assets/demo/ugoira.png'),
    ),
    kind: ArtworkKind.ugoira,
    pageCount: 1,
    size: ImageSize(width: 160, height: 160),
  ),
);

/// Reader-only samples reuse existing assets without changing the main feed.
final demoMangaDetails = [
  for (var chapter = 0; chapter < 2; chapter++)
    ArtworkDetail(
      artwork: Artwork(
        id: 'demo-chapter-${chapter + 1}',
        title: '第 ${chapter + 1} 章 · 阅读示例',
        artist: const Artist(id: 'demo-artist-ann', name: '示例作者'),
        images: demoArtworkDetails[chapter].artwork.images,
        kind: ArtworkKind.manga,
        pageCount: 4,
        isBookmarked: false,
        series: const ArtworkSeries(id: 'demo-manga', title: '窗与庭院 · 本地阅读示例'),
      ),
      pages: [
        for (var page = 0; page < 4; page++)
          ArtworkPage(
            index: page,
            images:
                demoArtworkDetails[(chapter + page) % demoArtworkDetails.length]
                    .artwork
                    .images,
            size:
                demoArtworkDetails[(chapter + page) % demoArtworkDetails.length]
                    .artwork
                    .size,
          ),
      ],
    ),
];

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

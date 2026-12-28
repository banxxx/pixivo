import '../domain/artist.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_page.dart';
import '../domain/artwork_tag.dart';
import '../domain/artwork_series.dart';
import '../domain/image_size.dart';
import '../domain/image_variants.dart';

// Paired captions belong only to the bundled artwork catalogue.
const sampleCaptions = {
  'night': (
    'The last train glides past a sea of city lights.',
    '末班电车驶过一片城市灯海。',
  ),
  'lace': ('A quiet afternoon among flowers and lace.', '花丛和蕾丝之间，安静的午后。'),
  'pumpkin': (
    'A pumpkin knight walks through the mist by moonlight.',
    '南瓜骑士踏着月色穿过雾林。',
  ),
  'silver': ('Blue shadows settle on silver hair.', '蓝色的影子落在银发上。'),
  'window': ('Listening to the rain beside the window.', '坐在窗边，听一场雨。'),
  'twins': ('Two sisters meet in a garden of light.', '姐妹俩在光影交织的庭院相遇。'),
};
// Statistics are supplied only when the interactive sample catalogue is used.
List<ArtworkDetail> interactiveArtworkSamples() => [
  for (final (i, detail) in demoArtworkDetails.indexed)
    _withStatistics(detail, i),
];
ArtworkDetail _withStatistics(ArtworkDetail detail, int index) {
  final a = detail.artwork;
  final multi = index == 0;
  return ArtworkDetail(
    artwork: Artwork(
      id: a.id,
      title: a.title,
      artist: a.artist,
      images: a.images,
      kind: a.kind,
      size: a.size,
      pageCount: multi ? 5 : 1,
      tags: a.tags,
      isBookmarked: false,
      createdAt: a.id == 'pumpkin'
          ? DateTime.now().toUtc().subtract(const Duration(days: 2))
          : DateTime.utc(2026, 12, 2 - index),
      bookmarkCount: const [1980, 5200, 780, 4320, 1100, 8570][index],
      commentCount: a.id == 'pumpkin' ? 6603 : 2,
      viewCount: 108184 - index * 11031,
      aiType: index == 5 ? 2 : 1,
    ),
    caption: sampleCaptions[a.id]!.$1,
    pages: multi
        ? [
            for (final (i, d) in demoArtworkDetails.take(5).indexed)
              ArtworkPage(
                index: i,
                images: d.artwork.images,
                size: d.artwork.size,
              ),
          ]
        : detail.pages,
  );
}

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
    artistName: 'SikeP',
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

/// Reader and category samples reuse assets outside the main feed.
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
    tags: [ArtworkTag(name: '动图')],
    createdAt: DateTime.utc(2026, 12, 1),
    aiType: 1,
    pageCount: 1,
    size: ImageSize(width: 160, height: 160),
  ),
);

/// Reader and category samples reuse assets outside the main feed.
final demoMangaDetails = [
  for (var chapter = 0; chapter < 2; chapter++)
    ArtworkDetail(
      artwork: Artwork(
        id: 'demo-chapter-${chapter + 1}',
        title: '第 ${chapter + 1} 章 · 阅读示例',
        artist: const Artist(id: 'demo-artist-ann', name: 'Ann'),
        images: demoArtworkDetails[chapter].artwork.images,
        kind: ArtworkKind.manga,
        tags: [
          ArtworkTag(name: '漫画'),
          ArtworkTag(name: '窗与庭院'),
        ],
        createdAt: DateTime.utc(2026, 12, 1 + chapter),
        aiType: 1,
        size: demoArtworkDetails[chapter].artwork.size,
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

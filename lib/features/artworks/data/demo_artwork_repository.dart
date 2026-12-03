import '../domain/artwork.dart';

/// Local design samples. Replace this repository when the API is connected.
class DemoArtworkRepository implements ArtworkRepository {
  static const artworks = <Artwork>[
    Artwork(
      id: 'night',
      title: '夜行电车',
      author: '神秘大兔',
      assetPath: 'assets/demo/night.webp',
      width: 768,
      height: 1376,
      tags: ['夜景', '人物'],
    ),
    Artwork(
      id: 'lace',
      title: '午后花园',
      author: 'Ann',
      assetPath: 'assets/demo/lace.webp',
      width: 768,
      height: 1376,
      tags: ['日常', '人物'],
    ),
    Artwork(
      id: 'pumpkin',
      title: 'グレーターポムケン',
      author: 'SukeP',
      assetPath: 'assets/demo/pumpkin.webp',
      width: 768,
      height: 1376,
      tags: ['奇幻', '原创'],
    ),
    Artwork(
      id: 'silver',
      title: '蓝调肖像',
      author: '冰宫 Asylum',
      assetPath: 'assets/demo/silver.webp',
      width: 1024,
      height: 1024,
      tags: ['人物', '原创'],
    ),
    Artwork(
      id: 'window',
      title: '窗边的午后',
      author: '白川',
      assetPath: 'assets/demo/window.webp',
      width: 768,
      height: 1376,
      tags: ['日常', '人物'],
    ),
    Artwork(
      id: 'twins',
      title: '双子的花园',
      author: 'Ann',
      assetPath: 'assets/demo/twins.webp',
      width: 1100,
      height: 467,
      tags: ['奇幻', '原创'],
    ),
  ];

  @override
  Future<List<Artwork>> fetchFeed() async => artworks;

  @override
  Future<Artwork?> findById(String id) async {
    for (final artwork in artworks) {
      if (artwork.id == id) return artwork;
    }
    return null;
  }
}

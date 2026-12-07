import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';

export 'main_discovery_fakes.dart';

const homeDisplayModes = <String, ArtworkDisplayPreferences>{
  'A5': ArtworkDisplayPreferences(compactColumns: 1),
  'A6': ArtworkDisplayPreferences(compactColumns: 3),
  'A7': ArtworkDisplayPreferences(pureImages: true),
  'A8': ArtworkDisplayPreferences(typePosition: ArtworkTypePosition.inside),
  'A9': ArtworkDisplayPreferences(
    infoPosition: ArtworkInfoPosition.inside,
    typePosition: ArtworkTypePosition.inside,
  ),
  'A10': ArtworkDisplayPreferences(expandedColumns: 5),
};

List<ArtworkDetail> homeDisplayDetails({
  bool broken = false,
  bool sensitive = false,
}) => [
  for (var i = 0; i < 36; i++)
    _detail(i, broken: broken && i == 0, sensitive: sensitive && i == 0),
];

ArtworkDetail _detail(int i, {required bool broken, required bool sensitive}) {
  const assets = ['night', 'lace', 'silver', 'pumpkin', 'window', 'twins'];
  const titles = ['夜行电车', '午后花园', '蓝调肖像', '万圣夜', '窗边的午后', '相似却又不同'];
  final images = ImageVariants(
    medium: Uri.parse(
      'asset:///assets/demo/${broken ? 'synthetic-missing' : assets[i % 6]}.webp',
    ),
  );
  final size = ImageSize(
    width: 1000,
    height: [1380, 1150, 1380, 1040, 1150, 1040][i % 6],
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-display-$i',
      title: titles[i % 6],
      artist: Artist(
        id: 'synthetic-author-${i % 3}',
        name: '合成画师 ${i % 3 + 1}',
        avatarUrl: Uri.parse(
          'asset:///assets/demo/${assets[(i + 2) % 6]}.webp',
        ),
      ),
      images: images,
      size: size,
      kind: ArtworkKind.illustration,
      pageCount: i % 6 == 0 ? 8 : 1,
      isBookmarked: false,
      ageRestriction: sensitive ? 1 : 0,
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

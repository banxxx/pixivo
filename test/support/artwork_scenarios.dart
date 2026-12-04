import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

/// All metadata is synthetic; local images are existing development samples.
List<ArtworkDetail> artworkScenarios() {
  final firstImage = ImageVariants(
    large: Uri.parse('asset:///assets/demo/night.webp'),
  );
  final lastImage = ImageVariants(
    large: Uri.parse('asset:///assets/demo/silver.webp'),
  );
  return [
    ArtworkDetail(
      artwork: Artwork(
        id: 'synthetic-single',
        title: '合成单图',
        artist: const Artist(
          id: 'synthetic-artist',
          name: '示例作者',
          isFollowed: true,
        ),
        kind: ArtworkKind.illustration,
        images: firstImage,
        size: ImageSize(width: 768, height: 1376),
        pageCount: 1,
        tags: [ArtworkTag(name: '风景')],
        createdAt: DateTime.utc(2026, 12, 1),
      ),
      pages: [
        ArtworkPage(
          index: 0,
          images: firstImage,
          size: ImageSize(width: 768, height: 1376),
        ),
      ],
      caption: '第一张合成示例。',
    ),
    ArtworkDetail(
      artwork: Artwork(
        id: 'synthetic-multi',
        title: '合成多图',
        artist: const Artist(id: 'synthetic-artist', name: '示例作者'),
        kind: ArtworkKind.manga,
        images: firstImage,
        pageCount: 3,
        tags: [ArtworkTag(name: '风景画')],
        createdAt: DateTime.utc(2026, 12, 2),
      ),
      pages: [
        ArtworkPage(index: 0, images: firstImage),
        ArtworkPage(index: 2, images: lastImage),
      ],
      caption: '第二页尚无资源。',
    ),
    ArtworkDetail(
      artwork: Artwork(
        id: 'synthetic-missing',
        title: '',
        artist: const Artist(),
        kind: ArtworkKind.unknown,
        images: const ImageVariants(),
      ),
    ),
  ];
}

class FailingArtworkRepository extends DemoArtworkRepository {
  FailingArtworkRepository({super.details});

  bool failFeed = true;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (failFeed) {
      return Future.error(const AppFailure(AppFailureKind.network));
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/home/application/home_category_feed.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

void main() {
  test('animation filter retains cursor and exposes manual continuation through empty pages', () async {
    final repo = DemoArtworkRepository(
      pageSize: 1,
      details: [
        for (final kind in [ArtworkKind.illustration, ArtworkKind.ugoira])
          ArtworkDetail(
            artwork: Artwork(
              id: kind.name,
              title: '合成',
              artist: const Artist(id: 'synthetic', name: '合成'),
              images: const ImageVariants(),
              kind: kind,
              isBookmarked: false,
            ),
            pages: const [],
            caption: '',
          ),
      ],
    );
    final c = ProviderContainer(
      overrides: [artworkRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final provider = homeCategoryFeedProvider(StartupDestination.animation);
    final sub = c.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    final original = c.read(artworkFeedProvider(const FeedQuery.recommended()));
    expect(c.read(provider).items, isEmpty);
    expect(c.read(provider).requiresManualLoad, true);
    expect(c.read(provider).nextCursor, same(original.nextCursor));
    await c
        .read(artworkFeedProvider(const FeedQuery.recommended()).notifier)
        .loadMore();
    expect(c.read(provider).items.single.kind, ArtworkKind.ugoira);
    expect(
      c
          .read(homeCategoryFeedProvider(StartupDestination.illustration))
          .items
          .single
          .kind,
      ArtworkKind.illustration,
    );
    expect(
      homeFeedQuery(StartupDestination.manga),
      const FeedQuery.recommended(contentType: ArtworkContentType.manga),
    );
  });
}

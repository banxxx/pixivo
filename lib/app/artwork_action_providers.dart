import '../features/artworks/application/artwork_actions_provider.dart';
import '../features/artworks/data/platform_artwork_link_actions.dart';
import '../features/artworks/data/platform_artwork_share_image_actions.dart';
import '../features/artists/application/artist_link_actions_provider.dart';
import '../features/artists/data/platform_artist_link_actions.dart';
import '../features/content_control/application/blocking_scope.dart';
import '../features/content_control/data/platform_blocking_links.dart';
import '../features/novels/application/novel_link_actions_provider.dart';
import '../features/novels/data/platform_novel_link_actions.dart';
import '../features/spotlights/application/spotlight_detail_providers.dart';
import '../features/spotlights/data/platform_spotlight_link_actions.dart';

final artworkActionPlatformOverrides = [
  spotlightLinksProvider.overrideWith((ref) => PlatformSpotlightLinkActions()),
  novelLinkActionsProvider.overrideWith((ref) => PlatformNovelLinkActions()),
  blockingLinksProvider.overrideWith((ref) => PlatformBlockingLinks()),
  artistLinkActionsProvider.overrideWith((ref) => PlatformArtistLinkActions()),
  artworkLinkActionsProvider.overrideWith(
    (ref) => PlatformArtworkLinkActions(),
  ),
  artworkShareImageActionsProvider.overrideWith(
    (ref) => PlatformArtworkShareImageActions(),
  ),
];

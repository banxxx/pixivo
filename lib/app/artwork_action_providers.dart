import '../features/artworks/application/artwork_actions_provider.dart';
import '../features/artworks/data/platform_artwork_link_actions.dart';
import '../features/artists/application/artist_link_actions_provider.dart';
import '../features/artists/data/platform_artist_link_actions.dart';
import '../features/content_control/application/blocking_scope.dart';
import '../features/content_control/data/platform_blocking_links.dart';

final artworkActionPlatformOverrides = [
  blockingLinksProvider.overrideWith((ref) => PlatformBlockingLinks()),
  artistLinkActionsProvider.overrideWith((ref) => PlatformArtistLinkActions()),
  artworkLinkActionsProvider.overrideWith(
    (ref) => PlatformArtworkLinkActions(),
  ),
];

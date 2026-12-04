import '../../../core/network/cancellation_signal.dart';
import '../../artworks/data/demo_artworks.dart';
import '../../artworks/domain/artwork.dart';
import '../domain/discovery_repository.dart';
import '../domain/trending_tag.dart';

/// Local topics derived from the same synthetic works as the demo feed.
final class DemoDiscoveryRepository implements DiscoveryRepository {
  DemoDiscoveryRepository({List<Artwork>? artworks})
    : _artworks = List.unmodifiable(
        artworks ?? demoArtworkDetails.map((detail) => detail.artwork),
      );

  final List<Artwork> _artworks;

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final topics = <String, TrendingTag>{};
    for (final artwork in _artworks) {
      for (final tag in artwork.tags) {
        topics.putIfAbsent(
          tag.name,
          () => TrendingTag(
            name: tag.name,
            translatedName: tag.translatedName,
            artwork: artwork,
          ),
        );
      }
    }
    return List.unmodifiable(topics.values);
  }
}

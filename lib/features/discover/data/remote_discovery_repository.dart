import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../artworks/data/mappers/artwork_mapper.dart';
import '../../artworks/domain/artwork.dart';
import '../domain/discovery_repository.dart';
import '../domain/trending_tag.dart';

final class RemoteDiscoveryRepository implements DiscoveryRepository {
  RemoteDiscoveryRepository({
    required PixivApiClient client,
    ArtworkMapper? mapper,
    this.filter,
  }) : _client = client,
       _mapper =
           mapper ?? ArtworkMapper(allowedApiHosts: {client.baseUri.host});

  final PixivApiClient _client;
  final ArtworkMapper _mapper;
  final String? filter;

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    final response = await _client.get(
      PixivEndpoint.trendingTags,
      session: session,
      query: {'filter': ?filter},
      cancellation: cancellation,
    );
    cancellation?.throwIfCancelled();
    if (!_client.isCurrent(session)) throw const RequestCancelled();
    if (response is! Map<String, dynamic> || response['trend_tags'] is! List) {
      throw const AppFailure(AppFailureKind.invalidData);
    }

    final rawTags = response['trend_tags'] as List;
    final tags = <String, TrendingTag>{};
    for (final rawTag in rawTags) {
      if (rawTag is! Map<String, dynamic>) continue;
      final name = _optionalText(rawTag['tag']);
      if (name == null) continue;
      tags.putIfAbsent(
        name,
        () => TrendingTag(
          name: name,
          translatedName: _optionalText(rawTag['translated_name']),
          artwork: _cover(rawTag['illust']),
        ),
      );
    }
    if (rawTags.isNotEmpty && tags.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return List.unmodifiable(tags.values);
  }

  Artwork? _cover(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    try {
      return _mapper.mapArtwork(value);
    } on AppFailure catch (failure) {
      if (failure.kind == AppFailureKind.invalidData ||
          failure.kind == AppFailureKind.permissionDenied) {
        return null;
      }
      rethrow;
    }
  }
}

String? _optionalText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

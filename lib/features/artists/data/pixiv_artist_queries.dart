import '../../../core/network/pixiv_endpoint.dart';
import '../domain/artist_query.dart';

PixivEndpoint endpointForArtists(ArtistQuery query) => switch (query) {
  RecommendedArtistsQuery() => PixivEndpoint.recommendedArtists,
  SearchArtistsQuery() => PixivEndpoint.searchArtists,
  FollowingArtistsQuery() => PixivEndpoint.followingArtists,
  FollowersQuery() => PixivEndpoint.followers,
  MyPixivQuery() => PixivEndpoint.myPixiv,
};

Map<String, Object?> parametersForArtists(
  ArtistQuery query, {
  String? filter,
}) => {
  if (filter != null &&
      query is! FollowingArtistsQuery &&
      query is! MyPixivQuery)
    'filter': filter,
  ...switch (query) {
    RecommendedArtistsQuery() => <String, Object?>{},
    SearchArtistsQuery(:final word) => {'word': word, 'sort': 'date_desc'},
    FollowingArtistsQuery(:final userId, :final visibility) => {
      'user_id': userId,
      'restrict': visibility.name,
    },
    FollowersQuery(:final userId) => {'user_id': userId},
    MyPixivQuery(:final userId) => {'user_id': userId},
  },
};

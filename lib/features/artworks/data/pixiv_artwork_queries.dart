import '../../../core/network/pixiv_endpoint.dart';
import '../domain/feed_query.dart';

PixivEndpoint endpointForFeed(FeedQuery query) => switch (query) {
  RecommendedFeedQuery() => PixivEndpoint.recommended,
  LatestFeedQuery() => PixivEndpoint.latest,
  RankingFeedQuery() => PixivEndpoint.ranking,
  SearchFeedQuery() => PixivEndpoint.search,
  FollowingFeedQuery() => PixivEndpoint.following,
  BookmarksFeedQuery() => PixivEndpoint.bookmarks,
  ArtistWorksFeedQuery() => PixivEndpoint.artistWorks,
  RelatedFeedQuery() => PixivEndpoint.related,
};

Map<String, Object?> parametersForFeed(FeedQuery query, {String? filter}) {
  final parameters = <String, Object?>{
    if (filter != null && query is! FollowingFeedQuery) 'filter': filter,
  };
  parameters.addAll(switch (query) {
    RecommendedFeedQuery(:final contentType) => {
      'content_type': _contentType(contentType),
    },
    LatestFeedQuery(:final contentType) => {
      'content_type': _contentType(contentType),
    },
    RankingFeedQuery(:final mode, :final date) => {
      'mode': switch (mode) {
        RankingMode.day => 'day',
        RankingMode.week => 'week',
        RankingMode.month => 'month',
        RankingMode.weekRookie => 'week_rookie',
        RankingMode.weekOriginal => 'week_original',
        RankingMode.dayMale => 'day_male',
        RankingMode.dayFemale => 'day_female',
        RankingMode.dayManga => 'day_manga',
        RankingMode.dayAi => 'day_ai',
      },
      'date': ?date,
    },
    SearchFeedQuery(
      :final word,
      :final target,
      :final sort,
      :final startDate,
      :final endDate,
      :final showAi,
    ) =>
      {
        'word': word,
        'search_target': switch (target) {
          SearchTarget.partialMatchForTags => 'partial_match_for_tags',
          SearchTarget.exactMatchForTags => 'exact_match_for_tags',
          SearchTarget.titleAndCaption => 'title_and_caption',
        },
        'sort': switch (sort) {
          SearchSort.dateDescending => 'date_desc',
          SearchSort.dateAscending => 'date_asc',
        },
        'start_date': ?startDate,
        'end_date': ?endDate,
        if (showAi != null) 'search_ai_type': showAi ? 1 : 0,
      },
    FollowingFeedQuery(:final visibility) => {'restrict': visibility.name},
    BookmarksFeedQuery(:final userId, :final visibility, :final tag) => {
      'user_id': userId,
      'restrict': visibility.name,
      'tag': ?tag,
    },
    ArtistWorksFeedQuery(:final artistId, :final contentType) => {
      'user_id': artistId,
      'type': _contentType(contentType),
    },
    RelatedFeedQuery(:final artworkId) => {'illust_id': artworkId},
  });
  return parameters;
}

String _contentType(ArtworkContentType type) => switch (type) {
  ArtworkContentType.illustration => 'illust',
  ArtworkContentType.manga => 'manga',
};

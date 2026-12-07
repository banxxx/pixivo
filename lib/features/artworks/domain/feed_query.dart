import 'bookmark_visibility.dart';

enum ArtworkContentType { illustration, manga }

enum RankingMode {
  day,
  week,
  month,
  weekRookie,
  weekOriginal,
  dayMale,
  dayFemale,
  dayManga,
  dayAi,
}

enum SearchTarget { partialMatchForTags, exactMatchForTags, titleAndCaption }

enum SearchSort { dateDescending, dateAscending }

sealed class FeedQuery {
  const FeedQuery();

  const factory FeedQuery.recommended({ArtworkContentType contentType}) =
      RecommendedFeedQuery;

  const factory FeedQuery.latest({ArtworkContentType contentType}) =
      LatestFeedQuery;

  factory FeedQuery.ranking({RankingMode mode, String? date}) =
      RankingFeedQuery;

  factory FeedQuery.search({
    required String word,
    SearchTarget target,
    SearchSort sort,
    String? startDate,
    String? endDate,
    bool? showAi,
  }) = SearchFeedQuery;

  const factory FeedQuery.following({BookmarkVisibility visibility}) =
      FollowingFeedQuery;

  factory FeedQuery.bookmarks({
    required String userId,
    BookmarkVisibility visibility,
    String? tag,
  }) = BookmarksFeedQuery;

  factory FeedQuery.artistWorks({
    required String artistId,
    ArtworkContentType contentType,
  }) = ArtistWorksFeedQuery;

  factory FeedQuery.related(String artworkId) = RelatedFeedQuery;

  Object get _identity;

  @override
  bool operator ==(Object other) =>
      other is FeedQuery &&
      runtimeType == other.runtimeType &&
      _identity == other._identity;

  @override
  int get hashCode => Object.hash(runtimeType, _identity);
}

final class RecommendedFeedQuery extends FeedQuery {
  const RecommendedFeedQuery({
    this.contentType = ArtworkContentType.illustration,
  });

  final ArtworkContentType contentType;

  @override
  Object get _identity => (contentType,);
}

final class LatestFeedQuery extends FeedQuery {
  const LatestFeedQuery({this.contentType = ArtworkContentType.illustration});

  final ArtworkContentType contentType;

  @override
  Object get _identity => (contentType,);
}

final class RankingFeedQuery extends FeedQuery {
  RankingFeedQuery({this.mode = RankingMode.day, this.date}) {
    _validateDate(date, 'date');
  }

  final RankingMode mode;
  final String? date;

  @override
  Object get _identity => (mode, date);
}

final class SearchFeedQuery extends FeedQuery {
  SearchFeedQuery({
    required this.word,
    this.target = SearchTarget.partialMatchForTags,
    this.sort = SearchSort.dateDescending,
    this.startDate,
    this.endDate,
    this.showAi,
  }) {
    _requireNonBlank(word, 'word');
    _validateDate(startDate, 'startDate');
    _validateDate(endDate, 'endDate');
    if (startDate != null &&
        endDate != null &&
        startDate!.compareTo(endDate!) > 0) {
      throw ArgumentError(
        'The search start date must not follow the end date.',
      );
    }
  }

  final String word;
  final SearchTarget target;
  final SearchSort sort;
  final String? startDate;
  final String? endDate;
  final bool? showAi;

  @override
  Object get _identity => (word, target, sort, startDate, endDate, showAi);
}

final class FollowingFeedQuery extends FeedQuery {
  const FollowingFeedQuery({this.visibility = BookmarkVisibility.public});

  final BookmarkVisibility visibility;

  @override
  Object get _identity => (visibility,);
}

final class BookmarksFeedQuery extends FeedQuery {
  BookmarksFeedQuery({
    required this.userId,
    this.visibility = BookmarkVisibility.public,
    this.tag,
  }) {
    _requireNonBlank(userId, 'userId');
  }

  final String userId;
  final BookmarkVisibility visibility;
  final String? tag;

  @override
  Object get _identity => (userId, visibility, tag);
}

final class ArtistWorksFeedQuery extends FeedQuery {
  ArtistWorksFeedQuery({
    required this.artistId,
    this.contentType = ArtworkContentType.illustration,
  }) {
    _requireNonBlank(artistId, 'artistId');
  }

  final String artistId;
  final ArtworkContentType contentType;

  @override
  Object get _identity => (artistId, contentType);
}

final class RelatedFeedQuery extends FeedQuery {
  RelatedFeedQuery(this.artworkId) {
    _requireNonBlank(artworkId, 'artworkId');
  }

  final String artworkId;

  @override
  Object get _identity => (artworkId,);
}

void _requireNonBlank(String value, String parameter) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, parameter, 'Must not be blank.');
  }
}

void _validateDate(String? value, String parameter) {
  if (value == null) return;
  final parsed = DateTime.tryParse(value);
  final validFormat = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);
  if (!validFormat ||
      parsed == null ||
      parsed.toIso8601String().substring(0, 10) != value) {
    throw ArgumentError.value(
      value,
      parameter,
      'Expected a valid YYYY-MM-DD date.',
    );
  }
}

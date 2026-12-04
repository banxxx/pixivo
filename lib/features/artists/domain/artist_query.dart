import '../../artworks/domain/bookmark_visibility.dart';

sealed class ArtistQuery {
  const ArtistQuery();

  const factory ArtistQuery.recommended() = RecommendedArtistsQuery;

  factory ArtistQuery.search(String word) = SearchArtistsQuery;

  factory ArtistQuery.following({
    required String userId,
    BookmarkVisibility visibility,
  }) = FollowingArtistsQuery;

  factory ArtistQuery.followers(String userId) = FollowersQuery;

  factory ArtistQuery.myPixiv(String userId) = MyPixivQuery;

  Object get _identity;

  @override
  bool operator ==(Object other) =>
      other is ArtistQuery &&
      runtimeType == other.runtimeType &&
      _identity == other._identity;

  @override
  int get hashCode => Object.hash(runtimeType, _identity);
}

final class RecommendedArtistsQuery extends ArtistQuery {
  const RecommendedArtistsQuery();

  @override
  Object get _identity => ();
}

final class SearchArtistsQuery extends ArtistQuery {
  SearchArtistsQuery(this.word) {
    _requireNonBlank(word);
  }

  final String word;

  @override
  Object get _identity => (word,);
}

final class FollowingArtistsQuery extends ArtistQuery {
  FollowingArtistsQuery({
    required this.userId,
    this.visibility = BookmarkVisibility.public,
  }) {
    _requireNonBlank(userId);
  }

  final String userId;
  final BookmarkVisibility visibility;

  @override
  Object get _identity => (userId, visibility);
}

final class FollowersQuery extends ArtistQuery {
  FollowersQuery(this.userId) {
    _requireNonBlank(userId);
  }

  final String userId;

  @override
  Object get _identity => (userId,);
}

final class MyPixivQuery extends ArtistQuery {
  MyPixivQuery(this.userId) {
    _requireNonBlank(userId);
  }

  final String userId;

  @override
  Object get _identity => (userId,);
}

void _requireNonBlank(String value) {
  if (value.trim().isEmpty) {
    throw ArgumentError('Artist queries require a nonblank value.');
  }
}

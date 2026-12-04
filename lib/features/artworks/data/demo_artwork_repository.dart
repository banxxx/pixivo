import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'demo_artworks.dart';

/// Deterministic local data for UI development. All writes are session-only.
class DemoArtworkRepository implements ArtworkRepository {
  DemoArtworkRepository({
    this.pageSize = 20,
    List<ArtworkDetail>? details,
    this.accountScope = 'demo',
    this.accountEpoch = 0,
  }) : _details = List.unmodifiable(details ?? demoArtworkDetails) {
    if (pageSize < 1) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    for (final detail in _details) {
      if (_byId.containsKey(detail.artwork.id)) {
        throw ArgumentError('Demo artwork IDs must be unique.');
      }
      _byId[detail.artwork.id] = detail;
      if (detail.artwork.isBookmarked == true) {
        _bookmarks[detail.artwork.id] = _DemoBookmark(
          visibility: BookmarkVisibility.public,
          tags: const [],
        );
      }
    }
  }

  static final artworks = List<Artwork>.unmodifiable(
    demoArtworkDetails.map((detail) => detail.artwork),
  );

  final int pageSize;
  final String accountScope;
  final int accountEpoch;
  final List<ArtworkDetail> _details;
  final Map<String, ArtworkDetail> _byId = {};
  final Map<String, _DemoBookmark> _bookmarks = {};
  final Object _cursorOwner = Object();
  int _revision = 0;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    var offset = 0;
    if (cursor != null) {
      if (cursor is! _DemoPageCursor ||
          !identical(cursor.owner, _cursorOwner) ||
          cursor.query != query ||
          cursor.accountScope != accountScope ||
          cursor.accountEpoch != accountEpoch ||
          cursor.revision != _revision) {
        throw const AppFailure(
          AppFailureKind.invalidData,
          endpoint: 'demoFeed',
        );
      }
      offset = cursor.offset;
    }
    final matches = _select(query);
    final page = matches
        .skip(offset)
        .take(pageSize)
        .map(_withBookmark)
        .toList();
    final nextOffset = offset + page.length;
    return PageResult(
      items: page,
      nextCursor: nextOffset < matches.length
          ? _DemoPageCursor(
              owner: _cursorOwner,
              query: query,
              accountScope: accountScope,
              accountEpoch: accountEpoch,
              revision: _revision,
              offset: nextOffset,
            )
          : null,
    );
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final detail = _findDetail(artworkId);
    return ArtworkDetail(
      artwork: _withBookmark(detail.artwork),
      pages: detail.pages,
      caption: detail.caption,
    );
  }

  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    _findDetail(artworkId);
    _bookmarks[artworkId] = _DemoBookmark(visibility: visibility, tags: tags);
    _revision++;
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    _findDetail(artworkId);
    if (_bookmarks.remove(artworkId) != null) _revision++;
  }

  ArtworkDetail _findDetail(String id) {
    final detail = _byId[id];
    if (detail == null) {
      throw const AppFailure(AppFailureKind.notFound, endpoint: 'demoDetail');
    }
    return detail;
  }

  Artwork _withBookmark(Artwork artwork) =>
      artwork.withBookmark(_bookmarks.containsKey(artwork.id));

  List<Artwork> _select(FeedQuery query) {
    final all = _details.map((detail) => detail.artwork);
    final Iterable<Artwork> selected = switch (query) {
      RecommendedFeedQuery(:final contentType) => all.where(
        (artwork) => _matchesContent(artwork, contentType),
      ),
      LatestFeedQuery(:final contentType) => all.where(
        (artwork) => _matchesContent(artwork, contentType),
      ),
      RankingFeedQuery() => all,
      SearchFeedQuery() => all.where(
        (artwork) => _matchesSearch(artwork, query),
      ),
      FollowingFeedQuery() => all.where(
        (artwork) => artwork.artist.isFollowed == true,
      ),
      BookmarksFeedQuery(:final userId, :final visibility, :final tag) =>
        userId == accountScope
            ? all.where((artwork) {
                final bookmark = _bookmarks[artwork.id];
                return bookmark != null &&
                    bookmark.visibility == visibility &&
                    (tag == null || bookmark.tags.contains(tag));
              })
            : const [],
      ArtistWorksFeedQuery(:final artistId, :final contentType) => all.where(
        (artwork) =>
            artwork.artist.id == artistId &&
            _matchesContent(artwork, contentType),
      ),
      RelatedFeedQuery(:final artworkId) => all.where(
        (artwork) => artwork.id != artworkId,
      ),
    };
    final result = selected.toList();
    // Local ordering is deterministic; it does not emulate Pixiv ranking.
    if (query is SearchFeedQuery || query is LatestFeedQuery) {
      final ascending =
          query is SearchFeedQuery && query.sort == SearchSort.dateAscending;
      final positions = {
        for (var index = 0; index < result.length; index++)
          result[index].id: index,
      };
      result.sort((first, second) {
        final firstDate = first.createdAt;
        final secondDate = second.createdAt;
        if (firstDate == secondDate) {
          return positions[first.id]!.compareTo(positions[second.id]!);
        }
        if (firstDate == null) return 1;
        if (secondDate == null) return -1;
        final order = firstDate.compareTo(secondDate);
        return ascending ? order : -order;
      });
    }
    return result;
  }

  bool _matchesContent(Artwork artwork, ArtworkContentType contentType) =>
      contentType == ArtworkContentType.manga
      ? artwork.kind == ArtworkKind.manga
      : artwork.kind != ArtworkKind.manga;

  bool _matchesSearch(Artwork artwork, SearchFeedQuery query) {
    final word = query.word;
    final textMatches = switch (query.target) {
      SearchTarget.partialMatchForTags => artwork.tags.any(
        (tag) => tag.name.contains(word),
      ),
      SearchTarget.exactMatchForTags => artwork.tags.any(
        (tag) => tag.name == word,
      ),
      SearchTarget.titleAndCaption =>
        artwork.title.contains(word) ||
            _byId[artwork.id]!.caption.contains(word),
    };
    if (!textMatches) return false;
    final createdAt = artwork.createdAt;
    if (query.startDate == null && query.endDate == null) return true;
    if (createdAt == null) return false;
    final date = createdAt.toIso8601String().substring(0, 10);
    return (query.startDate == null || date.compareTo(query.startDate!) >= 0) &&
        (query.endDate == null || date.compareTo(query.endDate!) <= 0);
  }
}

class _DemoPageCursor implements PageCursor {
  const _DemoPageCursor({
    required this.owner,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
    required this.revision,
    required this.offset,
  });

  final Object owner;
  final FeedQuery query;
  final String accountScope;
  final int accountEpoch;
  final int revision;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is _DemoPageCursor &&
      identical(owner, other.owner) &&
      query == other.query &&
      accountScope == other.accountScope &&
      accountEpoch == other.accountEpoch &&
      revision == other.revision &&
      offset == other.offset;

  @override
  int get hashCode =>
      Object.hash(owner, query, accountScope, accountEpoch, revision, offset);
}

class _DemoBookmark {
  _DemoBookmark({required this.visibility, required List<String> tags})
    : tags = List.unmodifiable(tags);

  final BookmarkVisibility visibility;
  final List<String> tags;
}

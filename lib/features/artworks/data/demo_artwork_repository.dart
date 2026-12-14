import '../../../core/config/demo_ranking.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import '../domain/bookmark_detail.dart';
import '../domain/bookmark_tag.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'demo_artworks.dart';
import 'demo_global_tag_editor.dart';

/// Deterministic local data for UI development. All writes are session-only.
class DemoArtworkRepository implements ArtworkRepository {
  DemoArtworkRepository({
    this.pageSize = 20,
    List<ArtworkDetail>? details,
    this.accountScope = 'demo',
    this.accountEpoch = 0,
    this.follows,
    this.sampleTags = false,
  }) : _details = List.unmodifiable(
         details ??
             (sampleTags ? interactiveArtworkSamples() : demoArtworkDetails),
       ) {
    if (pageSize < 1) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    const samples = {
      'silver': ['银发', '人物'],
      'window': ['人物'],
      'night': ['夜景', '银发'],
    };
    for (final detail in _details) {
      if (_byId.containsKey(detail.artwork.id)) {
        throw ArgumentError('Demo artwork IDs must be unique.');
      }
      _byId[detail.artwork.id] = detail;
      final tags = sampleTags ? samples[detail.artwork.id] : null;
      if (tags != null || detail.artwork.isBookmarked == true) {
        _bookmarks[detail.artwork.id] = BookmarkDetail(
          isBookmarked: true,
          visibility: BookmarkVisibility.public,
          tags: tags ?? const [],
        );
      }
    }
  }

  static final artworks = List<Artwork>.unmodifiable(
    demoArtworkDetails.map((detail) => detail.artwork),
  );

  static final _readerSamples = <String, ArtworkDetail>{
    for (final detail in [...demoMangaDetails, demoUgoiraDetail])
      detail.artwork.id: detail,
  };
  static final interactiveArtworks = List<Artwork>.unmodifiable([
    ...artworks,
    for (final detail in _readerSamples.values) detail.artwork,
  ]);

  final bool sampleTags;
  final int pageSize;
  final String accountScope;
  final int accountEpoch;
  final bool Function(String artistId, BookmarkVisibility visibility)? follows;
  final List<ArtworkDetail> _details;
  final Map<String, ArtworkDetail> _byId = {};
  final Map<String, BookmarkDetail> _bookmarks = {};
  late final tagEditor = DemoGlobalTagEditor(
    _bookmarks,
    onChanged: () => _revision++,
  );
  final Object _cursorOwner = Object();
  int _revision = 0;

  int get publicBookmarkCount => _bookmarks.values
      .where((bookmark) => bookmark.visibility == BookmarkVisibility.public)
      .length;

  int _cursorRevision(FeedQuery query) =>
      query is BookmarksFeedQuery ? _revision : 0;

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
          cursor.revision != _cursorRevision(query)) {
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
        .take(
          sampleTags && query is SearchFeedQuery ? matches.length : pageSize,
        )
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
              revision: _cursorRevision(query),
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
      caption: sampleTags && detail.caption.isEmpty
          ? sampleCaptions[artworkId]?.$1 ?? detail.caption
          : detail.caption,
    );
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final artwork = _findDetail(artworkId).artwork;
    final bookmark = _bookmarks[artworkId];
    return BookmarkDetail(
      isBookmarked: bookmark != null,
      visibility: bookmark?.visibility,
      tags: bookmark?.tags ?? const [],
      suggestedTags: artwork.tags
          .map((tag) => tag.name)
          .where((name) => !(bookmark?.tags.contains(name) ?? false))
          .toSet()
          .toList(),
    );
  }

  @override
  Future<PageResult<BookmarkTag>> fetchBookmarkTags(
    BookmarkTagsQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (query.visibility == BookmarkVisibility.private &&
        query.userId != accountScope) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    var offset = 0;
    if (cursor != null) {
      if (cursor is! _DemoBookmarkTagsCursor ||
          !identical(cursor.owner, _cursorOwner) ||
          cursor.query != query ||
          cursor.accountScope != accountScope ||
          cursor.accountEpoch != accountEpoch ||
          cursor.revision != _revision) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      offset = cursor.offset;
    }
    final counts = <String, int>{};
    if (query.userId == accountScope) {
      for (final bookmark in _bookmarks.values) {
        if (bookmark.visibility != query.visibility) continue;
        for (final tag in bookmark.tags.toSet()) {
          counts.update(tag, (count) => count + 1, ifAbsent: () => 1);
        }
      }
    }
    final page = counts.entries
        .skip(offset)
        .take(pageSize)
        .map((entry) => BookmarkTag(name: entry.key, count: entry.value))
        .toList();
    final nextOffset = offset + page.length;
    return PageResult(
      items: page,
      nextCursor: nextOffset < counts.length
          ? _DemoBookmarkTagsCursor(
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
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    _findDetail(artworkId);
    if (tags.length > 10 ||
        tags.any((tag) => tag.isEmpty || RegExp(r'\s').hasMatch(tag))) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    _bookmarks[artworkId] = BookmarkDetail(
      isBookmarked: true,
      visibility: visibility,
      tags: tags.toSet().toList(),
    );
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
    final detail = _byId[id] ?? _readerSamples[id];
    if (detail == null) {
      throw const AppFailure(AppFailureKind.notFound, endpoint: 'demoDetail');
    }
    return detail;
  }

  Artwork _withBookmark(Artwork artwork) {
    final bookmarked = _bookmarks.containsKey(artwork.id);
    final previous = artwork.isBookmarked == true;
    final count = artwork.bookmarkCount;
    final delta = (bookmarked ? 1 : 0) - (previous ? 1 : 0);
    return artwork.withBookmark(
      bookmarked,
      bookmarkCount: count == null ? null : (count + delta).clamp(0, count + 1),
    );
  }

  List<Artwork> _select(FeedQuery query) {
    final all = _details.map((detail) => detail.artwork);
    // Keep the curated recommendation order separate from the full catalogue.
    final catalogue = sampleTags
        ? all.followedBy(
            _readerSamples.entries
                .where((entry) => !_byId.containsKey(entry.key))
                .map((entry) => entry.value.artwork),
          )
        : all;
    final Iterable<Artwork> selected = switch (query) {
      RecommendedFeedQuery(contentType: ArtworkContentType.manga) =>
        catalogue.where((a) => a.kind == ArtworkKind.manga),
      RecommendedFeedQuery(:final contentType) => all.where(
        (artwork) => _matchesContent(artwork, contentType),
      ),
      LatestFeedQuery(:final contentType) => catalogue.where(
        (artwork) => _matchesContent(artwork, contentType),
      ),
      RankingFeedQuery(mode: RankingMode.dayAi) => all.where(
        (artwork) => artwork.isAiGenerated,
      ),
      RankingFeedQuery(mode: RankingMode.dayManga) => catalogue.where(
        (artwork) => artwork.kind == ArtworkKind.manga,
      ),
      RankingFeedQuery() => all,
      SearchFeedQuery() => catalogue.where(
        (artwork) => _matchesSearch(artwork, query),
      ),
      FollowingFeedQuery(:final visibility) => catalogue.where((artwork) {
        final id = artwork.artist.id;
        return follows == null
            ? artwork.artist.isFollowed == true
            : id != null && follows!(id, visibility);
      }),
      BookmarksFeedQuery(:final userId, :final visibility, :final tag) =>
        userId == accountScope
            ? _bookmarks.keys
                  .toList()
                  .reversed
                  .map((id) => _findDetail(id).artwork)
                  .where((artwork) {
                    final bookmark = _bookmarks[artwork.id];
                    return bookmark != null &&
                        bookmark.visibility == visibility &&
                        (tag == null || bookmark.tags.contains(tag));
                  })
            : const [],
      ArtistWorksFeedQuery(:final artistId, :final contentType) =>
        catalogue.where(
          (artwork) =>
              artwork.artist.id == artistId &&
              _matchesContent(artwork, contentType),
        ),
      RelatedFeedQuery(:final artworkId) => all.where(
        (artwork) => artwork.id != artworkId,
      ),
    };
    final result = selected.toList();
    if (sampleTags && query is RankingFeedQuery) {
      return demoRanking(result, query.mode.name, query.date);
    }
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
            _findDetail(artwork.id).caption.contains(word),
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

final class _DemoBookmarkTagsCursor implements PageCursor {
  const _DemoBookmarkTagsCursor({
    required this.owner,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
    required this.revision,
    required this.offset,
  });

  final Object owner;
  final BookmarkTagsQuery query;
  final String accountScope;
  final int accountEpoch;
  final int revision;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is _DemoBookmarkTagsCursor &&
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

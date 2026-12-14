import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/demo_artwork_repository.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/artist_detail.dart';
import '../domain/artist_preview.dart';
import '../domain/artist_query.dart';
import '../domain/artist_repository.dart';

/// Synthetic relationships, scoped to this repository's in-memory session.
final class DemoArtistRepository implements ArtistRepository {
  DemoArtistRepository({
    List<Artwork>? artworks,
    this.pageSize = 12,
    this.accountScope = 'demo',
    this.accountEpoch = 0,
    this.publicBookmarkCount,
    this.sampleRelations = false,
  }) : _artworks = List.unmodifiable(
         artworks ??
             (sampleRelations
                 ? DemoArtworkRepository.interactiveArtworks
                 : DemoArtworkRepository.artworks),
       ) {
    if (pageSize < 1) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    for (final artwork in _artworks) {
      final artist = artwork.artist;
      final id = artist.id;
      if (id == null || id.trim().isEmpty) continue;
      _artists.putIfAbsent(id, () => artist);
      if (artist.isFollowed == true) {
        _following[id] = BookmarkVisibility.public;
      }
    }
  }

  final bool sampleRelations;
  // Public edges only. Private follows must not contribute to mutual counts.
  Set<String> _outgoing(String id) {
    if (id == accountScope) {
      return {
        for (final entry in _following.entries)
          if (entry.value == BookmarkVisibility.public) entry.key,
      };
    }
    if (!sampleRelations) {
      return {};
    }
    final ids = _artists.keys.toList();
    final i = ids.indexOf(id);
    if (i < 0 || ids.length < 2) {
      return {};
    }
    return {
      ids[(i + 1) % ids.length],
      ids[(i + ids.length - 1) % ids.length],
      if (i.isEven) accountScope,
    };
  }

  Set<String> _incoming(String id) => {
    for (final candidate in [..._artists.keys, accountScope])
      if (_outgoing(candidate).contains(id)) candidate,
  };
  Set<String> mutual(String id) => _outgoing(id).intersection(_incoming(id));
  final int pageSize;
  final String accountScope;
  final int accountEpoch;
  final int Function()? publicBookmarkCount;
  final List<Artwork> _artworks;
  final Map<String, Artist> _artists = {};
  final Map<String, BookmarkVisibility> _following = {};
  final Object _cursorOwner = Object();
  int _revision = 0;

  bool isFollowing(String artistId, BookmarkVisibility visibility) =>
      _following[artistId] == visibility;

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final artist = _artist(artistId);
    final works = _artworks.where((work) => work.artist.id == artistId);
    return ArtistDetail(
      artist: artist,
      description: '这里展示本地示例作品。',
      illustrationCount: works
          .where((work) => work.kind != ArtworkKind.manga)
          .length,
      mangaCount: works.where((work) => work.kind == ArtworkKind.manga).length,
      followingCount: artistId == accountScope
          ? _following.length
          : _outgoing(artistId).length,
      followerCount: sampleRelations ? _incoming(artistId).length : null,
      myPixivCount: 0,
      publicBookmarkCount: artistId == accountScope
          ? publicBookmarkCount?.call()
          : null,
    );
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final revision = query is FollowingArtistsQuery || query is FollowersQuery
        ? _revision
        : 0;
    var offset = 0;
    if (cursor != null) {
      if (cursor is! _DemoArtistCursor ||
          !identical(cursor.owner, _cursorOwner) ||
          cursor.query != query ||
          cursor.accountScope != accountScope ||
          cursor.accountEpoch != accountEpoch ||
          cursor.revision != revision) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      offset = cursor.offset;
    }
    if (query is FollowingArtistsQuery &&
        query.visibility == BookmarkVisibility.private &&
        query.userId != accountScope) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final all = _artists.values;
    final Iterable<Artist> selected = switch (query) {
      RecommendedArtistsQuery() => all,
      SearchArtistsQuery(:final word) => all.where(
        (artist) => artist.name.contains(word) || artist.id!.contains(word),
      ),
      FollowingArtistsQuery(:final userId, :final visibility) =>
        userId == accountScope
            ? all.where((artist) => isFollowing(artist.id!, visibility))
            : _outgoing(userId).map(_artist),
      FollowersQuery(:final userId) when sampleRelations => _incoming(
        userId,
      ).map(_artist),
      FollowersQuery(:final userId) =>
        _following[userId] == BookmarkVisibility.public
            ? [Artist(id: accountScope, name: '演示用户', isFollowed: false)]
            : const [],
      MyPixivQuery() => const [],
    };
    final matches = selected.toList();
    final page = matches.skip(offset).take(pageSize).map((artist) {
      final id = artist.id!;
      return ArtistPreview(
        artist: _artist(id),
        artworks: _artworks
            .where((artwork) => artwork.artist.id == id)
            .take(3)
            .toList(),
      );
    }).toList();
    final nextOffset = offset + page.length;
    return PageResult(
      items: page,
      nextCursor: nextOffset < matches.length
          ? _DemoArtistCursor(
              owner: _cursorOwner,
              query: query,
              accountScope: accountScope,
              accountEpoch: accountEpoch,
              revision: revision,
              offset: nextOffset,
            )
          : null,
    );
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    _artist(artistId);
    if (artistId == accountScope) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    if (_following[artistId] != visibility) {
      _following[artistId] = visibility;
      _revision++;
    }
  }

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    _artist(artistId);
    if (_following.remove(artistId) != null) _revision++;
  }

  Artist _artist(String id) {
    if (id == accountScope) {
      return Artist(id: id, name: '演示用户', isFollowed: false);
    }
    final artist = _artists[id];
    if (artist == null) throw const AppFailure(AppFailureKind.notFound);
    return Artist(
      id: id,
      name: artist.name,
      avatarUrl: artist.avatarUrl,
      isFollowed: _following.containsKey(id),
    );
  }
}

final class _DemoArtistCursor implements PageCursor {
  const _DemoArtistCursor({
    required this.owner,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
    required this.revision,
    required this.offset,
  });

  final Object owner;
  final ArtistQuery query;
  final String accountScope;
  final int accountEpoch;
  final int revision;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is _DemoArtistCursor &&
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

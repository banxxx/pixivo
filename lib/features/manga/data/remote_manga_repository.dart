import 'package:html/parser.dart' as html;

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/mappers/artwork_mapper.dart';
import '../../artworks/domain/artist.dart';
import '../domain/manga_repository.dart';

final class RemoteMangaRepository implements MangaRepository {
  RemoteMangaRepository(this.client, {ArtworkMapper? artworkMapper})
    : mapper = artworkMapper ?? ArtworkMapper();
  final PixivApiClient client;
  final ArtworkMapper mapper;

  @override
  Future<PageResult<MangaSeries>> fetchArtistSeries(
    String artistId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _requireId(artistId);
    final session = await client.acquireSession(cancellation: cancellation);
    final uri = _pageUri(
      cursor,
      PixivEndpoint.artistMangaSeries,
      artistId,
      session.accountScope,
      session.accountEpoch,
    );
    final raw = _object(
      await client.get(
        PixivEndpoint.artistMangaSeries,
        session: session,
        pageUri: uri,
        query: uri == null
            ? {'user_id': artistId, 'filter': 'for_ios'}
            : const {},
        cancellation: cancellation,
      ),
    );
    final items = raw['illust_series_details'];
    if (items is! List) throw _invalid;
    final series = <MangaSeries>[];
    final seen = <String>{};
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final id = _id(item['id']);
      if (id == null || !seen.add(id)) continue;
      series.add(
        MangaSeries(
          id: id,
          title: _text(item['title']),
          artist: _artist(item['user']),
          workCount: _count(item['series_work_count']),
        ),
      );
    }
    if (items.isNotEmpty && series.isEmpty) throw _invalid;
    return PageResult(
      items: series,
      nextCursor: _cursor(
        raw['next_url'],
        PixivEndpoint.artistMangaSeries,
        artistId,
        session.accountScope,
        session.accountEpoch,
      ),
    );
  }

  @override
  Future<MangaSeriesPage> fetchSeries(
    String seriesId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _requireId(seriesId);
    final session = await client.acquireSession(cancellation: cancellation);
    final uri = _pageUri(
      cursor,
      PixivEndpoint.mangaSeries,
      seriesId,
      session.accountScope,
      session.accountEpoch,
    );
    final raw = _object(
      await client.get(
        PixivEndpoint.mangaSeries,
        session: session,
        query: uri == null
            ? {'illust_series_id': seriesId, 'filter': 'for_ios'}
            : const {},
        pageUri: uri,
        cancellation: cancellation,
      ),
    );
    final metadata = raw['illust_series_detail'];
    if (metadata is! Map<String, dynamic> && cursor == null) throw _invalid;
    final data = metadata is Map<String, dynamic>
        ? metadata
        : <String, dynamic>{'id': seriesId};
    if (_id(data['id']) != seriesId) throw _invalid;
    final items = raw['illusts'];
    if (items is! List) throw _invalid;
    final chapters = <MangaChapter>[];
    final seen = <String>{};
    for (final rawItem in items) {
      if (rawItem is! Map<String, dynamic>) continue;
      final id = _id(rawItem['id']);
      if (id == null || !seen.add(id)) continue;
      final title = _text(rawItem['title']);
      if (rawItem['visible'] == false) {
        chapters.add(MangaChapter(id: id, title: title));
      } else {
        try {
          chapters.add(
            MangaChapter(
              id: id,
              title: title,
              artwork: mapper.mapArtwork(rawItem),
            ),
          );
        } on AppFailure {
          /* Keep malformed siblings out of valid chapter data. */
        }
      }
    }
    if (items.isNotEmpty && chapters.isEmpty) throw _invalid;
    return MangaSeriesPage(
      series: MangaSeries(
        id: seriesId,
        title: _text(data['title']),
        caption:
            html
                .parseFragment(
                  _text(data['caption']).replaceAll(
                    RegExp(r'<br\s*/?>', caseSensitive: false),
                    '\n',
                  ),
                )
                .text ??
            '',
        artist: _artist(data['user']),
        workCount: _count(data['series_work_count']),
        watchlistAdded: data['watchlist_added'] is bool
            ? data['watchlist_added'] as bool
            : null,
        firstArtworkId: raw['illust_series_first_illust'] is Map
            ? _id((raw['illust_series_first_illust'] as Map)['id'])
            : null,
      ),
      chapters: PageResult(
        items: chapters,
        nextCursor: _cursor(
          raw['next_url'],
          PixivEndpoint.mangaSeries,
          seriesId,
          session.accountScope,
          session.accountEpoch,
        ),
      ),
    );
  }

  @override
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final session = await client.acquireSession(cancellation: cancellation);
    final uri = _pageUri(
      cursor,
      PixivEndpoint.mangaWatchlist,
      null,
      session.accountScope,
      session.accountEpoch,
    );
    final raw = _object(
      await client.get(
        PixivEndpoint.mangaWatchlist,
        session: session,
        pageUri: uri,
        cancellation: cancellation,
      ),
    );
    final items = raw['series'];
    if (items is! List) throw _invalid;
    final entries = <MangaWatchEntry>[];
    final seen = <String>{};
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final id = _id(item['id']);
      if (id == null || !seen.add(id)) continue;
      entries.add(
        MangaWatchEntry(
          id: id,
          title: _text(item['title']),
          artist: _artist(item['user']),
          publishedCount: _count(item['published_content_count']),
          latestArtworkId: _id(item['latest_content_id']),
          updatedAt: DateTime.tryParse(
            _text(item['last_published_content_datetime']),
          )?.toUtc(),
          maskText: item['mask_text'] is String
              ? item['mask_text'] as String
              : null,
        ),
      );
    }
    if (items.isNotEmpty && entries.isEmpty) throw _invalid;
    return PageResult(
      items: entries,
      nextCursor: _cursor(
        raw['next_url'],
        PixivEndpoint.mangaWatchlist,
        null,
        session.accountScope,
        session.accountEpoch,
      ),
    );
  }

  @override
  Future<void> setWatching(
    String seriesId,
    bool watching, {
    CancellationSignal? cancellation,
  }) async {
    _requireId(seriesId);
    final session = await client.acquireSession(cancellation: cancellation);
    await client.post(
      watching ? PixivEndpoint.addMangaWatch : PixivEndpoint.removeMangaWatch,
      session: session,
      form: {'series_id': seriesId},
      cancellation: cancellation,
    );
  }

  Uri? _pageUri(
    PageCursor? cursor,
    PixivEndpoint endpoint,
    String? seriesId,
    String scope,
    int epoch,
  ) {
    if (cursor == null) return null;
    if (cursor is! _MangaCursor ||
        cursor.endpoint != endpoint ||
        cursor.seriesId != seriesId ||
        cursor.scope != scope ||
        cursor.epoch != epoch) {
      throw _invalid;
    }
    return cursor.uri;
  }

  PageCursor? _cursor(
    Object? raw,
    PixivEndpoint endpoint,
    String? seriesId,
    String scope,
    int epoch,
  ) {
    if (raw == null) return null;
    final uri = raw is String ? Uri.tryParse(raw) : null;
    final identityKey = endpoint == PixivEndpoint.artistMangaSeries
        ? 'user_id'
        : 'illust_series_id';
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != client.baseUri.host ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path != endpoint.path ||
        (seriesId != null &&
            (uri.queryParametersAll[identityKey]?.length != 1 ||
                uri.queryParameters[identityKey] != seriesId))) {
      throw _invalid;
    }
    return _MangaCursor(uri, endpoint, seriesId, scope, epoch);
  }
}

final class _MangaCursor implements PageCursor {
  const _MangaCursor(
    this.uri,
    this.endpoint,
    this.seriesId,
    this.scope,
    this.epoch,
  );
  final Uri uri;
  final PixivEndpoint endpoint;
  final String? seriesId;
  final String scope;
  final int epoch;
  @override
  bool operator ==(Object other) =>
      other is _MangaCursor &&
      uri == other.uri &&
      endpoint == other.endpoint &&
      seriesId == other.seriesId &&
      scope == other.scope &&
      epoch == other.epoch;
  @override
  int get hashCode => Object.hash(uri, endpoint, seriesId, scope, epoch);
  @override
  String toString() => 'MangaPageCursor';
}

const _invalid = AppFailure(AppFailureKind.invalidData);
Map<String, dynamic> _object(Object? value) =>
    value is Map<String, dynamic> ? value : throw _invalid;
String _text(Object? value) => value is String ? value : '';
int? _count(Object? value) => value is int && value >= 0 ? value : null;
String? _id(Object? value) {
  final text = value is int
      ? value.toString()
      : value is String
      ? value
      : '';
  return RegExp(r'^[1-9][0-9]*$').hasMatch(text) ? text : null;
}

void _requireId(String value) {
  if (_id(value) == null) throw _invalid;
}

Artist _artist(Object? raw) {
  if (raw is! Map) return const Artist();
  return Artist(id: _id(raw['id']), name: _text(raw['name']));
}

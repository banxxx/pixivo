import 'package:html/parser.dart' as html;

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/mappers/bookmark_mapper.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_detail.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/novel.dart';
import '../domain/novel_repository.dart';
import 'novel_text_parser.dart';

const _invalid = AppFailure(AppFailureKind.invalidData);

final class RemoteNovelRepository implements NovelRepository {
  RemoteNovelRepository(this.client);
  final PixivApiClient client;

  Future<(Map<String, dynamic>, PageCursor?)> _page(
    PixivEndpoint endpoint,
    Map<String, Object?> query,
    Object identity,
    PageCursor? cursor,
    CancellationSignal? cancellation,
  ) async {
    final session = await client.acquireSession(cancellation: cancellation);
    if (cursor != null &&
        (cursor is! NovelCursor ||
            cursor.identity != identity ||
            cursor.endpoint != endpoint ||
            cursor.scope != session.accountScope ||
            cursor.epoch != session.accountEpoch)) {
      throw _invalid;
    }
    final raw = object(
      await client.get(
        endpoint,
        session: session,
        query: cursor == null ? query : const {},
        pageUri: (cursor as NovelCursor?)?.uri,
        cancellation: cancellation,
      ),
    );
    final next = raw['next_url'];
    NovelCursor? result;
    if (next != null) {
      final uri = next is String ? Uri.tryParse(next) : null;
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != client.baseUri.host ||
          uri.port != 443 ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          uri.path != endpoint.path ||
          uri.queryParametersAll.values.any((values) => values.length != 1)) {
        throw _invalid;
      }
      // An unfiltered collection must not silently turn into a tagged one.
      if (endpoint == PixivEndpoint.novelBookmarks &&
          !query.containsKey('tag') &&
          (uri.queryParameters['tag']?.isNotEmpty ?? false)) {
        throw _invalid;
      }
      for (final entry in query.entries) {
        if (entry.value != null &&
            {
              'series_id',
              'user_id',
              'restrict',
              'word',
              'search_target',
              'sort',
              'mode',
              'tag',
              'date',
            }.contains(entry.key) &&
            uri.queryParameters[entry.key] != entry.value.toString()) {
          throw _invalid;
        }
        if (entry.value != null &&
            uri.queryParameters.containsKey(entry.key) &&
            uri.queryParameters[entry.key] != entry.value.toString()) {
          throw _invalid;
        }
      }
      result = NovelCursor(
        uri,
        endpoint,
        identity,
        session.accountScope,
        session.accountEpoch,
      );
    }
    return (raw, result);
  }

  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final params = <String, Object?>{'filter': 'for_ios'};
    final endpoint = switch (query.kind) {
      NovelFeedKind.recommended => PixivEndpoint.novelRecommended,
      NovelFeedKind.search => PixivEndpoint.novelSearch,
      NovelFeedKind.ranking => PixivEndpoint.novelRanking,
      NovelFeedKind.bookmarks => PixivEndpoint.novelBookmarks,
      NovelFeedKind.artist => PixivEndpoint.artistNovels,
      NovelFeedKind.following => PixivEndpoint.followingNovels,
    };
    switch (query.kind) {
      case NovelFeedKind.recommended:
        params.addAll({
          'include_ranking_novels': true,
          'include_privacy_policy': true,
        });
      case NovelFeedKind.search:
        if (query.word.trim().isEmpty || query.word.length > 1000) {
          throw _invalid;
        }
        params.addAll({
          'word': query.word.trim(),
          'search_target': switch (query.target) {
            NovelSearchTarget.partialMatchForTags => 'partial_match_for_tags',
            NovelSearchTarget.exactMatchForTags => 'exact_match_for_tags',
            NovelSearchTarget.text => 'text',
            NovelSearchTarget.keyword => 'keyword',
          },
          'sort': query.oldestFirst ? 'date_asc' : 'date_desc',
        });
      case NovelFeedKind.ranking:
        if (query.date != null) {
          final parsed = DateTime.tryParse(query.date!);
          if (parsed == null ||
              !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(query.date!) ||
              parsed.toIso8601String().substring(0, 10) != query.date) {
            throw _invalid;
          }
        }
        params.addAll({
          'mode': query.ranking == NovelRanking.weekRookie
              ? 'week_rookie'
              : query.ranking.name,
          if (query.date != null) 'date': query.date,
        });
      case NovelFeedKind.bookmarks:
        requireId(query.userId);
        params.addAll({
          'user_id': query.userId,
          'restrict': query.visibility.name,
          if (query.tag != null) 'tag': query.tag,
        });
      case NovelFeedKind.artist:
        requireId(query.userId);
        params['user_id'] = query.userId;
      case NovelFeedKind.following:
        params.remove('filter');
        params['restrict'] = query.visibility.name;
    }
    final (raw, next) = await _page(
      endpoint,
      params,
      query,
      cursor,
      cancellation,
    );
    return PageResult(items: mapNovels(raw['novels']), nextCursor: next);
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async {
    requireId(id);
    final session = await client.acquireSession(cancellation: cancellation);
    final root = object(
      await client.get(
        PixivEndpoint.novelDetail,
        session: session,
        query: {'novel_id': id},
        cancellation: cancellation,
      ),
    );
    final novel = mapNovel(root['novel']);
    if (novel.id != id) throw _invalid;
    return novel;
  }

  @override
  Future<NovelDocument> document(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    requireId(id);
    final session = await client.acquireSession(cancellation: cancellation);
    final raw = await client.get(
      PixivEndpoint.novelText,
      session: session,
      query: {'id': id, 'viewer_version': '20221031_ai'},
      cancellation: cancellation,
    );
    if (raw is! String) throw _invalid;
    final data = extractNovelData(raw, id);
    final navigation = data['seriesNavigation'];
    NovelNeighbor? neighbor(String direction) {
      final item = navigation is Map ? navigation[direction] : null;
      if (item == null) return null;
      final map = object(item);
      final value = validId(map['id']);
      if (value == null || map['viewable'] is! bool) throw _invalid;
      return NovelNeighbor(
        id: value,
        title: string(map['title']),
        viewable: map['viewable'] as bool,
      );
    }

    return NovelTextParser().parse(
      id,
      data['text'] as String,
      previous: neighbor('prev'),
      next: neighbor('next'),
    );
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    requireId(id);
    final (raw, next) = await _page(
      PixivEndpoint.novelSeries,
      {'series_id': id},
      id,
      cursor,
      cancellation,
    );
    final data = object(raw['novel_series_detail']);
    if (validId(data['id']) != id) throw _invalid;
    final rows = raw['novels'];
    if (rows is! List) throw _invalid;
    final chapters = mapNovels(rows);
    return NovelSeriesResult(
      NovelSeries(
        id: id,
        title: string(data['title']),
        caption: plain(data['caption']),
        count: count(data['content_count']),
        watching: data['watchlist_added'] is bool
            ? data['watchlist_added'] as bool
            : null,
        firstNovelId: raw['novel_series_first_novel'] is Map
            ? validId((raw['novel_series_first_novel'] as Map)['id'])
            : null,
        latestNovelId: raw['novel_series_latest_novel'] is Map
            ? validId((raw['novel_series_latest_novel'] as Map)['id'])
            : null,
      ),
      PageResult(items: chapters, nextCursor: next),
      skippedChapters: chapters.length != rows.length,
    );
  }

  @override
  Future<PageResult<NovelSeries>> watchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final (raw, next) = await _page(
      PixivEndpoint.novelWatchlist,
      const {},
      'watchlist',
      cursor,
      cancellation,
    );
    final values = raw['series'];
    if (values is! List) throw _invalid;
    final entries = <NovelSeries>[];
    for (final value in values) {
      if (value is! Map<String, dynamic>) continue;
      final id = validId(value['id']);
      if (id == null) continue;
      final mask = string(value['mask_text']);
      entries.add(
        NovelSeries(
          id: id,
          title: mask.isEmpty ? string(value['title']) : mask,
          count: count(value['published_content_count']),
          latestNovelId: validId(value['latest_content_id']),
          watching: true,
          masked: mask.isNotEmpty,
        ),
      );
    }
    if (values.isNotEmpty && entries.isEmpty) throw _invalid;
    return PageResult(items: entries, nextCursor: next);
  }

  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    requireId(id);
    final session = await client.acquireSession(cancellation: cancellation);
    await client.post(
      value ? PixivEndpoint.addNovelWatch : PixivEndpoint.removeNovelWatch,
      session: session,
      form: {'series_id': id},
      cancellation: cancellation,
    );
  }

  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    requireId(id);
    final session = await client.acquireSession(cancellation: cancellation);
    return BookmarkMapper().mapDetailResponse(
      await client.get(
        PixivEndpoint.novelBookmarkDetail,
        session: session,
        query: {'novel_id': id},
        cancellation: cancellation,
      ),
    );
  }

  @override
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    requireId(id);
    if (tags.length > 10 ||
        tags.any((tag) => tag.isEmpty || RegExp(r'\s').hasMatch(tag))) {
      throw _invalid;
    }
    final session = await client.acquireSession(cancellation: cancellation);
    await client.post(
      value
          ? PixivEndpoint.addNovelBookmark
          : PixivEndpoint.removeNovelBookmark,
      session: session,
      form: {
        'novel_id': id,
        if (value) 'restrict': visibility.name,
        if (value) 'tags[]': tags.toSet().join(' '),
      },
      cancellation: cancellation,
    );
  }

  @override
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    requireId(userId);
    final (raw, next) = await _page(
      PixivEndpoint.novelBookmarkTags,
      {'user_id': userId, 'restrict': visibility.name},
      (userId, visibility),
      cursor,
      cancellation,
    );
    final values = raw['bookmark_tags'];
    if (values is! List) throw _invalid;
    final entries = <String, BookmarkTag>{};
    for (final value in values) {
      if (value is! Map || string(value['name']).trim().isEmpty) continue;
      final name = string(value['name']);
      entries[name] = BookmarkTag(name: name, count: count(value['count']));
    }
    if (values.isNotEmpty && entries.isEmpty) throw _invalid;
    return PageResult(items: entries.values.toList(), nextCursor: next);
  }
}

Map<String, dynamic> object(Object? value) {
  if (value is! Map<String, dynamic>) throw _invalid;
  return value;
}

String string(Object? value) => value is String ? value : '';
String? validId(Object? value) {
  final text = value is int || value is String ? '$value' : '';
  return RegExp(r'^[1-9]\d*$').hasMatch(text) ? text : null;
}

void requireId(String? value) {
  if (validId(value) == null) throw _invalid;
}

int? count(Object? value) => value is int && value >= 0 ? value : null;
String plain(Object? value) =>
    html
        .parseFragment(
          string(value)
              .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n'),
        )
        .text ??
    '';
Uri? novelImage(Object? value) {
  final uri = value is String ? Uri.tryParse(value) : null;
  return uri != null &&
          uri.scheme == 'https' &&
          {'i.pximg.net', 's.pximg.net'}.contains(uri.host) &&
          uri.userInfo.isEmpty &&
          uri.port == 443 &&
          !uri.hasFragment
      ? uri
      : null;
}

Novel mapNovel(Object? value) {
  final data = object(value);
  final id = validId(data['id']);
  if (id == null) throw _invalid;
  final user = data['user'] is Map ? data['user'] as Map : const {};
  final series = data['series'] is Map ? data['series'] as Map : const {};
  final images = data['image_urls'] is Map
      ? data['image_urls'] as Map
      : const {};
  return Novel(
    id: id,
    title: string(data['title']),
    caption: plain(data['caption']),
    author: Artist(id: validId(user['id']), name: string(user['name'])),
    cover: novelImage(images['medium'] ?? images['large']),
    tags: [
      if (data['tags'] is List)
        for (final tag in data['tags'] as List)
          if (tag is Map && tag['name'] is String) tag['name'] as String,
    ],
    seriesId: validId(series['id']),
    seriesTitle: string(series['title']),
    textLength: count(data['text_length']),
    bookmarkCount: count(data['total_bookmarks']),
    isBookmarked: data['is_bookmarked'] is bool
        ? data['is_bookmarked'] as bool
        : null,
    visible: data['visible'] != false,
    isMuted: data['is_muted'] == true,
    xRestrict: count(data['x_restrict']) ?? 0,
    aiType: count(data['novel_ai_type']) ?? 0,
    createdAt: data['create_date'] is String
        ? DateTime.tryParse(data['create_date'] as String)
        : null,
  );
}

List<Novel> mapNovels(Object? values) {
  if (values is! List) throw _invalid;
  final items = <String, Novel>{};
  for (final raw in values) {
    try {
      final value = mapNovel(raw);
      items.putIfAbsent(value.id, () => value);
    } on AppFailure {
      /* Skip malformed siblings. */
    }
  }
  if (values.isNotEmpty && items.isEmpty) throw _invalid;
  return items.values.toList();
}

final class NovelCursor implements PageCursor {
  const NovelCursor(
    this.uri,
    this.endpoint,
    this.identity,
    this.scope,
    this.epoch,
  );
  final Uri uri;
  final PixivEndpoint endpoint;
  final Object identity;
  final String scope;
  final int epoch;
  @override
  bool operator ==(Object other) =>
      other is NovelCursor &&
      uri == other.uri &&
      endpoint == other.endpoint &&
      identity == other.identity &&
      scope == other.scope &&
      epoch == other.epoch;
  @override
  int get hashCode => Object.hash(uri, endpoint, identity, scope, epoch);
  @override
  String toString() => 'NovelCursor';
}

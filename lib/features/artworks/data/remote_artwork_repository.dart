import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_session.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'mappers/artwork_mapper.dart';
import 'mappers/pixiv_page_cursor.dart';
import 'pixiv_artwork_queries.dart';

final class RemoteArtworkRepository implements ArtworkRepository {
  RemoteArtworkRepository({
    required PixivApiClient client,
    ArtworkMapper? mapper,
    this.filter,
  }) : _client = client,
       _mapper =
           mapper ?? ArtworkMapper(allowedApiHosts: {client.baseUri.host});

  final PixivApiClient _client;
  final ArtworkMapper _mapper;

  /// Optional protocol compatibility value, supplied by app composition.
  final String? filter;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    Uri? pageUri;
    if (cursor != null) {
      if (cursor is! PixivPageCursor) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      cursor.ensureMatches(
        query: query,
        accountScope: session.accountScope,
        accountEpoch: session.accountEpoch,
      );
      pageUri = cursor.uri;
    }

    final response = await _client.get(
      endpointForFeed(query),
      session: session,
      query: cursor == null
          ? parametersForFeed(query, filter: filter)
          : const {},
      pageUri: pageUri,
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
    return _mapper.mapFeedResponse(
      response,
      query: query,
      accountScope: session.accountScope,
      accountEpoch: session.accountEpoch,
    );
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    _validateArtworkId(artworkId);
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    final response = await _client.get(
      PixivEndpoint.detail,
      session: session,
      query: {'illust_id': artworkId},
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
    return _mapper.mapDetailResponse(response);
  }

  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    _validateArtworkId(artworkId);
    // The reference protocol joins tags with spaces. An embedded separator
    // cannot preserve a tag's identity until its wire representation is known.
    if (tags.any((tag) => tag.isEmpty || RegExp(r'\s').hasMatch(tag))) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    await _client.post(
      PixivEndpoint.addBookmark,
      session: session,
      form: {
        'illust_id': artworkId,
        'restrict': visibility.name,
        if (tags.isNotEmpty) 'tags[]': tags.join(' '),
      },
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    _validateArtworkId(artworkId);
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    await _client.post(
      PixivEndpoint.removeBookmark,
      session: session,
      form: {'illust_id': artworkId},
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
  }

  void _ensureActive(ApiSession session, CancellationSignal? cancellation) {
    cancellation?.throwIfCancelled();
    if (!_client.isCurrent(session)) throw const RequestCancelled();
  }
}

void _validateArtworkId(String artworkId) {
  if (artworkId.trim().isEmpty) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
}

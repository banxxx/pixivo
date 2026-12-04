import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_session.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/artist_detail.dart';
import '../domain/artist_preview.dart';
import '../domain/artist_query.dart';
import '../domain/artist_repository.dart';
import 'artist_mapper.dart';
import 'artist_page_cursor.dart';
import 'pixiv_artist_queries.dart';

final class RemoteArtistRepository implements ArtistRepository {
  RemoteArtistRepository({
    required PixivApiClient client,
    ArtistMapper? mapper,
    this.filter,
  }) : _client = client,
       _mapper = mapper ?? ArtistMapper(allowedApiHosts: {client.baseUri.host});

  final PixivApiClient _client;
  final ArtistMapper _mapper;
  final String? filter;

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    _validateId(artistId);
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    final response = await _client.get(
      PixivEndpoint.artistDetail,
      session: session,
      query: {'user_id': artistId, 'filter': ?filter},
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
    final detail = _mapper.mapDetailResponse(response);
    if (detail.artist.id != artistId) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return detail;
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    Uri? pageUri;
    if (cursor != null) {
      if (cursor is! ArtistPageCursor) {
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
      endpointForArtists(query),
      session: session,
      query: cursor == null
          ? parametersForArtists(query, filter: filter)
          : const {},
      pageUri: pageUri,
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
    return _mapper.mapListResponse(
      response,
      query: query,
      accountScope: session.accountScope,
      accountEpoch: session.accountEpoch,
    );
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) => _writeFollow(
    PixivEndpoint.addFollow,
    artistId,
    visibility: visibility,
    cancellation: cancellation,
  );

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) => _writeFollow(
    PixivEndpoint.removeFollow,
    artistId,
    cancellation: cancellation,
  );

  Future<void> _writeFollow(
    PixivEndpoint endpoint,
    String artistId, {
    BookmarkVisibility? visibility,
    CancellationSignal? cancellation,
  }) async {
    _validateId(artistId);
    cancellation?.throwIfCancelled();
    final session = await _client.acquireSession(cancellation: cancellation);
    await _client.post(
      endpoint,
      session: session,
      form: {'user_id': artistId, 'restrict': ?visibility?.name},
      cancellation: cancellation,
    );
    _ensureActive(session, cancellation);
  }

  void _ensureActive(ApiSession session, CancellationSignal? cancellation) {
    cancellation?.throwIfCancelled();
    if (!_client.isCurrent(session)) throw const RequestCancelled();
  }
}

void _validateId(String artistId) {
  if (artistId.trim().isEmpty) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
}

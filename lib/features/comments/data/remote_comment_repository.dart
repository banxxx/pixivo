import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_parameters.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/comment.dart';
import '../domain/comment_repository.dart';
import 'comment_dto.dart';

final class RemoteCommentRepository implements CommentRepository {
  RemoteCommentRepository({
    required this._client,
    Set<String> imageHosts = const {'i.pximg.net', 's.pximg.net'},
  }) : _imageHosts = Set.unmodifiable(imageHosts);

  final PixivApiClient _client;
  final Set<String> _imageHosts;

  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _validateQuery(query);
    final session = await _client.acquireSession(cancellation: cancellation);
    if (cursor != null &&
        (cursor is! CommentCursor ||
            cursor.query != query ||
            cursor.scope != session.accountScope ||
            cursor.epoch != session.accountEpoch)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final endpoint = _endpoint(query);
    final response = await _client.get(
      endpoint,
      session: session,
      query: cursor == null
          ? {
              if (query.parentId == null)
                (query.resource == CommentResource.novel
                        ? 'novel_id'
                        : 'illust_id'):
                    query.artworkId
              else
                'comment_id': query.parentId,
            }
          : const {},
      pageUri: (cursor as CommentCursor?)?.uri,
      cancellation: cancellation,
    );
    cancellation?.throwIfCancelled();
    if (!_client.isCurrent(session)) throw const RequestCancelled();
    final root = _object(response);
    final raw = root['comments'];
    if (raw is! List) throw const AppFailure(AppFailureKind.invalidData);
    final items = <Comment>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      try {
        items.add(CommentDto.fromJson(item).toDomain(imageHosts: _imageHosts));
      } on AppFailure {
        /* A malformed record does not hide valid comments. */
      }
    }
    if (raw.isNotEmpty && items.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final next = root['next_url'];
    CommentCursor? nextCursor;
    if (next != null) {
      final uri = next is String ? Uri.tryParse(next) : null;
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != _client.baseUri.host ||
          uri.port != 443 ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          uri.path != endpoint.path) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      checkPageParameters(uri, {
        if (query.resource == CommentResource.novel)
          'novel_id': query.artworkId
        else
          'illust_id': query.artworkId,
        if (query.parentId != null) 'comment_id': query.parentId,
      });
      nextCursor = CommentCursor(
        uri,
        query,
        session.accountScope,
        session.accountEpoch,
      );
    }
    return PageResult(items: items, nextCursor: nextCursor);
  }

  @override
  Future<List<CommentStamp>> fetchStamps({
    CancellationSignal? cancellation,
  }) async {
    final session = await _client.acquireSession(cancellation: cancellation);
    final response = await _client.get(
      PixivEndpoint.commentStamps,
      session: session,
      cancellation: cancellation,
    );
    final stamps = _object(response)['stamps'];
    if (stamps is! List) throw const AppFailure(AppFailureKind.invalidData);
    final result = <String, CommentStamp>{};
    for (final raw in stamps) {
      if (raw is! Map) continue;
      final id = commentId(raw['stamp_id']);
      if (id == null) continue;
      result.putIfAbsent(
        id,
        () => CommentStamp(
          id: id,
          image: commentImage(raw['stamp_url'], _imageHosts),
        ),
      );
    }
    if (stamps.isNotEmpty && result.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return List.unmodifiable(result.values);
  }

  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) async {
    _validateQuery(query);
    if (!draft.isValid ||
        (draft.stampId != null && commentId(draft.stampId) == null)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final session = await _client.acquireSession(cancellation: cancellation);
    final response = await _client.postForResult(
      query.resource == CommentResource.novel
          ? PixivEndpoint.addNovelComment
          : PixivEndpoint.addComment,
      session: session,
      form: {
        (query.resource == CommentResource.novel ? 'novel_id' : 'illust_id'):
            query.artworkId,
        if (query.parentId != null) 'parent_comment_id': query.parentId,
        if (draft.stampId != null)
          'stamp_id': draft.stampId
        else
          'comment': draft.text.trim(),
      },
      cancellation: cancellation,
    );
    cancellation?.throwIfCancelled();
    if (!_client.isCurrent(session)) throw const RequestCancelled();
    // A successful transport without the new ID still requires reconciliation.
    final value = _object(response)['comment'];
    return CommentDto.fromJson(_object(value))
        .toDomain(imageHosts: _imageHosts);
  }
}

PixivEndpoint _endpoint(CommentQuery query) =>
    query.resource == CommentResource.novel
    ? query.parentId == null
          ? PixivEndpoint.novelComments
          : PixivEndpoint.novelCommentReplies
    : query.parentId == null
    ? PixivEndpoint.artworkComments
    : PixivEndpoint.commentReplies;

void _validateQuery(CommentQuery query) {
  if (commentId(query.artworkId) == null ||
      (query.parentId != null && commentId(query.parentId) == null)) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  return value;
}

final class CommentCursor implements PageCursor {
  const CommentCursor(this.uri, this.query, this.scope, this.epoch);
  final Uri uri;
  final CommentQuery query;
  final String scope;
  final int epoch;
  @override
  bool operator ==(Object other) =>
      other is CommentCursor &&
      uri == other.uri &&
      query == other.query &&
      scope == other.scope &&
      epoch == other.epoch;
  @override
  int get hashCode => Object.hash(uri, query, scope, epoch);
  @override
  String toString() => 'CommentCursor';
}

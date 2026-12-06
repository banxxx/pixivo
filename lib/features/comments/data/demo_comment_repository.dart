import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/artist.dart';
import '../domain/comment.dart';
import '../domain/comment_repository.dart';

final class DemoCommentRepository implements CommentRepository {
  final _comments = <CommentQuery, List<Comment>>{};
  int _sequence = 910000000;

  List<Comment> _items(CommentQuery query) => _comments.putIfAbsent(
    query,
    () => query.parentId != null
        ? []
        : [
            Comment(
              id: '${_sequence++}',
              author: const Artist(id: 'demo-reader', name: '示例读者'),
              text: '光影很温柔，感谢分享。',
              createdAt: DateTime.utc(2026, 12, 4, 2),
            ),
          ],
  );

  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (cursor != null) throw const AppFailure(AppFailureKind.invalidData);
    return PageResult(items: _items(query));
  }

  @override
  Future<List<CommentStamp>> fetchStamps({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    // No invented remote stamp URLs in previews.
    return const [CommentStamp(id: '101'), CommentStamp(id: '102')];
  }

  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (!draft.isValid) throw const AppFailure(AppFailureKind.invalidData);
    final item = Comment(
      id: '${_sequence++}',
      author: const Artist(id: 'demo-viewer', name: '示例观看者'),
      text: draft.text.trim(),
      createdAt: DateTime.now().toUtc(),
      parentId: query.parentId,
      stamp: draft.stampId == null ? null : CommentStamp(id: draft.stampId!),
    );
    _items(query).insert(0, item);
    return item;
  }
}

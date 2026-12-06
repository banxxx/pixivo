import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import 'comment.dart';

abstract interface class CommentRepository {
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });

  Future<List<CommentStamp>> fetchStamps({CancellationSignal? cancellation});

  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  });
}

import 'comment.dart';

enum CommentDeleteResult { deleted, retained, uncertain }

/// Optional capability. The demo uses prewritten translations and accepts
/// only in-memory comments from the currently selected novel.
abstract interface class NovelCommentTools {
  bool canTranslate(Comment comment);

  /// Returns one complete thread, indexed by comment ID. No partial success.
  Future<Map<String, String>?> translateThread(CommentQuery thread);

  Future<CommentDeleteResult> removeComment(
    CommentQuery query,
    Comment comment,
    String userId,
  );
  Future<CommentDeleteResult> checkRemoval(CommentQuery query, String id);
}

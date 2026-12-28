import 'comment.dart';

enum CommentDeleteResult { deleted, retained, uncertain }

/// The demo translates only bundled discussions. Removal remains novel-only.
abstract interface class NovelCommentTools {
  bool canTranslate(Comment comment);

  bool supportsAutoTranslation(CommentQuery root);

  /// Synchronous lookup only. Never send a comment for automatic translation.
  /// Returns null for source-language or incomplete threads.
  Map<String, String>? localTranslation(CommentQuery thread);

  /// Returns one complete thread, indexed by comment ID. No partial success.
  Future<Map<String, String>?> translateThread(CommentQuery thread);

  Future<CommentDeleteResult> removeComment(
    CommentQuery query,
    Comment comment,
    String userId,
  );
  Future<CommentDeleteResult> checkRemoval(CommentQuery query, String id);
}

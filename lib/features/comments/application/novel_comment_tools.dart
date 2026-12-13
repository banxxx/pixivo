import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/comment.dart';
import '../domain/novel_comment_tools.dart';
import 'comment_providers.dart';
import 'comment_view_providers.dart';

final novelCommentToolsProvider = Provider<NovelCommentTools?>((ref) {
  if (!ref.watch(demoInteractionsProvider) ||
      ref.watch(currentUserIdProvider) !=
          ref.watch(demoCommentArtworkProvider)?.viewer.id) {
    return null;
  }
  final repository = ref.watch(commentRepositoryProvider);
  return repository is NovelCommentTools
      ? repository as NovelCommentTools
      : null;
});

class CommentTranslation {
  const CommentTranslation({
    this.busy = false,
    this.failed = false,
    this.text = const {},
  });
  final Map<String, String> text;
  final bool busy, failed;
  bool get translated => text.isNotEmpty;
}

/// Only the finite set of bundled threads has translations. Keep the switch
/// across list recycling and navigation, until the scope or content changes.
final commentTranslationProvider =
    NotifierProvider.family<
      CommentTranslationController,
      CommentTranslation,
      CommentQuery
    >(CommentTranslationController.new);

class CommentTranslationController extends Notifier<CommentTranslation> {
  CommentTranslationController(this.thread);
  final CommentQuery thread;
  int _generation = 0;

  @override
  CommentTranslation build() {
    ref.watch(commentActionScopeProvider(thread.root));
    ref.watch(novelCommentToolsProvider);
    ref.watch(commentWriteAccessProvider(thread));
    ref.listen(commentSubmissionProvider(thread), (_, next) {
      if (next.phase == CommentSubmissionPhase.sent) reset();
    });
    ref.onDispose(() => _generation++);
    return const CommentTranslation();
  }

  void reset() {
    _generation++;
    state = const CommentTranslation();
  }

  Future<void> toggle() async {
    final tools = ref.read(novelCommentToolsProvider);
    if (tools == null ||
        state.busy ||
        thread.parentId == null ||
        thread.resource != CommentResource.novel ||
        !ref.read(commentWriteAccessProvider(thread))) {
      return;
    }
    if (state.translated) {
      reset();
      return;
    }
    final request = ++_generation;
    state = const CommentTranslation(busy: true);
    Map<String, String>? text;
    try {
      text = await tools.translateThread(thread);
    } catch (_) {
      text = null;
    }
    if (!ref.mounted ||
        request != _generation ||
        !identical(tools, ref.read(novelCommentToolsProvider)) ||
        !ref.read(commentWriteAccessProvider(thread))) {
      return;
    }
    state =
        text == null ||
            !text.containsKey(thread.parentId) ||
            text.values.any((v) => v.trim().isEmpty)
        ? const CommentTranslation(failed: true)
        : CommentTranslation(text: Map.unmodifiable(text));
  }
}

enum RemovalPhase { removing, failed, uncertain, checking, deleted }

class CommentRemoval {
  const CommentRemoval(this.query, this.target, this.phase);
  final CommentQuery query;
  final Comment target;
  final RemovalPhase phase;
  bool get busy =>
      phase == RemovalPhase.removing || phase == RemovalPhase.checking;
  bool get unresolved => busy || phase == RemovalPhase.uncertain;
}

/// A pending result belongs to the original account, novel and comment.
/// It survives navigation. A check never replays the delete operation.
final commentRemovalProvider =
    NotifierProvider.family<
      CommentRemovalController,
      CommentRemoval?,
      CommentQuery
    >(CommentRemovalController.new);

class CommentRemovalController extends Notifier<CommentRemoval?> {
  CommentRemovalController(this.root);
  final CommentQuery root;
  Timer? _expiry;

  @override
  CommentRemoval? build() {
    ref.onDispose(() => _expiry?.cancel());
    ref.watch(commentActionScopeProvider(root));
    ref.watch(novelCommentToolsProvider);
    ref.listen(commentWriteAccessProvider(root), (_, allowed) {
      final task = state;
      if (!allowed && task != null) {
        state = task.unresolved
            ? CommentRemoval(task.query, task.target, RemovalPhase.uncertain)
            : null;
      }
    });
    return null;
  }

  void dismiss(CommentRemoval task) {
    if (state == task && !task.unresolved) state = null;
  }

  Future<void> remove(Comment target) async {
    if (state?.unresolved == true) return;
    final query = CommentQuery.novel(root.artworkId, parentId: target.parentId);
    if (!ref.read(commentsProvider(query)).items.contains(target)) return;
    await _run(query, target, verify: false);
  }

  Future<void> retry(CommentRemoval task) async {
    if (state != task) return;
    if (task.phase == RemovalPhase.uncertain) {
      await _run(task.query, task.target, verify: true);
    } else if (task.phase == RemovalPhase.failed) {
      await remove(task.target);
    }
  }

  Future<void> _run(
    CommentQuery query,
    Comment target, {
    required bool verify,
  }) async {
    final tools = ref.read(novelCommentToolsProvider);
    final user = ref.read(currentUserIdProvider);
    if (tools == null ||
        user == null ||
        target.author.id != user ||
        target.isUnavailable ||
        query.root != root ||
        !ref.read(commentWriteAccessProvider(root))) {
      return;
    }
    final task = CommentRemoval(
      query,
      target,
      verify ? RemovalPhase.checking : RemovalPhase.removing,
    );
    _expiry?.cancel();
    state = task;
    CommentDeleteResult result;
    try {
      result = await (verify
          ? tools.checkRemoval(query, target.id)
          : tools.removeComment(query, target, user));
    } catch (_) {
      result = CommentDeleteResult.uncertain;
    }
    if (!ref.mounted ||
        state != task ||
        !ref.read(commentWriteAccessProvider(root))) {
      return;
    }
    state = CommentRemoval(query, target, switch (result) {
      CommentDeleteResult.deleted => RemovalPhase.deleted,
      CommentDeleteResult.retained => RemovalPhase.failed,
      CommentDeleteResult.uncertain => RemovalPhase.uncertain,
    });
    final feedback = state!;
    if (!feedback.unresolved) {
      _expiry = Timer(
        Duration(seconds: result == CommentDeleteResult.deleted ? 3 : 6),
        () => dismiss(feedback),
      );
    }
    if (result == CommentDeleteResult.deleted) {
      final thread = CommentQuery.novel(
        root.artworkId,
        parentId: query.parentId ?? target.id,
      );
      ref.invalidate(commentTranslationProvider(thread));
      ref.invalidate(commentsProvider(thread));
      ref.invalidate(commentsProvider(root));
    }
  }
}

import '../../artworks/data/demo_artworks.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/artist.dart';
import '../domain/comment.dart';
import '../domain/comment_repository.dart';
import '../domain/novel_comment_tools.dart';
import 'demo_artwork_comments.dart';
import 'demo_novel_comments.dart';

final class _DemoArtworkCommentCursor implements PageCursor {
  const _DemoArtworkCommentCursor(this.page);
  final int page;

  @override
  bool operator ==(Object other) =>
      other is _DemoArtworkCommentCursor && other.page == page;

  @override
  int get hashCode => page.hashCode;
}

final class DemoCommentRepository
    implements CommentRepository, NovelCommentTools {
  DemoCommentRepository({this.sampleNovelComments = false});
  final bool sampleNovelComments;
  final _translationFailures = <CommentQuery>{};
  final _deleteFailures = <CommentQuery>{};
  final _removed = <(CommentQuery, String)>{};

  bool _supports(CommentQuery query) =>
      sampleNovelComments && query.resource == CommentResource.novel;

  final _comments = <CommentQuery, List<Comment>>{};
  final _continuations = <CommentQuery, List<Comment>>{};
  int _sequence = 910000000;

  List<Comment> _items(CommentQuery query) => _comments.putIfAbsent(
    query,
    () => _supports(query)
        ? DemoNovelComments.seed(query)
        : sampleNovelComments
        ? _illustration(query)
        : query.parentId != null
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

  List<Comment> _illustration(CommentQuery query) {
    final artist = demoArtworkDetails
        .where((d) => d.artwork.id == query.artworkId)
        .firstOrNull
        ?.artwork
        .artist;
    if (query.artworkId == DemoArtworkComments.workId && artist?.id != null) {
      return DemoArtworkComments.seed(query, artist!);
    }
    if (query.parentId != null) {
      return query.parentId == '930001' && artist != null
          ? [
              Comment(
                id: '930002',
                parentId: '930001',
                author: artist,
                text: '谢谢喜欢，想把光线画得柔和一点。',
              ),
            ]
          : [];
    }
    return [
      Comment(
        id: '930001',
        author: const Artist(id: 'demo-reader', name: '月见里'),
        text: '光影很温柔，感谢分享。♡',
        hasReplies: artist != null,
        createdAt: DateTime.utc(2026, 12, 4, 2),
      ),
      const Comment(
        id: '930003',
        author: Artist(id: 'demo-guest', name: '星野'),
        text: '',
        stamp: CommentStamp(id: '101'),
      ),
    ];
  }

  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final sampleArtworkRoot = _hasContinuation(query);
    if (cursor != null) {
      if (sampleArtworkRoot && cursor == const _DemoArtworkCommentCursor(1)) {
        return PageResult(
          items: _continuations.putIfAbsent(
            query,
            () => DemoArtworkComments.continuation(query),
          ),
        );
      }
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return PageResult(
      items: _items(query),
      nextCursor: sampleArtworkRoot ? const _DemoArtworkCommentCursor(1) : null,
    );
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
      author: !sampleNovelComments
          ? const Artist(id: 'demo-viewer', name: '示例观看者')
          : _supports(query)
          ? DemoNovelComments.viewer
          : DemoArtworkComments.viewer,
      text: draft.text.trim(),
      createdAt: DateTime.now().toUtc(),
      parentId: query.parentId,
      stamp: draft.stampId == null ? null : CommentStamp(id: draft.stampId!),
    );
    _items(query).insert(0, item);
    if (sampleNovelComments && query.parentId != null) {
      _syncParent(query);
    }
    return item;
  }

  bool _hasContinuation(CommentQuery query) =>
      sampleNovelComments &&
      query == const CommentQuery(DemoArtworkComments.workId);

  List<Comment> _parentPage(CommentQuery query) {
    final roots = _items(query.root);
    if (roots.any((c) => c.id == query.parentId)) return roots;
    return _continuations[query.root] ?? const [];
  }

  void _syncParent(CommentQuery query) {
    final roots = _parentPage(query);
    final index = roots.indexWhere((c) => c.id == query.parentId);
    if (index < 0) return;
    final parent = roots[index];
    final replies = _items(query).isNotEmpty;
    if (parent.hasReplies == replies) return;
    if (parent.isUnavailable && !replies) {
      roots.removeAt(index);
      return;
    }
    roots[index] = Comment(
      id: parent.id,
      author: parent.author,
      text: parent.text,
      createdAt: parent.createdAt,
      stamp: parent.stamp,
      hasReplies: replies,
    );
  }

  @override
  bool canTranslate(Comment comment) =>
      sampleNovelComments &&
      comment.text.isNotEmpty &&
      comment.stamp == null &&
      (DemoNovelComments.samples[comment.id]?.$1 == comment.text ||
          DemoArtworkComments.samples[comment.id]?.$1 == comment.text);

  @override
  bool supportsAutoTranslation(CommentQuery root) => _hasContinuation(root);

  @override
  Map<String, String>? localTranslation(CommentQuery thread) {
    if (!supportsAutoTranslation(thread.root) ||
        thread.parentId != DemoArtworkComments.foreignThread) {
      return null;
    }
    return _completeTranslation(thread);
  }

  @override
  Future<Map<String, String>?> translateThread(CommentQuery thread) async {
    if (!sampleNovelComments || thread.parentId == null) return null;
    if (!_supports(thread) && !_hasContinuation(thread.root)) return null;
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (thread.parentId == DemoNovelComments.question &&
        _translationFailures.add(thread)) {
      return null;
    }
    return _completeTranslation(thread);
  }

  Map<String, String>? _completeTranslation(CommentQuery thread) {
    final samples = _supports(thread)
        ? DemoNovelComments.samples
        : DemoArtworkComments.samples;
    final parent = _parentPage(thread)
        .where((c) => c.id == thread.parentId)
        .firstOrNull;
    if (parent == null || !canTranslate(parent)) return null;
    final result = <String, String>{};
    for (final comment in [parent, ..._items(thread)]) {
      if (comment.isUnavailable || comment.stamp != null) continue;
      // A newly written reply has no authored translation. Keep the entire
      // group in its source language instead of claiming partial success.
      final pair = samples[comment.id];
      if (pair == null || pair.$1 != comment.text || pair.$2.trim().isEmpty) {
        return null;
      }
      result[comment.id] = pair.$2;
    }
    return Map.unmodifiable(result);
  }

  @override
  Future<CommentDeleteResult> removeComment(
    CommentQuery query,
    Comment comment,
    String userId,
  ) async {
    if (!_supports(query) ||
        userId != 'demo-viewer' ||
        comment.author.id != userId ||
        comment.isUnavailable ||
        comment.parentId != query.parentId) {
      return CommentDeleteResult.retained;
    }
    final items = _items(query);
    final index = items.indexOf(comment);
    if (index < 0) return checkRemoval(query, comment.id);
    if (comment.id == DemoNovelComments.failed && _deleteFailures.add(query)) {
      return CommentDeleteResult.retained;
    }
    if (comment.hasReplies) {
      // Children remain reachable after their parent's body is removed.
      items[index] = Comment(
        id: comment.id,
        author: const Artist(),
        text: '',
        hasReplies: true,
      );
    } else {
      items.removeAt(index);
    }
    if (query.parentId != null) _syncParent(query);
    _removed.add((query, comment.id));
    return comment.id == DemoNovelComments.uncertain
        ? CommentDeleteResult.uncertain
        : CommentDeleteResult.deleted;
  }

  @override
  Future<CommentDeleteResult> checkRemoval(
    CommentQuery query,
    String id,
  ) async {
    if (!_supports(query)) return CommentDeleteResult.uncertain;
    if (_removed.contains((query, id))) return CommentDeleteResult.deleted;
    return _items(query).any((c) => c.id == id && !c.isUnavailable)
        ? CommentDeleteResult.retained
        : CommentDeleteResult.uncertain;
  }
}

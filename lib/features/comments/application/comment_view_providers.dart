import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../data/demo_artwork_comments.dart';
import '../data/demo_novel_comments.dart';
import '../domain/comment.dart';
import '../domain/comment_display.dart';
import '../domain/novel_comment_tools.dart';
import 'comment_providers.dart';

final commentActionsProvider = Provider<CommentActions?>((ref) => null);

/// Non-secret identity of a comment action and its late feedback.
final commentActionScopeProvider = Provider.autoDispose
    .family<Object, CommentQuery>(
      (ref, query) => (
        ref.watch(artworkAccountScopeProvider),
        ref.watch(currentUserIdProvider),
        ref.watch(commentRepositoryProvider),
        ref.watch(commentActionsProvider),
        ref.watch(contentControlsRepositoryProvider),
        query.resource == CommentResource.novel
            ? ref.watch(novelRepositoryProvider)
            : null,
      ),
    );

final commentToolsProvider = Provider.autoDispose
    .family<NovelCommentTools?, CommentResource>((ref, resource) {
      if (ref.watch(commentViewerProvider(resource)) == null) return null;
      final repository = ref.watch(commentRepositoryProvider);
      return repository is NovelCommentTools
          ? repository as NovelCommentTools
          : null;
    });

final commentDisplayProvider =
    NotifierProvider.family<
      CommentDisplayController,
      CommentDisplay,
      CommentQuery
    >(CommentDisplayController.new);

class CommentDisplayController extends Notifier<CommentDisplay> {
  CommentDisplayController(this.query);
  final CommentQuery query;
  @override
  CommentDisplay build() {
    ref.watch(artworkAccountScopeProvider);
    ref.watch(commentRepositoryProvider);
    final tools = ref.watch(commentToolsProvider(query.resource));
    return CommentDisplay(
      autoTranslate: tools?.supportsAutoTranslation(query) == true
          ? true
          : null,
    );
  }

  void apply(CommentDisplay value) => state = value;
}

/// Bundled artwork decorates only the synthetic novel discussion, never a
/// missing or restricted online resource.
final demoCommentArtworkProvider = Provider(
  (ref) => ref.watch(demoInteractionsProvider)
      ? (cover: DemoNovelComments.cover, viewer: DemoNovelComments.viewer)
      : null,
);

final commentViewerProvider = Provider.autoDispose.family((
  Ref ref,
  CommentResource resource,
) {
  if (!ref.watch(demoInteractionsProvider)) return null;
  final viewer = resource == CommentResource.novel
      ? ref.watch(demoCommentArtworkProvider)?.viewer
      : DemoArtworkComments.viewer;
  return viewer?.id == ref.watch(currentUserIdProvider) ? viewer : null;
});

/// Metadata may fail independently of the comment list. Hidden covers never
/// enter the shared image loader; unknown counts remain unknown.
final commentWorkContextProvider = Provider.autoDispose
    .family<CommentWorkContext?, CommentQuery>((ref, query) {
      if (query.resource == CommentResource.novel) {
        final novel = ref
            .watch(novelDetailProvider(query.artworkId))
            .asData
            ?.value;
        if (novel == null) return null;
        return CommentWorkContext(
          title: novel.title,
          author: novel.author,
          textLength: novel.textLength,
          thumbnail: ref.watch(novelGateProvider(novel)) == null
              ? novel.cover ?? ref.watch(demoCommentArtworkProvider)?.cover
              : null,
        );
      }
      final work = ref
          .watch(artworkProvider(query.artworkId))
          .asData
          ?.value
          .artwork;
      if (work == null) return null;
      return CommentWorkContext(
        title: work.title,
        author: work.artist,
        createdAt: work.createdAt,
        commentCount: work.commentCount,
        thumbnail: ref.watch(artworkContentGateProvider(work)) == null
            ? work.images.squareMedium ??
                  work.images.medium ??
                  work.images.large
            : null,
      );
    });

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/demo_draft_recovery.dart';
import '../../auth/presentation/demo_draft_action.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';

final _canRecover = Provider.autoDispose.family<bool, CommentQuery>((
  ref,
  query,
) {
  if (ref.watch(demoDraftOwnerProvider) == null ||
      !ref.watch(commentWriteAccessProvider(query))) {
    return false;
  }
  if (query.resource == CommentResource.novel) {
    final novel = ref.watch(novelDetailProvider(query.artworkId)).asData?.value;
    return novel != null &&
        novel.id == query.artworkId &&
        ref.watch(novelGateProvider(novel)) == null;
  }
  final artwork = ref
      .watch(artworkProvider(query.artworkId))
      .asData
      ?.value
      .artwork;
  return artwork != null &&
      artwork.id == query.artworkId &&
      ref.watch(artworkContentGateProvider(artwork)) == null;
});

class DemoCommentRecovery extends ConsumerWidget {
  const DemoCommentRecovery({
    required this.query,
    required this.text,
    super.key,
  });
  final CommentQuery query;
  final TextEditingController text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(_canRecover(query))) return const SizedBox.shrink();
    final p = commentSubmissionProvider(query);
    final controller = ref.read(p.notifier);
    if (!ref.watch(p.select((s) => s.canEdit))) return const SizedBox.shrink();
    return DemoDraftAction<(String, String?)>(
      target: (query, ref.watch(commentRepositoryProvider), controller),
      allowed: () =>
          ref.read(_canRecover(query)) &&
          ref.read(p).canEdit &&
          identical(ref.read(p.notifier), controller),
      suspend: () {
        final draft = (controller.textDraft, ref.read(p).draft.stampId);
        controller.discardDraft();
        text.clear();
        return draft;
      },
      restore: (draft) {
        if (ref.read(p).draft.isValid || text.text.isNotEmpty) return;
        controller.setDraft(CommentDraft(text: draft.$1));
        if (draft.$2 case final stamp?) controller.selectStamp(stamp);
        text.text = draft.$1;
      },
    );
  }
}

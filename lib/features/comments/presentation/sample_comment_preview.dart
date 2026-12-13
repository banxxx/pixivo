import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';

class SampleCommentPreview extends ConsumerWidget {
  const SampleCommentPreview({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = CommentQuery.novel(id);
    if (!ref.watch(demoInteractionsProvider) ||
        !ref.watch(commentWriteAccessProvider(query))) {
      return const SizedBox.shrink();
    }
    final rules = ref.watch(contentControlsProvider);
    if (rules.restoreFailed || rules.isRestoring) {
      return const SizedBox.shrink();
    }
    final comments = ref.watch(commentsProvider(query));
    for (final item in comments.items) {
      final author = item.author.id;
      if (author == null ||
          item.text.isEmpty ||
          ref.watch(artistBlockedProvider(author)) ||
          rules.value.rules.contains(
            HiddenContentRule(kind: HiddenContentKind.artist, value: author),
          )) {
        continue;
      }
      return Text(
        '${item.author.name} · ${item.text}',
        key: const ValueKey('demo-novel-preview'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, height: 1.5),
      );
    }
    return Text(
      context.l10n.sampleEmptyPreview,
      style: const TextStyle(fontSize: 11),
    );
  }
}

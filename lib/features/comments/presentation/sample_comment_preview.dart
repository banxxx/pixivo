import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../core/config/demo_interactions.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../../content_control/domain/official_mute.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';

class NovelCommentPreview extends ConsumerWidget {
  const NovelCommentPreview({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = CommentQuery.novel(id);
    final demo = ref.watch(demoInteractionsProvider);
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    if ((!demo && !online) ||
        (online && ref.watch(currentUserIdProvider) == null) ||
        !ref.watch(commentWriteAccessProvider(query))) {
      return const SizedBox.shrink();
    }
    final rules = ref.watch(contentControlsProvider);
    if (rules.restoreFailed || rules.isRestoring) {
      return const SizedBox.shrink();
    }
    final mute = ref.watch(officialMuteProvider);
    if (online && !mute.verified) {
      return const SizedBox.shrink();
    }
    final comments = ref.watch(commentsProvider(query));
    if (!comments.hasLoaded ||
        comments.initialError != null ||
        comments.refreshError != null) {
      return const SizedBox.shrink();
    }
    for (final item in comments.items) {
      final author = item.author.id;
      if (author == null ||
          item.text.trim().isEmpty ||
          item.parentId != null ||
          (mute.value?.entries.any(
                (entry) =>
                    entry.kind == OfficialMuteKind.artist &&
                    entry.value == author,
              ) ??
              false) ||
          ref.watch(artistBlockedProvider(author)) ||
          rules.value.rules.contains(
            HiddenContentRule(kind: HiddenContentKind.artist, value: author),
          )) {
        continue;
      }
      return Text(
        item.author.name.isEmpty
            ? item.text
            : '${item.author.name} · ${item.text}',
        key: ValueKey(demo ? 'demo-novel-preview' : 'novel-comment-preview'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, height: 1.5),
      );
    }
    if (!demo) return const SizedBox.shrink();
    return Text(
      context.l10n.sampleEmptyPreview,
      style: const TextStyle(fontSize: 11),
    );
  }
}

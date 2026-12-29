import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';

class NovelCommentStampPreview extends ConsumerWidget {
  const NovelCommentStampPreview({
    required this.query,
    required this.hasText,
    super.key,
  });
  final CommentQuery query;
  final bool hasText;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final selected = ref.watch(commentSubmissionProvider(query)).draft.stampId;
    final stamp = ref
        .watch(commentStampsProvider)
        .asData
        ?.value
        .where((s) => s.id == selected)
        .firstOrNull;
    return Container(
      key: const ValueKey('nc-stamp-preview'),
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox.square(
            key: const ValueKey('nc-stamp-preview-image'),
            dimension: 64,
            child: selected == null
                ? AppGlyphIcon(
                    AppGlyph.commentSmile,
                    color: colors.onSurfaceVariant,
                  )
                : Semantics(
                    label: l.commentsPageChild5(selected),
                    child: _StampImage(stamp ?? CommentStamp(id: selected)),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selected == null ? l.naSelectStamp : l.naStampSeparate,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (hasText) ...[
                  const SizedBox(height: 4),
                  Text(
                    l.ncSavedText,
                    style: TextStyle(
                      fontSize: 11,
                      height: 15 / 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  l.naEditTextHint,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NovelCommentExpressionTabs extends StatelessWidget {
  const NovelCommentExpressionTabs({
    required this.stamps,
    this.compact = false,
    this.novel = false,
    required this.onChanged,
    super.key,
  });
  final bool stamps, compact, novel;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('nc-expression-tabs'),
      constraints: BoxConstraints(minHeight: compact ? 48 : 56),
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: compact ? 0 : 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final stamp in [false, true]) ...[
            if (stamp) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: stamp == stamps,
                button: true,
                child: InkWell(
                  key: ValueKey(stamp ? 'nc-stamp-tab' : 'nc-emoji-tab'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: onChanged == null ? null : () => onChanged!(stamp),
                  child: Container(
                    constraints: BoxConstraints(minHeight: novel ? 40 : 48),
                    padding: EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: novel ? 4 : 2,
                    ),
                    decoration: BoxDecoration(
                      color: stamps == stamp
                          ? colors.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          stamp ? l.ncStamps : l.ncEmoji,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            fontWeight: novel
                                ? FontWeight.w500
                                : FontWeight.w600,
                            color: stamp == stamps
                                ? (novel
                                      ? colors.onPrimaryContainer
                                      : colors.primary)
                                : colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          stamp ? l.naSeparate : l.naInline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            height: 13 / 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NovelCommentStampPicker extends ConsumerWidget {
  const NovelCommentStampPicker({
    required this.query,
    required this.enabled,
    super.key,
  });
  final CommentQuery query;
  final bool enabled;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final selected = ref.watch(commentSubmissionProvider(query)).draft.stampId;
    return ref
        .watch(commentStampsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => TextButton(
            key: const ValueKey('nc-stamp-retry'),
            onPressed: enabled
                ? () => ref.invalidate(commentStampsProvider)
                : null,
            child: Text(l.commentsPageChild16),
          ),
          data: (items) => items.isEmpty
              ? Text(l.commentsPageChild17)
              : Wrap(
                  key: const ValueKey('nc-stamp-grid'),
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    for (final stamp in items)
                      Semantics(
                        selected: selected == stamp.id,
                        button: true,
                        label: l.commentsPageChild5(stamp.id),
                        child: InkWell(
                          key: ValueKey('nc-stamp-${stamp.id}'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: !enabled
                              ? null
                              : () => ref
                                    .read(
                                      commentSubmissionProvider(query).notifier,
                                    )
                                    .selectStamp(stamp.id),
                          child: Container(
                            width: 80,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                width: 1.5,
                                color: selected == stamp.id
                                    ? (query.resource == CommentResource.novel
                                          ? AppActionColors.of(context).onSoft
                                          : colors.primary)
                                    : Colors.transparent,
                              ),
                            ),
                            child: SizedBox(
                              key: ValueKey('nc-stamp-image-${stamp.id}'),
                              width: stamp.image == null ? 74 : 48,
                              height: stamp.image == null ? 56 : 48,
                              child: _StampImage(stamp),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        );
  }
}

class _StampImage extends StatelessWidget {
  const _StampImage(this.stamp);
  final CommentStamp stamp;
  @override
  Widget build(BuildContext context) => stamp.image == null
      ? ExcludeSemantics(
          child: Center(
            child: Text(
              context.l10n.commentsPageChild5(stamp.id),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, height: 1.2),
            ),
          ),
        )
      : AppImage(uri: stamp.image, fit: BoxFit.contain);
}

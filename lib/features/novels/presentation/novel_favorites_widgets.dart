import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';

class NovelFavoriteRow extends ConsumerWidget {
  const NovelFavoriteRow({
    required this.novel,
    required this.onOpen,
    required this.onEdit,
    this.selected,
    this.onSelect,
    super.key,
  });
  final Novel novel;
  final VoidCallback? onOpen, onEdit, onSelect;
  final bool? selected;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final hidden = ref.watch(novelGateProvider(novel)) != null;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final action = selected != null
        ? Checkbox(
            key: ValueKey('nf-check-${novel.id}'),
            shape: const CircleBorder(),
            value: selected!,
            onChanged: hidden || onSelect == null ? null : (_) => onSelect!(),
          )
        : IconButton(
            key: ValueKey('nf-edit-${novel.id}'),
            tooltip: l.nfEdit,
            onPressed: hidden ? null : onEdit,
            icon: const AppGlyphIcon(
              AppGlyph.heartFilled,
              size: 12,
              color: Color(0xFFFF4F5D),
            ),
          );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          hidden ? l.nfHidden : novel.title,
          maxLines: large ? 3 : 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        if (!hidden) ...[
          const SizedBox(height: 3),
          Text(
            novel.author.name.isEmpty ? l.nfNoAuthor : novel.author.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
          ),
          if (novel.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Wrap(
                spacing: 5,
                runSpacing: 3,
                children: [
                  for (final tag in novel.tags.take(2))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          height: 1.45,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Text(
            '${novel.textLength == null ? l.novelDetailPageChildren : l.nfLength(novel.textLength.toString())} · ${l.nfMissingTime}',
            maxLines: large ? 3 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
          ),
        ],
      ],
    );
    return InkWell(
      key: ValueKey('nf-row-${novel.id}'),
      onTap: hidden
          ? null
          : selected != null
          ? onSelect
          : onOpen,
      onLongPress: hidden || selected != null ? null : onEdit,
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: large
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 56,
                height: 76,
                child: hidden || novel.cover == null
                    ? ColoredBox(
                        color: c.surfaceContainerLow,
                        child: Icon(
                          hidden
                              ? Icons.visibility_off_outlined
                              : Icons.menu_book_outlined,
                          size: 20,
                        ),
                      )
                    : AppImage(uri: novel.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: content),
            SizedBox(width: 48, child: action),
          ],
        ),
      ),
    );
  }
}

class NovelFavoriteStatus extends StatelessWidget {
  const NovelFavoriteStatus({
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
    super.key,
  });
  final String title, message, action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: c.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    size: 28,
                    color: c.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    color: c.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 220,
                  height: MediaQuery.textScalerOf(context).scale(14) > 21
                      ? 72
                      : 48,
                  child: FilledButton(
                    key: const ValueKey('nf-status-action'),
                    onPressed: onAction,
                    child: Text(action),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

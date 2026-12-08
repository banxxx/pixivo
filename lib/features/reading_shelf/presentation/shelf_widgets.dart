import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../domain/shelf_entry.dart';

String shelfDate(DateTime value) {
  final d = value.toLocal();
  String two(int i) => i.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

class ShelfRow extends StatelessWidget {
  const ShelfRow({
    required this.entry,
    required this.hidden,
    required this.managing,
    required this.selected,
    required this.onTap,
    required this.onContinue,
    this.unsaved = false,
    super.key,
  });
  final ShelfEntry entry;
  final bool hidden, managing, selected, unsaved;
  final VoidCallback? onTap, onContinue;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme, e = entry;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final artwork = e.local ? e.mangaProgress?.artwork : null,
        novel = e.local ? e.novelProgress?.novel : null;
    Widget cover = Container(
      width: 64,
      height: 88,
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: hidden
          ? const Icon(Icons.visibility_off_outlined, size: 22)
          : artwork != null
          ? ArtworkImage(artwork: artwork)
          : novel?.cover != null
          ? AppImage(uri: novel!.cover!)
          : Icon(Icons.menu_book_outlined, color: c.onSurfaceVariant),
    );
    String progress() {
      if (e.mangaProgress != null && e.local) {
        final p = e.mangaProgress!;
        return l.shelfLocalPage(
          (p.pageIndex + 1).toString(),
          p.pageCount == null ? '' : ' / ${p.pageCount}',
        );
      }
      if (e.novelProgress != null && e.local) {
        return l.shelfLocalNovel(
          e.novelProgress!.completed ? l.shelfCompleted : l.shelfReading,
        );
      }
      return e.unread == null
          ? l.shelfUnknownUpdate
          : e.unread!
          ? l.shelfUnread
          : l.shelfNoUnread;
    }

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          hidden ? l.shelfHidden : e.title,
          maxLines: large ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13),
        ),
        if (!hidden) ...[
          if (e.mangaWatch?.artist.name.isNotEmpty == true)
            Text(
              e.mangaWatch!.artist.name,
              style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
            ),
          const SizedBox(height: 3),
          Text(
            progress(),
            maxLines: large ? 3 : 2,
            style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 3),
          Text(
            e.local
                ? shelfDate(e.readAt!)
                : e.updatedAt == null
                ? l.shelfDateMissing
                : shelfDate(e.updatedAt!),
            style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
          ),
          if (unsaved)
            Text(
              l.shelfUnsaved,
              style: TextStyle(fontSize: 10, color: c.error),
            ),
        ],
      ],
    );
    final action = managing
        ? SizedBox(
            width: 48,
            height: 48,
            child: Checkbox(
              key: ValueKey('shelf-check-${e.key.kind.name}-${e.key.id}'),
              shape: const CircleBorder(),
              value: selected,
              onChanged: hidden || onTap == null ? null : (_) => onTap!(),
            ),
          )
        : TextButton(
            key: ValueKey('shelf-continue-${e.key.kind.name}-${e.key.id}'),
            onPressed: hidden ? null : onContinue,
            child: Text(
              e.local || e.readAt != null ? l.shelfContinue : l.shelfDirectory,
              style: const TextStyle(fontSize: 10),
            ),
          );
    return InkWell(
      key: ValueKey(
        (e.local
                ? (e.novelProgress != null
                      ? 'novel-continue-'
                      : 'manga-continue-')
                : (e.novelSeries != null
                      ? 'novel-watched-'
                      : 'manga-watched-')) +
            e.key.id,
      ),
      onTap: onTap,
      child: Container(
        key: ValueKey('shelf-row-${e.key.kind.name}-${e.key.id}'),
        constraints: BoxConstraints(minHeight: e.local ? 112 : 100),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      cover,
                      const SizedBox(width: 12),
                      Expanded(child: details),
                    ],
                  ),
                  Align(alignment: Alignment.centerRight, child: action),
                ],
              )
            : Row(
                children: [
                  cover,
                  const SizedBox(width: 12),
                  Expanded(child: details),
                  action,
                ],
              ),
      ),
    );
  }
}

class ShelfStatus extends StatelessWidget {
  const ShelfStatus({
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
    this.secondary,
    this.onSecondary,
    this.icon = Icons.menu_book_outlined,
    super.key,
  });
  final String title, message, action;
  final VoidCallback onAction;
  final String? secondary;
  final VoidCallback? onSecondary;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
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
                  child: Icon(icon, size: 28, color: c.onSurfaceVariant),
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
                    fontSize: 11,
                    height: 1.5,
                    color: c.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: FilledButton(
                    key: const ValueKey('shelf-status-action'),
                    onPressed: onAction,
                    child: Text(action),
                  ),
                ),
                if (secondary != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 220,
                    child: FilledButton.tonal(
                      key: const ValueKey('shelf-status-secondary'),
                      onPressed: onSecondary,
                      child: Text(secondary!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

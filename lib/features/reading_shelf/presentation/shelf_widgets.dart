import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../domain/shelf_entry.dart';

String shelfDate(DateTime value) {
  final d = value.toLocal();
  String two(int i) => i.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

class ShelfNotice extends StatelessWidget {
  const ShelfNotice(this.message, {this.warning = false, super.key});

  final String message;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final color = warning
        ? CollectionStyle.warning(context)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          AppGlyphIcon(
            warning ? AppGlyph.circleAlert : AppGlyph.infoOutline,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 10, height: 1.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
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
    final cover = Container(
      clipBehavior: Clip.antiAlias,
      width: 64,
      height: 88,
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: hidden
          ? Center(
              child: AppGlyphIcon(
                AppGlyph.eyeOffOutline,
                size: 22,
                color: c.onSurfaceVariant,
              ),
            )
          : artwork != null
          ? ArtworkImage(artwork: artwork)
          : novel?.cover != null
          ? AppImage(uri: novel!.cover!)
          : const Center(child: _ShelfBook(size: 24)),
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
      final state = e.unread == null
          ? l.shelfUnknownUpdate
          : e.unread!
          ? l.shelfUnread
          : l.shelfNoUnread;
      final chapters = e.mangaWatch?.publishedCount;
      final novels = e.novelSeries?.count;
      if (chapters != null && chapters > 0) {
        return '${l.mangaSeriesCount(chapters.toString())} · $state';
      }
      if (novels != null && novels > 0) {
        return '${l.novelSeriesCount(novels.toString())} · $state';
      }
      return state;
    }

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          hidden ? l.shelfHidden : e.title,
          maxLines: large ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            height: 19 / 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (!hidden) ...[
          const SizedBox(height: 4),
          if (e.mangaWatch?.artist.name.trim().isNotEmpty == true) ...[
            Text(
              e.mangaWatch!.artist.name,
              maxLines: large ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                height: 1.4,
                color: c.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 3),
          ],
          Text(
            progress(),
            maxLines: large ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              height: 1.4,
              color: c.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (!e.local && e.unread == true) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppActionColors.of(context).onSoft,
                  ),
                  child: const SizedBox.square(dimension: 6),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  e.local
                      ? shelfDate(e.readAt!)
                      : e.updatedAt == null
                      ? l.shelfDateMissing
                      : shelfDate(e.updatedAt!),
                  style: TextStyle(
                    fontSize: e.local ? 10 : 9,
                    height: 1.4,
                    color: c.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (unsaved)
            Text(
              l.shelfUnsaved,
              style: TextStyle(fontSize: 10, color: c.error),
            ),
        ],
      ],
    );
    final actions = AppActionColors.of(context);
    final continuation = TextButton(
      key: ValueKey('shelf-continue-${e.key.kind.name}-${e.key.id}'),
      onPressed: hidden ? null : onContinue,
      style: TextButton.styleFrom(
        backgroundColor: actions.soft,
        foregroundColor: actions.onSoft,
        disabledBackgroundColor: c.surfaceContainerHighest,
        disabledForegroundColor: c.onSurface.withValues(alpha: .38),
        shape: e.local
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
            : const StadiumBorder(),
        minimumSize: Size(40, e.local ? 30 : 26),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        textStyle: Theme.of(context).textTheme.labelSmall!
            .copyWith(fontSize: 10, height: 1.6, fontWeight: FontWeight.w400),
      ),
      child: Text(
        e.local || e.readAt != null ? l.shelfContinue : l.shelfDirectory,
      ),
    );
    final enabled = !hidden && onTap != null;
    final action = !managing
        ? continuation
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (e.local) continuation,
              Semantics(
                checked: selected,
                enabled: enabled,
                label: hidden ? l.shelfHidden : e.title,
                child: InkWell(
                  key: ValueKey('shelf-check-${e.key.kind.name}-${e.key.id}'),
                  onTap: enabled ? onTap : null,
                  customBorder: const CircleBorder(),
                  child: SizedBox.square(
                    dimension: 48,
                    child: Align(
                      alignment: const Alignment(.8, 0),
                      child: Container(
                        width: e.local ? 20 : 22,
                        height: e.local ? 20 : 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? actions.fill : Colors.transparent,
                          border: selected
                              ? null
                              : Border.all(color: c.outlineVariant, width: 1.5),
                        ),
                        child: selected
                            ? Center(
                                child: AppGlyphIcon(
                                  AppGlyph.check,
                                  size: 12,
                                  color: actions.onFill,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
    this.actionKey = const ValueKey('shelf-status-action'),
    this.secondary,
    this.onSecondary,
    this.icon = const _ShelfBook(),
    super.key,
  });
  final String title, message, action;
  final VoidCallback onAction;
  final Key actionKey;
  final String? secondary;
  final VoidCallback? onSecondary;
  final Widget icon;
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
                    color: CollectionStyle.raised(context),
                    shape: BoxShape.circle,
                  ),
                  child: IconTheme(
                    data: IconThemeData(size: 28, color: c.onSurfaceVariant),
                    child: Center(child: icon),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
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
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: FilledButton(
                    key: actionKey,
                    style: CollectionStyle.button(context, size: 14),
                    onPressed: onAction,
                    child: Text(action),
                  ),
                ),
                if (secondary != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 220,
                    child: FilledButton(
                      style: CollectionStyle.button(
                        context,
                        secondary: true,
                        size: 14,
                      ),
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

class _ShelfBook extends StatelessWidget {
  const _ShelfBook({this.size = 28});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _OpenBookPainter(Theme.of(context).colorScheme.onSurfaceVariant),
  );
}

class _OpenBookPainter extends CustomPainter {
  const _OpenBookPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final pages = Path()
      ..moveTo(12, 21)
      ..lineTo(12, 7)
      ..quadraticBezierTo(12, 3, 8, 3)
      ..lineTo(2, 3)
      ..lineTo(2, 18)
      ..lineTo(8, 18)
      ..quadraticBezierTo(11, 18, 12, 21)
      ..quadraticBezierTo(13, 18, 16, 18)
      ..lineTo(22, 18)
      ..lineTo(22, 3)
      ..lineTo(16, 3)
      ..quadraticBezierTo(12, 3, 12, 7);
    canvas.drawPath(pages, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OpenBookPainter oldDelegate) =>
      oldDelegate.color != color;
}

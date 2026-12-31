import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_loading.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_widgets.dart' show novelFailureLabel;

class NovelFavoriteRow extends ConsumerWidget {
  const NovelFavoriteRow({
    required this.novel,
    required this.onOpen,
    required this.onEdit,
    this.result = false,
    this.selected,
    this.onSelect,
    super.key,
  });
  final Novel novel;
  final VoidCallback? onOpen, onEdit, onSelect;
  final bool? selected;
  final bool result;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final hidden = ref.watch(novelGateProvider(novel)) != null;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final actions = AppActionColors.of(context);
    final action = selected != null
        ? Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: [
              Checkbox(
                key: ValueKey('nf-check-${novel.id}'),
                value: selected!,
                fillColor: const WidgetStatePropertyAll(Colors.transparent),
                checkColor: Colors.transparent,
                side: BorderSide.none,
                onChanged: hidden || onSelect == null
                    ? null
                    : (_) => onSelect!(),
              ),
              IgnorePointer(
                child: Container(
                  width: 23,
                  height: 23,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected! ? actions.fill : null,
                    border: selected!
                        ? null
                        : Border.all(color: c.outlineVariant, width: 1.5),
                  ),
                  child: selected!
                      ? AppGlyphIcon(
                          AppGlyph.check,
                          size: 13,
                          color: actions.onFill,
                        )
                      : null,
                ),
              ),
            ],
          )
        : IconButton(
            alignment: AlignmentDirectional.centerEnd,
            padding: EdgeInsets.zero,
            key: ValueKey('nf-edit-${novel.id}'),
            tooltip: l.nfEdit,
            onPressed: hidden ? null : onEdit,
            icon: AppGlyphIcon(
              result || hidden ? AppGlyph.heartOutline : AppGlyph.heartFilled,
              size: 12,
              color: result || hidden
                  ? c.onSurfaceVariant
                  : const Color(0xFFFF454C),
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
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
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
                        color: CollectionStyle.panel(context),
                        borderRadius: BorderRadius.circular(20),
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

/// Continuation shared by the collection, tag list, filter and picker.
/// An empty page can still have a cursor, including while a request is pending.
class NovelFavoriteFooter extends StatelessWidget {
  const NovelFavoriteFooter({
    required this.state,
    required this.actionKey,
    required this.onRefresh,
    required this.onLoadMore,
    this.emptyHint,
    this.locked = false,
    super.key,
  });

  final PageListState<Object> state;
  final Key actionKey;
  final VoidCallback onRefresh, onLoadMore;
  final String? emptyHint;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (state.isRefreshing || state.initialError != null) {
      return const SizedBox.shrink();
    }
    if (state.isLoadingMore) {
      return const AppListStatusNotice(AppListStatus.loadingMore);
    }
    if (state.cursorLoopDetected) {
      if (state.refreshError != null) return const SizedBox.shrink();
      return PageMessage(
        placement: MessagePlacement.footer,
        title: l.artistListPageTitle5,
        action: TextButton(
          onPressed: locked ? null : onRefresh,
          child: Text(l.refreshAgain),
        ),
      );
    }
    if (!state.canLoadMore) return const SizedBox.shrink();
    final error = state.loadMoreError;
    final action = TextButton(
      key: actionKey,
      onPressed: locked ? null : onLoadMore,
      child: Text(
        error != null
            ? l.retryLoadMore
            : emptyHint != null
            ? l.continueLoading
            : l.nfLoadMore,
      ),
    );
    final hint = error != null
        ? novelFailureLabel(error)
        : state.refreshError == null
        ? emptyHint
        : null;
    if (hint == null) return action;
    return PageMessage(
      placement: MessagePlacement.footer,
      glyph: error == null ? AppGlyph.infoOutline : AppGlyph.circleAlert,
      title: hint,
      action: action,
    );
  }
}

class NovelFavoriteStatus extends StatelessWidget {
  const NovelFavoriteStatus({
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
    this.tags = false,
    super.key,
  });
  final String title, message, action;
  final VoidCallback onAction;
  final bool tags;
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
                    color: CollectionStyle.raised(context),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size.square(28),
                      painter: _CollectionOutline(tags, c.onSurfaceVariant),
                    ),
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
                    style: CollectionStyle.button(context, size: 14),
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

class _CollectionOutline extends CustomPainter {
  const _CollectionOutline(this.tags, this.color);
  final bool tags;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.8;
    if (tags) {
      final shape = Path()
        ..moveTo(6, 4)
        ..quadraticBezierTo(6, 2, 8, 2)
        ..lineTo(13.2, 2)
        ..quadraticBezierTo(14.2, 2, 15, 2.8)
        ..lineTo(21.3, 9.1)
        ..quadraticBezierTo(22.7, 10.5, 21.3, 11.9)
        ..lineTo(15.9, 17.3)
        ..quadraticBezierTo(14.5, 18.7, 13.1, 17.3)
        ..lineTo(6.8, 11)
        ..quadraticBezierTo(6, 10.2, 6, 9.2)
        ..close()
        ..moveTo(2, 7)
        ..lineTo(2, 12)
        ..lineTo(11, 21)
        ..quadraticBezierTo(12.5, 22.5, 14, 21);
      canvas.drawPath(shape, stroke);
      canvas.drawCircle(const Offset(10, 6), 1.05, Paint()..color = color);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(12, 6)
          ..quadraticBezierTo(12, 3, 8, 3)
          ..lineTo(2, 3)
          ..lineTo(2, 18)
          ..lineTo(8, 18)
          ..quadraticBezierTo(12, 18, 12, 21)
          ..quadraticBezierTo(12, 18, 16, 18)
          ..lineTo(22, 18)
          ..lineTo(22, 3)
          ..lineTo(16, 3)
          ..quadraticBezierTo(12, 3, 12, 6)
          ..lineTo(12, 21),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_CollectionOutline oldDelegate) =>
      oldDelegate.color != color || oldDelegate.tags != tags;
}

import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../discover/presentation/ranking_colors.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_list_cover.dart';

class NovelRankingRow extends ConsumerWidget {
  const NovelRankingRow({
    required this.novel,
    required this.order,
    required this.hero,
    required this.large,
    this.weeklyPreview = false,
    super.key,
  });
  final Novel novel;
  final int order;
  final bool hero, large, weeklyPreview;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(novelGateProvider(novel)) != null) {
      return const SizedBox.shrink();
    }
    void open() {
      if (ref.read(novelGateProvider(novel)) == null) {
        context.push('/novels/${Uri.encodeComponent(novel.id)}');
      }
    }

    final l = context.l10n;
    final colors = rankingColors(context);
    final author = novel.author.name.isEmpty
        ? l.novelDetailPageChild
        : novel.author.name;
    final count = novel.bookmarkCount;
    final textLength = novel.textLength;

    String format(int value) =>
        (value < 10000
                ? NumberFormat.decimalPattern(l.localeName)
                : NumberFormat.compact(locale: l.localeName))
            .format(value);
    Widget stat({bool overlay = false}) {
      final icon = AppGlyphIcon(
        AppGlyph.heartOutline,
        size: 12,
        color: overlay ? Colors.white : colors.rankingMuted,
      );
      final value = count == null
          ? null
          : Text(
              format(count),
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                height: 1.4,
                fontFamily: 'Inter',
                color: overlay ? Colors.white : colors.onSurfaceVariant,
              ),
            );
      return Semantics(
        label: count == null
            ? l.novelRankUnknownCount
            : l.novelRankBookmarks(count.toString()),
        excludeSemantics: true,
        child: overlay
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  if (value != null) ...[const SizedBox(width: 4), value],
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  icon,
                  if (value != null) ...[const SizedBox(height: 3), value],
                ],
              ),
      );
    }

    final tag = novel.tags
        .where((item) => item.trim().isNotEmpty && item != l.rankingNovels)
        .firstOrNull;
    final metadata = [author, ?tag, l.rankingNovels].join(' · ');
    final details = weeklyPreview && tag != null
        ? tag
        : textLength == null
        ? null
        : l.novelRankLength(format(textLength));
    final displayOrder = order.toString().padLeft(2, '0');
    if (hero) {
      return InkWell(
        key: ValueKey('nr-hero-${novel.id}'),
        onTap: open,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF202631)),
              ),
              if (novel.cover != null)
                Positioned.fill(
                  child: AppImage(
                    uri: novel.cover,
                    minDecodeWidth: 540,
                    foreground: const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0x880B0C0E), Color(0xC00B0C0E)],
                          ),
                        ),
                      ),
                    ),
                    stateBuilder: (context, child, phase, retry) =>
                        switch (phase) {
                          AppImagePhase.ready => child,
                          AppImagePhase.failed ||
                          AppImagePhase.retrying => Align(
                            alignment: Alignment.topRight,
                            child: IconButton(
                              key: const ValueKey('nr-cover-retry'),
                              tooltip: l.retryImage,
                              onPressed: retry,
                              color: Colors.white,
                              icon: retry == null
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const AppGlyphIcon(
                                      AppGlyph.refresh,
                                      size: 18,
                                    ),
                            ),
                          ),
                          _ => const SizedBox.shrink(),
                        },
                  ),
                ),
              IgnorePointer(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 18, 17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          key: const ValueKey('nr-first-badge'),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 20,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.rankingAction,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            ref.watch(demoInteractionsProvider)
                                ? 'TOP $order'
                                : l.novelRankOrder(displayOrder),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9,
                              height: 14 / 9,
                              fontWeight: FontWeight.w600,
                              color: colors.onRankingAction,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          novel.title,
                          maxLines: large ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            height: 25 / 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                metadata,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.4,
                                  color: Color(0xB3FFFFFF),
                                ),
                              ),
                            ),
                            if (count != null) ...[
                              const SizedBox(width: 8),
                              stat(overlay: true),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final detailStyle = TextStyle(
      fontSize: 10,
      height: 1.4,
      color: colors.onSurfaceVariant,
    );
    return InkWell(
      key: ValueKey('nr-row-${novel.id}'),
      onTap: open,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: weeklyPreview ? 84 : 88),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: weeklyPreview ? 4 : 6),
          child: Row(
            children: [
              SizedBox(
                width: large
                    ? 56
                    : weeklyPreview
                    ? 28
                    : 36,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      displayOrder,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: weeklyPreview ? 16 : 18,
                        height: weeklyPreview ? 20 / 16 : 22 / 18,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        color: order <= 3
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  key: ValueKey('nr-cover-${novel.id}'),
                  width: 56,
                  height: 76,
                  child: NovelListCover(uri: novel.cover),
                ),
              ),
              SizedBox(width: weeklyPreview ? 10 : 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      novel.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 19 / 13,
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: detailStyle,
                    ),
                    if (details != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detailStyle.copyWith(
                          fontSize: 9,
                          height: 13 / 9,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: large ? 60 : 45,
                  minWidth: 24,
                ),
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: stat(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

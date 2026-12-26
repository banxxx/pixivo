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

class NovelRankingRow extends ConsumerWidget {
  const NovelRankingRow({
    required this.novel,
    required this.order,
    required this.hero,
    required this.large,
    super.key,
  });
  final Novel novel;
  final int order;
  final bool hero, large;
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
    Widget cover() => AppImage(uri: novel.cover);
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
    final displayOrder = order.toString().padLeft(2, '0');
    if (hero) {
      return InkWell(
        key: ValueKey('nr-hero-${novel.id}'),
        onTap: open,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              Positioned.fill(child: cover()),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0x330B0C0E), Color(0xD90B0C0E)],
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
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
                            fontWeight: const FontWeight(460),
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
                          fontWeight: FontWeight.w600,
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
        constraints: const BoxConstraints(minHeight: 88),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: large ? 56 : 36,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      displayOrder,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 18,
                        height: 22 / 18,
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
                  child: cover(),
                ),
              ),
              const SizedBox(width: 12),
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
                        fontWeight: const FontWeight(460),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: detailStyle,
                    ),
                    if (textLength != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        l.novelRankLength(format(textLength)),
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

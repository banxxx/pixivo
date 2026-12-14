import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_image.dart';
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
    final colors = Theme.of(context).colorScheme;
    final author = novel.author.name.isEmpty
        ? l.novelDetailPageChild
        : novel.author.name;
    final count = novel.bookmarkCount;
    final textLength = novel.textLength;
    Widget cover() => AppImage(uri: novel.cover);
    Widget stat({bool white = false}) => Semantics(
      label: count == null
          ? l.novelRankUnknownCount
          : l.novelRankBookmarks(count.toString()),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.favorite_border,
            size: 12,
            color: white ? Colors.white : colors.outline,
          ),
          if (count != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$count',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  color: white ? Colors.white : colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
    if (hero) {
      return InkWell(
        key: ValueKey('nr-hero-${novel.id}'),
        onTap: open,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: large ? 200 : 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                cover(),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xD90B0C0E), Color(0x330B0C0E)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F6BFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          ref.watch(demoInteractionsProvider)
                              ? 'TOP $order'
                              : l.novelRankOrder(
                                  order.toString().padLeft(2, '0'),
                                ),
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        novel.title,
                        maxLines: large ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              author,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xB3FFFFFF),
                              ),
                            ),
                          ),
                          if (count != null)
                            Row(
                              children: [
                                const Icon(
                                  Icons.favorite_border,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$count',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return InkWell(
      key: ValueKey('nr-row-${novel.id}'),
      onTap: open,
      child: SizedBox(
        height: large ? 180 : 88,
        child: Row(
          children: [
            SizedBox(
              width: large ? 56 : 36,
              child: Text(
                order.toString().padLeft(2, '0'),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: order <= 3 ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(width: 56, height: 76, child: cover()),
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
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (textLength != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      l.novelRankLength(textLength.toString()),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: large ? 52 : 40, child: stat()),
          ],
        ),
      ),
    );
  }
}

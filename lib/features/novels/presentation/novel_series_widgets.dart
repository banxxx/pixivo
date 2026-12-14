import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_widgets.dart';

class NovelSeriesHero extends StatelessWidget {
  const NovelSeriesHero({
    required this.series,
    required this.large,
    this.cover,
    super.key,
  });
  final NovelSeries series;
  final Uri? cover;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SizedBox(
      key: const ValueKey('ns-hero'),
      height: large ? 260 : 180,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFF343842),
            child: cover == null
                ? const SizedBox.shrink()
                : AppImage(uri: cover),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x22000000), Color(0xBB000000)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6C453),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l.novelSeriesHeading,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF17181A),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  series.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  series.count == null
                      ? l.novelSeriesMetadataUnavailable
                      : l.novelSeriesCount(series.count.toString()),
                  maxLines: 2,
                  style: const TextStyle(fontSize: 10, color: Colors.white),
                ),
                if (cover != null)
                  Text(
                    l.novelSeriesSourceCover,
                    style: const TextStyle(fontSize: 9, color: Colors.white70),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NovelSeriesStats extends StatelessWidget {
  final String? total, updated;
  final bool chapterSources;
  const NovelSeriesStats({
    this.total,
    this.updated,
    this.chapterSources = false,
    required this.series,
    required this.large,
    super.key,
  });
  final NovelSeries series;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SizedBox(
      key: const ValueKey('ns-stats'),
      height: large ? (updated == null ? 88 : 128) : 56,
      child: Row(
        children: [
          for (final item in [
            (series.count?.toString() ?? '—', l.novelSeriesChapters),
            (
              total ?? '—',
              chapterSources ? l.novelSeriesChapterSum : l.novelSeriesTotalText,
            ),
            (
              updated ?? '—',
              chapterSources
                  ? l.novelSeriesLatestPost
                  : l.novelSeriesLastUpdate,
            ),
          ])
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.$1,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: large && item.$1 == updated ? 10 : 14,
                      ),
                    ),
                  ),
                  Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class NovelSeriesChapterRow extends ConsumerWidget {
  const NovelSeriesChapterRow({
    required this.novel,
    required this.index,
    required this.large,
    required this.current,
    required this.completed,
    required this.onTap,
    super.key,
  });
  final Novel novel;
  final int index;
  final bool large, current, completed;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final blocked = ref.watch(novelGateProvider(novel)) != null;
    return Semantics(
      label: blocked ? l.novelSeriesChapterHidden : null,
      child: InkWell(
        key: ValueKey('ns-chapter-${novel.id}'),
        onTap: blocked ? null : onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: large ? 92 : 58),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  index.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: 12,
                    color: current ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      blocked ? l.novelSeriesChapterHidden : novel.title,
                      maxLines: large ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (!blocked && novel.textLength != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        l.novelRankLength(novel.textLength.toString()),
                        style: TextStyle(
                          fontSize: 9,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!blocked && (current || completed))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    current ? l.novelSeriesReading : l.novelSeriesRead,
                    style: TextStyle(fontSize: 9, color: colors.primary),
                  ),
                ),
              Icon(
                blocked ? Icons.lock_outline : Icons.chevron_right,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NovelSeriesStatus extends StatelessWidget {
  const NovelSeriesStatus({
    required this.title,
    required this.message,
    required this.onRetry,
    this.error,
    this.empty = false,
    super.key,
  });
  final String title, message;
  final Object? error;
  final VoidCallback onRetry;
  final bool empty;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                empty ? Icons.menu_book_outlined : Icons.cloud_off,
                size: 30,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  novelFailureLabel(error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: 220,
              child: FilledButton(
                key: const ValueKey('ns-retry'),
                onPressed: onRetry,
                child: Text(context.l10n.reload),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

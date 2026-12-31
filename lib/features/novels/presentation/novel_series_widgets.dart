import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/series_metadata.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import '../../../shared/widgets/reading_recovery.dart';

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
      height: large ? 304 : 180,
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
            padding: EdgeInsets.fromLTRB(16, 16, 16, large ? 16 : 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 64,
                    minHeight: 20,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6C453),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l.novelSeriesHeading,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 9,
                      height: 13 / 9,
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
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (series.count == null)
                      l.novelSeriesMetadataUnavailable
                    else
                      l.novelSeriesCount(series.count.toString()),
                    if (cover != null) l.novelSeriesSourceCover,
                  ].join(' · '),
                  maxLines: large ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    color: Color(0xCCFFFFFF),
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

class NovelSeriesStats extends StatelessWidget {
  final int? total;
  final String? updated;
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
    final sum = total;
    final sumLabel = chapterSources
        ? l.novelSeriesChapterSum
        : l.novelSeriesTotalText;
    return SizedBox(
      key: const ValueKey('ns-stats'),
      height: large ? (updated == null ? 88 : 128) : 56,
      child: Row(
        children: [
          for (final item in [
            (series.count?.toString() ?? '—', l.novelSeriesChapters),
            (
              sum == null
                  ? '—'
                  : sum < 10000
                  ? sum.toString()
                  : seriesCountLabel(context, sum),
              sumLabel,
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
                      semanticsLabel: item.$2 == sumLabel
                          ? sum?.toString()
                          : null,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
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
    final meta = [
      if (!blocked && novel.textLength != null)
        l.novelRankLength(seriesCountLabel(context, novel.textLength!)),
      if (!blocked && novel.createdAt != null)
        seriesDateLabel(context, novel.createdAt!),
    ];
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
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: large ? 48 : 24),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Text(
                    index.toString().padLeft(2, '0'),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: current && !blocked
                          ? AppActionColors.of(context).onSoft
                          : colors.onSurfaceVariant,
                    ),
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
                      style: TextStyle(
                        fontSize: 12,
                        height: 17 / 12,
                        fontWeight: current && !blocked
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        meta.join(' · '),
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
                  child: ReadingBadge(
                    current ? l.novelSeriesReading : l.novelSeriesRead,
                    pill: true,
                  ),
                ),
              AppGlyphIcon(
                blocked ? AppGlyph.lockOutline : AppGlyph.chevronRight,
                size: 14,
                color: colors.outline,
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
    this.issue,
    super.key,
  });
  final String title, message;
  final ReadingIssue? issue;
  final VoidCallback onRetry;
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
                color: CollectionStyle.raised(context),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppGlyphIcon(
                  issue?.glyph ?? AppGlyph.book,
                  size: issue == null ? 26 : 28,
                  color: colors.onSurfaceVariant,
                ),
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
            if (issue != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  issue!.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            if (issue == null || issue!.label != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: FilledButton(
                  key: const ValueKey('ns-retry'),
                  onPressed: issue == null ? onRetry : issue!.action,
                  style: issue != null && issue!.action == null
                      ? CollectionStyle.button(context, size: 14).copyWith(
                          foregroundColor: WidgetStatePropertyAll(
                            colors.onSurfaceVariant,
                          ),
                        )
                      : CollectionStyle.button(context, size: 14),
                  child: Text(
                    issue?.label ?? context.l10n.reload,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

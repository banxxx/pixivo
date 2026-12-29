import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../../novels/presentation/novel_browse_page.dart';
import '../../novels/presentation/novel_widgets.dart';
import '../../novels/presentation/novel_list_cover.dart';
import 'search_empty_state.dart';
import 'search_style.dart';
import 'search_result_chrome.dart';

class SearchNovelResults extends StatelessWidget {
  const SearchNovelResults({
    required this.query,
    required this.onSort,
    required this.onEditWord,
    required this.onReset,
    required this.onTag,
    this.onFilter,
    this.onClearWord,
    super.key,
  });
  final NovelQuery query;
  final ValueChanged<SearchSort> onSort;
  final ValueChanged<String> onTag;
  final VoidCallback onEditWord, onReset;
  final VoidCallback? onFilter, onClearWord;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => NovelFeedList(
      query: query,
      header: SearchResultMeta(
        label: context.l10n.searchNovelResultsFor(query.word),
        action: SearchSortButton(
          query: query,
          value: query.oldestFirst
              ? SearchSort.dateAscending
              : SearchSort.dateDescending,
          onChanged: onSort,
          novel: true,
        ),
      ),
      emptyBuilder: (hasMore) => ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 38 - (hasMore ? 48 : 0)).clamp(
            0.0,
            double.infinity,
          ),
        ),
        child: SearchEmptyState(
          title: context.l10n.searchNoNovels,
          body: context.l10n.novelDiscoveryEmptyHint,
          onTag: hasMore ? null : onTag,
          onEditWord: onEditWord,
          onFilter: onFilter,
          onClearWord: onClearWord,
          onReset:
              query.oldestFirst ||
                  query.target != NovelSearchTarget.partialMatchForTags
              ? onReset
              : null,
          partial: hasMore,
        ),
      ),
      itemBuilder: (_, novel) => SearchNovelRow(novel: novel),
    ),
  );
}

class SearchNovelRow extends ConsumerWidget {
  const SearchNovelRow({required this.novel, super.key})
    : showPublication = false;
  const SearchNovelRow.discovery({required this.novel, super.key})
    : showPublication = true;
  final bool showPublication;
  String? _posted(AppLocalizations l) {
    final date = novel.createdAt;
    if (date == null) return null;
    final age = DateTime.now().toUtc().difference(date);
    if (age.isNegative) return null;
    if (age.inDays > 0) return l.latestDaysAgo(age.inDays);
    if (age.inHours > 0) return l.latestHoursAgo(age.inHours);
    return l.latestJustNow;
  }

  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final gate = ref.watch(novelGateProvider(novel));
    final provider = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: novel.id,
    ));
    final action = ref.watch(provider);
    final saved = action.value ?? novel.isBookmarked;
    final large = MediaQuery.textScalerOf(context).scale(13) > 19;
    String formatCount(int value) =>
        (value < 10000
                ? NumberFormat.decimalPattern(l.localeName)
                : NumberFormat.compact(locale: l.localeName))
            .format(value);
    Widget detail() => InkWell(
      key: ValueKey('novel-${novel.id}'),
      onTap: () => context.push('/novels/${Uri.encodeComponent(novel.id)}'),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              key: ValueKey('search-novel-cover-${novel.id}'),
              width: 56,
              height: 76,
              child: NovelListCover(uri: gate == null ? novel.cover : null),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gate == null ? novel.title : l.novelWidgetsTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  gate == null
                      ? (novel.author.name.isEmpty
                            ? l.unknownArtist
                            : novel.author.name)
                      : l.novelWidgetsSubtitle2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (gate == null) ...[
                  if (novel.tags.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        for (final tag in novel.tags.take(2))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                height: 13 / 9,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    [
                      novel.textLength == null
                          ? l.novelDetailPageChildren
                          : l.novelDetailPageChildren2(
                              formatCount(novel.textLength!),
                            ),
                      if ((showPublication ? _posted(l) : null)
                          case final String value)
                        value,
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 9,
                      height: 13 / 9,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    final bookmark = gate != null
        ? const SizedBox.shrink()
        : SizedBox(
            width: large ? null : 48,
            child: Tooltip(
              message: action.uncertain || action.failure != null
                  ? l.novelDetailPageChild3
                  : saved == true
                  ? l.removeBookmark
                  : l.bookmark,
              child: Semantics(
                button: true,
                toggled: saved == true,
                value: showPublication && novel.bookmarkCount != null
                    ? l.novelRankBookmarks(novel.bookmarkCount.toString())
                    : null,
                child: InkWell(
                  key: ValueKey('search-novel-bookmark-${novel.id}'),
                  onTap: action.busy
                      ? null
                      : () async {
                          if (action.uncertain || action.failure != null) {
                            await ref.read(provider.notifier).verify();
                          } else {
                            await toggleNovelBookmark(context, ref, novel);
                          }
                        },
                  onLongPress: action.busy || action.uncertain
                      ? null
                      : () => editNovelBookmark(context, ref, novel),
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (action.busy)
                          const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          AppGlyphIcon(
                            action.uncertain || action.failure != null
                                ? AppGlyph.refresh
                                : saved == true
                                ? AppGlyph.heartFilled
                                : AppGlyph.heartOutline,
                            size: 12,
                            color: saved == true
                                ? colors.primary
                                : searchMuted(colors),
                          ),
                        if (!showPublication &&
                            novel.bookmarkCount != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            formatCount(novel.bookmarkCount!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Container(
            key: ValueKey('search-novel-row-${novel.id}'),
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (large) ...[
                  detail(),
                  Align(alignment: Alignment.centerRight, child: bookmark),
                ] else
                  Row(
                    children: [
                      Expanded(child: detail()),
                      const SizedBox(width: 4),
                      bookmark,
                    ],
                  ),
                if (action.failure != null && gate == null)
                  Text(
                    novelFailureLabel(action.failure),
                    style: TextStyle(fontSize: 10, color: colors.error),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
        ],
      ),
    );
  }
}

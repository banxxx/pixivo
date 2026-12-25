import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../artworks/presentation/widgets/artwork_snapshot_notice.dart';
import '../../discover/application/discovery_providers.dart';
import '../../history/application/history_controller.dart';
import '../../history/domain/history_entry.dart';

class SearchLanding extends ConsumerWidget {
  const SearchLanding({
    required this.onHistory,
    required this.onTag,
    this.novels = false,
    super.key,
  });
  final ValueChanged<SearchHistoryEntry> onHistory;
  final ValueChanged<String> onTag;
  final bool novels;
  Future<void> clear(BuildContext context, WidgetRef ref) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(historyRepositoryProvider);
    final yes = await showAppConfirmation(
      context: context,
      title: context.l10n.historySettingsPageTitle8,
      message: context.l10n.historySettingsPageMessage2,
      confirmLabel: context.l10n.historySettingsPageChild,
      cancelLabel: context.l10n.cancel,
    );
    if (context.mounted &&
        yes &&
        scope == ref.read(artworkAccountScopeProvider) &&
        identical(repository, ref.read(historyRepositoryProvider))) {
      await ref.read(historyControllerProvider.notifier).clearSearches();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final history = ref.watch(historyControllerProvider),
        controller = ref.read(historyControllerProvider.notifier);
    final tags = novels ? null : ref.watch(trendingTagsProvider);
    final query = FeedQuery.ranking();
    final popular = novels ? null : ref.watch(artworkFeedProvider(query));
    final busy = history.isLoading || history.isSaving;
    Widget heading(String key, String text, Widget action) => SizedBox(
      key: ValueKey(key),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 19 / 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          action,
        ],
      ),
    );
    return ListView(
      key: const PageStorageKey('search-history-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        heading(
          'search-recent-header',
          l.searchRecent,
          IconButton(
            key: const ValueKey('search-clear-history'),
            tooltip: l.accountSwitcherChild6,
            onPressed: busy || history.searches.isEmpty
                ? null
                : () => clear(context, ref),
            icon: const AppGlyphIcon(AppGlyph.trashOutline, size: 16),
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (history.error != null)
          Row(
            children: [
              Expanded(child: Text(l.searchPageTitle3)),
              TextButton(
                onPressed: busy ? null : controller.reload,
                child: Text(l.reload),
              ),
            ],
          ),
        if (!history.preferences.searchEnabled)
          Text(
            l.searchPageChild5,
            style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
          ),
        if (history.searches.isEmpty && !busy)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l.searchHistoryEmpty,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final entry in history.searches)
              Container(
                key: ValueKey(('search-history', entry.kind, entry.word)),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => onHistory(entry),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: Theme.of(context).textTheme.labelSmall!
                            .copyWith(fontSize: 11),
                      ).withoutPressOverlay(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width - 120,
                        ),
                        child: Text(
                          entry.word,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l.searchPageTooltip3(entry.word),
                      onPressed: busy
                          ? null
                          : () => controller.removeSearch(entry),
                      icon: const AppGlyphIcon(AppGlyph.close, size: 12),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (novels)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.novelDiscoverySearchHint),
          )
        else ...[
          const SizedBox(height: 12),
          heading(
            'search-trending-header',
            l.searchTrending,
            TextButton(
              key: const ValueKey('search-refresh-tags'),
              onPressed: () => ref.invalidate(trendingTagsProvider),
              child: Text(l.refresh, style: const TextStyle(fontSize: 11)),
            ),
          ),
          tags!.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, s) => Row(
              children: [
                Expanded(child: Text(l.searchFailedTags)),
                TextButton(
                  onPressed: () => ref.invalidate(trendingTagsProvider),
                  child: Text(l.retry),
                ),
              ],
            ),
            data: (items) => items.isEmpty
                ? Text(l.searchTrendingEmpty)
                : Column(
                    children: [
                      for (var i = 0; i < items.take(6).length; i++)
                        InkWell(
                          key: ValueKey('search-trend-${items[i].name}'),
                          onTap: () => onTag(items[i].name),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width:
                                      (MediaQuery.textScalerOf(context)
                                                  .scale(12) *
                                              2)
                                          .clamp(24.0, 48.0),
                                  child: Text(
                                    '${i + 1}'.padLeft(2, '0'),
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'Inter',
                                      color: i < 3
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    '# ${items[i].name}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                if (items[i].artwork case final art?)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: SizedBox(
                                      key: ValueKey(
                                        'search-trend-thumb-${items[i].name}',
                                      ),
                                      width: 28,
                                      height: 28,
                                      child: ArtworkImage(
                                        artwork: art,
                                        compactPlaceholder: true,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                const AppGlyphIcon(
                                  AppGlyph.chevronRight,
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          heading(
            'search-popular-header',
            l.searchPopular,
            TextButton(
              key: const ValueKey('search-all-popular'),
              onPressed: () => context.push('/rankings'),
              child: Text(
                l.searchAllArtists,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
          if (popular!.isInitialLoading) const LinearProgressIndicator(),
          if (popular.initialError != null)
            Row(
              children: [
                Expanded(child: Text(l.searchFailedPopular)),
                TextButton(
                  onPressed: ref
                      .read(artworkFeedProvider(query).notifier)
                      .refresh,
                  child: Text(l.retry),
                ),
              ],
            ),
          if (popular.hasLoaded && popular.items.isEmpty)
            Text(l.searchPopularEmpty),
          if (popular.snapshotSavedAt case final savedAt?)
            ArtworkSnapshotNotice(
              savedAt: savedAt,
              onRefresh: ref.read(artworkFeedProvider(query).notifier).refresh,
            ),
          if (popular.items.isNotEmpty)
            LayoutBuilder(
              builder: (context, c) {
                final width = (c.maxWidth - 22) / 3;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, art) in popular.items.take(3).indexed)
                        Padding(
                          padding: EdgeInsets.only(right: index == 2 ? 0 : 11),
                          child: SizedBox(
                            width: width < 112 ? 112 : width,
                            child: InkWell(
                              key: ValueKey('search-popular-${art.id}'),
                              onTap: () => context.push(
                                '/artworks/${Uri.encodeComponent(art.id)}',
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      key: ValueKey(
                                        'search-popular-cover-${art.id}',
                                      ),
                                      height: 80,
                                      width: double.infinity,
                                      child: ArtworkImage(
                                        artwork: art,
                                        compactPlaceholder: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    art.title.isEmpty
                                        ? l.untitledArtwork
                                        : art.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      height: 14 / 11,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    art.artist.name.isEmpty
                                        ? l.unknownArtist
                                        : art.artist.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9,
                                      height: 13 / 9,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ],
    );
  }
}

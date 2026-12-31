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
import '../../../shared/widgets/page_header.dart';
import 'search_failure.dart';
import 'search_style.dart';

class SearchLanding extends ConsumerStatefulWidget {
  const SearchLanding({
    required this.onHistory,
    required this.onTag,
    this.novels = false,
    super.key,
  });
  final ValueChanged<SearchHistoryEntry> onHistory;
  final ValueChanged<String> onTag;
  final bool novels;

  @override
  ConsumerState<SearchLanding> createState() => _SearchLandingState();
}

class _SearchLandingState extends ConsumerState<SearchLanding> {
  static const _tagCount = 6;
  int _tagOffset = 0;

  Future<void> clear() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(historyRepositoryProvider);
    final yes = await showAppConfirmation(
      context: context,
      title: context.l10n.historySettingsPageTitle8,
      message: context.l10n.historySettingsPageMessage2,
      confirmLabel: context.l10n.historySettingsPageChild,
      cancelLabel: context.l10n.cancel,
    );
    if (mounted &&
        yes &&
        scope == ref.read(artworkAccountScopeProvider) &&
        identical(repository, ref.read(historyRepositoryProvider))) {
      await ref.read(historyControllerProvider.notifier).clearSearches();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    ref.listen(artworkAccountScopeProvider, (_, _) => _tagOffset = 0);
    final history = ref.watch(historyControllerProvider),
        controller = ref.read(historyControllerProvider.notifier);
    final tags = widget.novels ? null : ref.watch(trendingTagsProvider);
    final tagLength = tags?.asData?.value.length ?? 0;
    final hideRotation =
        tags != null && tags.hasError && searchRetryBlocked(ref, tags.error);
    final firstTag = _tagOffset < tagLength ? _tagOffset : 0;
    void nextTags() {
      if (firstTag + _tagCount < tagLength) {
        setState(() => _tagOffset = firstTag + _tagCount);
      } else {
        setState(() => _tagOffset = 0);
        ref.invalidate(trendingTagsProvider);
      }
    }

    final query = FeedQuery.ranking();
    final popular = widget.novels
        ? null
        : ref.watch(artworkFeedProvider(query));
    final busy = history.isLoading || history.isSaving;
    final recordingAllowed = ref.watch(historyRecordingAllowedProvider);
    final paused = !recordingAllowed || !history.preferences.searchEnabled;
    final standard = MediaQuery.textScalerOf(context).scale(14) <= 16;
    // The eight-pixel gap belongs to the hit area, including on short labels.
    final historyStyle = TextButton.styleFrom(
      foregroundColor: colors.onSurfaceVariant,
      alignment: standard ? Alignment.topLeft : Alignment.centerLeft,
      minimumSize: const Size(48, 48),
      maximumSize: Size(MediaQuery.sizeOf(context).width - 32, double.infinity),
      padding: const EdgeInsets.fromLTRB(0, 6, 8, 6),
      textStyle: Theme.of(context).textTheme.labelSmall!
          .copyWith(fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w400),
    ).withoutPressOverlay();

    Widget heading(String key, String text, Widget? action) => Align(
      heightFactor: standard ? 38 / 48 : 1,
      child: SizedBox(
        key: ValueKey(key),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            action ?? const SizedBox(height: 48),
          ],
        ),
      ),
    );
    return ListView(
      key: const PageStorageKey('search-history-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 7, 16, 24),
      children: [
        heading(
          'search-recent-header',
          l.searchRecent,
          history.searches.isEmpty
              ? null
              : IconButton(
                  key: const ValueKey('search-clear-history'),
                  tooltip: l.accountSwitcherChild6,
                  onPressed: busy ? null : clear,
                  padding: const EdgeInsetsDirectional.only(start: 32),
                  icon: AppGlyphIcon(
                    AppGlyph.trashOutline,
                    size: 16,
                    color: searchMuted(colors),
                  ),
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
          )
        else if (!busy && (paused || history.searches.isEmpty))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              paused ? l.searchPageChild5 : l.searchHistoryEmpty,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in history.searches)
                Semantics(
                  key: ValueKey(('search-history', entry.kind, entry.word)),
                  onLongPressHint: busy
                      ? null
                      : l.searchPageTooltip3(entry.word),
                  child: TextButton(
                    onPressed: () => widget.onHistory(entry),
                    onLongPress: busy
                        ? null
                        : () => controller.removeSearch(entry),
                    style: historyStyle,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 3, 10, 5),
                        child: Text(
                          entry.word,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.novels)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.novelDiscoverySearchHint),
          )
        else ...[
          heading(
            'search-trending-header',
            l.searchTrending,
            hideRotation
                ? null
                : TextButton(
                    key: const ValueKey('search-refresh-tags'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.zero,
                      foregroundColor: colors.primary,
                    ),
                    onPressed: tags!.isLoading ? null : nextTags,
                    child: Text(
                      l.searchNextTags,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        height: 16 / 11,
                      ),
                    ),
                  ),
          ),
          tags.when(
            loading: () => const LinearProgressIndicator(),
            skipLoadingOnRefresh: false,
            error: (e, _) => SearchFailure(
              error: e,
              title: l.searchFailedTags,
              placement: MessagePlacement.footer,
              onRetry: () => ref.invalidate(trendingTagsProvider),
            ),
            data: (items) => items.isEmpty
                ? Text(l.searchTrendingEmpty)
                : Column(
                    children: [
                      const SizedBox(height: 3),
                      for (final (i, tag)
                          in items
                              .skip(firstTag)
                              .followedBy(items.take(firstTag))
                              .take(_tagCount)
                              .indexed)
                        Align(
                          heightFactor:
                              MediaQuery.textScalerOf(context).scale(13) <= 16
                              ? 44 / 48
                              : 1,
                          child: InkWell(
                            key: ValueKey('search-trend-${tag.name}'),
                            onTap: () => widget.onTag(tag.name),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Text(
                                      '${i + 1}'.padLeft(2, '0'),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 15 / 12,
                                        fontWeight: FontWeight.w600,
                                        fontFamily: 'Inter',
                                        color: i < 3
                                            ? colors.primary
                                            : colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '# ${tag.name}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 19 / 13,
                                      ),
                                    ),
                                  ),
                                  if (tag.artwork case final art?)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: SizedBox(
                                        key: ValueKey(
                                          'search-trend-thumb-${tag.name}',
                                        ),
                                        width: 28,
                                        height: 28,
                                        child: ArtworkImage(
                                          artwork: art,
                                          minDecodeWidth: 84,
                                          compactPlaceholder: true,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 12),
                                  AppGlyphIcon(
                                    color: searchMuted(colors),
                                    AppGlyph.chevronRight,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          heading(
            'search-popular-header',
            l.searchPopular,
            TextButton(
              key: const ValueKey('search-all-popular'),
              style: TextButton.styleFrom(
                alignment: Alignment.centerRight,
                padding: EdgeInsets.zero,
                foregroundColor: colors.primary,
              ),
              onPressed: () => context.push('/rankings'),
              child: Text(
                l.searchAllArtists,
                style: const TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          if (popular!.isInitialLoading || popular.isRefreshing)
            const LinearProgressIndicator()
          else if ((popular.initialError ?? popular.refreshError)
              case final error?)
            SearchFailure(
              error: error,
              title: l.searchFailedPopular,
              placement: MessagePlacement.footer,
              onRetry: ref.read(artworkFeedProvider(query).notifier).refresh,
            )
          else if (popular.hasLoaded && popular.items.isEmpty)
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
                                  Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: SizedBox(
                                          key: ValueKey(
                                            'search-popular-cover-${art.id}',
                                          ),
                                          height: 80,
                                          width: double.infinity,
                                          child: ArtworkImage(
                                            artwork: art,
                                            minDecodeWidth: 224,
                                            compactPlaceholder: true,
                                          ),
                                        ),
                                      ),

                                      if ((art.pageCount ?? 1) > 1)
                                        Positioned(
                                          right: 4,
                                          top: 6,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 16,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0x3D000000),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const AppGlyphIcon(
                                                  AppGlyph.copy,
                                                  size: 9,
                                                  color: Colors.white,
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  art.pageCount.toString(),
                                                  style: const TextStyle(
                                                    fontSize: 9,
                                                    height: 11 / 9,
                                                    fontFamily: 'Inter',
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    art.title.isEmpty
                                        ? l.untitledArtwork
                                        : art.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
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

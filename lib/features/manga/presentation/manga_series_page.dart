import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../artists/presentation/artist_browse_chrome.dart';
import '../application/manga_providers.dart';
import '../domain/manga_repository.dart';
import 'manga_labels.dart';
import 'manga_series_watch.dart';
export 'manga_series_detail_page.dart';
export 'manga_series_watch.dart';

class ArtistMangaSeriesPage extends ConsumerWidget {
  const ArtistMangaSeriesPage({required this.artistId, super.key});
  final String artistId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(artistMangaSeriesProvider(artistId));
    final controller = ref.read(artistMangaSeriesProvider(artistId).notifier);
    return ArtistBrowseTheme(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ArtistBrowseHeader(title: context.l10n.artistPageTooltip),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      if (state.isInitialLoading || state.isRefreshing)
                        const Center(child: CircularProgressIndicator()),
                      for (final series in state.items)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          leading: const AppGlyphIcon(
                            AppGlyph.layersOutline,
                            size: 20,
                          ),
                          titleTextStyle: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                          subtitleTextStyle: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                fontSize: 11,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                          title: Text(
                            series.title.isEmpty
                                ? context.l10n.mangaSeriesPageTitle
                                : series.title,
                          ),
                          subtitle: series.workCount == null
                              ? null
                              : Text(
                                  context.l10n.mangaSeriesPageSubtitle(
                                    (series.workCount).toString(),
                                  ),
                                ),
                          trailing: const AppGlyphIcon(
                            AppGlyph.chevronRight,
                            size: 14,
                          ),
                          onTap: () => context.push(
                            '/manga/series/${Uri.encodeComponent(series.id)}',
                          ),
                        ),
                      if (state.hasLoaded && state.items.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            context.l10n.mangaSeriesPageChild,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (state.initialError != null ||
                          state.refreshError != null ||
                          state.loadMoreError != null)
                        Text(
                          mangaFailureLabel(
                            state.initialError ??
                                state.refreshError ??
                                state.loadMoreError,
                          ),
                        ),
                      if (state.initialError != null ||
                          state.refreshError != null)
                        TextButton(
                          onPressed: controller.refresh,
                          child: Text(context.l10n.mangaSeriesPageChild2),
                        ),
                      if (state.nextCursor != null)
                        TextButton(
                          onPressed: state.canLoadMore
                              ? controller.loadMore
                              : null,
                          child: Text(
                            state.isLoadingMore
                                ? context.l10n.mangaSeriesPageChild3
                                : context.l10n.mangaSeriesPageChild4,
                          ),
                        ),
                      if (state.cursorLoopDetected)
                        TextButton(
                          onPressed: controller.refresh,
                          child: Text(context.l10n.mangaSeriesPageChild5),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Only known neighboring chapter records can be used for navigation.
class MangaChapterNavigation extends ConsumerWidget {
  const MangaChapterNavigation({
    required this.artworkId,
    required this.seriesId,
    this.beforeNavigate,
    super.key,
  });
  final String artworkId;
  final String seriesId;
  final VoidCallback? beforeNavigate;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mangaSeriesProvider(seriesId));
    final controller = ref.read(mangaSeriesProvider(seriesId).notifier);
    final index = state.chapters.indexWhere(
      (chapter) => chapter.id == artworkId,
    );
    final MangaChapter? previous =
        index >= 0 && index + 1 < state.chapters.length
        ? state.chapters[index + 1]
        : null;
    final MangaChapter? next = index > 0 ? state.chapters[index - 1] : null;
    void open(MangaChapter chapter) {
      beforeNavigate?.call();
      context.pushReplacement(
        '/artworks/${Uri.encodeComponent(chapter.id)}/read',
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          children: [
            OutlinedButton(
              onPressed: previous?.available == true
                  ? () => open(previous!)
                  : null,
              child: Text(context.l10n.mangaSeriesPageChild17),
            ),
            FilledButton(
              onPressed: next?.available == true ? () => open(next!) : null,
              child: Text(context.l10n.mangaSeriesPageChild18),
            ),
          ],
        ),
        if (previous != null && !previous.available ||
            next != null && !next.available)
          Text(context.l10n.mangaSeriesPageChildren4),
        if (index == 0 && !state.isLoading)
          Text(context.l10n.mangaSeriesPageChildren5),
        if (index >= 0 &&
            previous == null &&
            state.nextCursor == null &&
            !state.isLoading)
          Text(context.l10n.mangaSeriesPageChildren6),
        if (state.isLoading || state.isAppending)
          const Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(),
          ),
        if (state.nextCursor != null && (index < 0 || previous == null))
          TextButton(
            onPressed: state.isAppending ? null : controller.loadMore,
            child: Text(context.l10n.mangaSeriesPageChild19),
          ),
        if (index < 0 &&
            !state.isLoading &&
            state.nextCursor == null &&
            state.failure == null)
          Text(context.l10n.mangaSeriesPageChildren7),
        if (state.failure != null)
          TextButton(
            onPressed: state.nextCursor == null
                ? controller.refresh
                : controller.loadMore,
            child: Text(
              context.l10n.mangaSeriesPageChild20(
                (mangaFailureLabel(state.failure)).toString(),
              ),
            ),
          ),
        if (state.series != null) MangaWatchButton(seriesId: seriesId),
        TextButton(
          onPressed: () {
            beforeNavigate?.call();
            context.push('/manga/series/${Uri.encodeComponent(seriesId)}');
          },
          child: Text(context.l10n.mangaSeriesPageChild21),
        ),
      ],
    );
  }
}

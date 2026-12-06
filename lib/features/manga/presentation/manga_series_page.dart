import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../auth/application/auth_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_reading_providers.dart';
import '../domain/manga_repository.dart';
import 'manga_labels.dart';

class ArtistMangaSeriesPage extends ConsumerWidget {
  const ArtistMangaSeriesPage({required this.artistId, super.key});
  final String artistId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(artistMangaSeriesProvider(artistId));
    final controller = ref.read(artistMangaSeriesProvider(artistId).notifier);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.artistPageTooltip)),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.isInitialLoading || state.isRefreshing)
              const Center(child: CircularProgressIndicator()),
            for (final series in state.items)
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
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
                trailing: const Icon(Icons.chevron_right),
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
            if (state.initialError != null || state.refreshError != null)
              TextButton(
                onPressed: controller.refresh,
                child: Text(context.l10n.mangaSeriesPageChild2),
              ),
            if (state.nextCursor != null)
              TextButton(
                onPressed: state.canLoadMore ? controller.loadMore : null,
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
    );
  }
}

class MangaSeriesPage extends ConsumerStatefulWidget {
  const MangaSeriesPage({required this.seriesId, super.key});
  final String seriesId;
  @override
  ConsumerState<MangaSeriesPage> createState() => _MangaSeriesPageState();
}

class _MangaSeriesPageState extends ConsumerState<MangaSeriesPage> {
  bool _oldestFirst = false;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mangaSeriesProvider(widget.seriesId));
    final controller = ref.read(mangaSeriesProvider(widget.seriesId).notifier);
    final progress = ref
        .watch(mangaReadingProvider)
        .library
        ?.forSeries(widget.seriesId);
    final chapters = _oldestFirst
        ? state.chapters.reversed.toList()
        : state.chapters;
    final series = state.series;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.mangaSeriesPageTitle),
        actions: [
          IconButton(
            tooltip: context.l10n.mangaSeriesPageTooltip,
            onPressed: state.isLoading ? null : controller.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (series != null) ...[
              Text(
                series.title.isEmpty
                    ? context.l10n.mangaSeriesPageTitle
                    : series.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (series.artist.id != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(
                    series.artist.name.isEmpty
                        ? context.l10n.mangaSeriesPageTitle2
                        : series.artist.name,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    '/artists/${Uri.encodeComponent(series.artist.id!)}',
                  ),
                ),
              if (series.workCount != null)
                Text(
                  context.l10n.mangaSeriesPageSubtitle(
                    (series.workCount).toString(),
                  ),
                ),
              if (series.caption.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(series.caption),
                ),
              MangaWatchButton(seriesId: widget.seriesId),
              if (progress != null)
                FilledButton.icon(
                  onPressed: () => context.push(
                    '/artworks/${Uri.encodeComponent(progress.artwork.id)}/read',
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    context.l10n.mangaSeriesPageLabel(
                      (progress.pageIndex + 1).toString(),
                    ),
                  ),
                ),
              if (series.firstArtworkId != null)
                TextButton(
                  onPressed: () => context.push(
                    '/artworks/${Uri.encodeComponent(series.firstArtworkId!)}/read?page=0',
                  ),
                  child: Text(context.l10n.mangaSeriesPageChild6),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.mangaSeriesPageChild7,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _oldestFirst = !_oldestFirst),
                    child: Text(
                      _oldestFirst
                          ? context.l10n.mangaSeriesPageChild8
                          : context.l10n.mangaSeriesPageChild9,
                    ),
                  ),
                ],
              ),
            ],
            if (state.isLoading)
              const Center(child: CircularProgressIndicator()),
            if (!state.isLoading &&
                state.chapters.isEmpty &&
                state.failure == null)
              Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  context.l10n.mangaSeriesPageChild10,
                  textAlign: TextAlign.center,
                ),
              ),
            for (final chapter in chapters)
              ListTile(
                key: ValueKey('manga-chapter-${chapter.id}'),
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                leading: SizedBox(
                  width: 48,
                  height: 64,
                  child: chapter.artwork == null
                      ? const Icon(Icons.hide_image_outlined)
                      : ArtworkImage(artwork: chapter.artwork!),
                ),
                title: Text(
                  chapter.title.isEmpty
                      ? context.l10n.mangaSeriesPageTitle3(
                          (chapter.id).toString(),
                        )
                      : chapter.title,
                ),
                subtitle: Text(
                  chapter.available
                      ? chapter.artwork!.pageCount == null
                            ? context.l10n.mangaSeriesPageSubtitle2
                            : context.l10n.mangaSeriesPageSubtitle3(
                                (chapter.artwork!.pageCount).toString(),
                              )
                      : context.l10n.mangaSeriesPageSubtitle4,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: chapter.available
                    ? () => context.push(
                        '/artworks/${Uri.encodeComponent(chapter.id)}/read',
                      )
                    : null,
              ),
            if (state.failure != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(mangaFailureLabel(state.failure)),
              ),
            if (state.failure != null || state.nextCursor != null)
              TextButton(
                onPressed: state.isAppending || state.isLoading
                    ? null
                    : state.series == null
                    ? controller.refresh
                    : state.nextCursor != null
                    ? controller.loadMore
                    : controller.refresh,
                child: Text(
                  state.isAppending
                      ? context.l10n.mangaSeriesPageChild11
                      : state.failure != null
                      ? context.l10n.mangaSeriesPageChild12
                      : context.l10n.mangaSeriesPageChild13,
                ),
              ),
            if (state.cursorLoop) Text(context.l10n.mangaSeriesPageChildren),
            if (state.nextCursor != null)
              Text(
                context.l10n.mangaSeriesPageChildren2,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class MangaWatchButton extends ConsumerWidget {
  const MangaWatchButton({required this.seriesId, super.key});
  final String seriesId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserIdProvider);
    if (user == null) {
      return TextButton(
        onPressed: () => context.push('/settings/account'),
        child: Text(context.l10n.mangaSeriesPageChild14),
      );
    }
    final state = ref.watch(mangaWatchProvider(seriesId));
    final controller = ref.read(mangaWatchProvider(seriesId).notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          key: ValueKey('manga-watch-$seriesId'),
          onPressed: state.isBusy
              ? null
              : state.needsVerification || state.watching == null
              ? controller.verify
              : () async {
                  if (state.watching == true) {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(context.l10n.mangaSeriesPageTitle4),
                        content: Text(context.l10n.mangaSeriesPageContent),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(context.l10n.mangaSeriesPageChild15),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(context.l10n.mangaSeriesPageChild16),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                  }
                  await controller.setWatching(state.watching != true);
                },
          icon: Icon(
            state.watching == true
                ? Icons.bookmark
                : Icons.bookmark_add_outlined,
          ),
          label: Text(
            state.isBusy
                ? context.l10n.mangaSeriesPageLabel2
                : state.needsVerification
                ? context.l10n.mangaSeriesPageLabel3
                : state.watching == null
                ? context.l10n.mangaSeriesPageLabel4
                : state.watching!
                ? context.l10n.mangaSeriesPageLabel5
                : context.l10n.mangaSeriesPageLabel6,
          ),
        ),
        if (state.needsVerification)
          Text(context.l10n.mangaSeriesPageChildren3),
        if (state.failure != null) Text(mangaFailureLabel(state.failure)),
      ],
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

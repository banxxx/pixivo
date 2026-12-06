import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/app_data_mode.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../auth/application/auth_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_reading_providers.dart';
import 'manga_labels.dart';
import '../../novels/presentation/novel_shelf_section.dart';

class MangaShelfPage extends ConsumerStatefulWidget {
  const MangaShelfPage({this.initialNovels = false, super.key});
  final bool initialNovels;
  @override
  ConsumerState<MangaShelfPage> createState() => _MangaShelfPageState();
}

class _MangaShelfPageState extends ConsumerState<MangaShelfPage> {
  bool _updatesOnly = false;
  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(mangaReadingProvider);
    final watchlist = ref.watch(mangaWatchlistProvider);
    final controller = ref.read(mangaWatchlistProvider.notifier);
    final user = ref.watch(currentUserIdProvider);
    final entries = watchlist.items.where((entry) {
      if (!_updatesOnly) return true;
      final progress = reading.library?.forSeries(entry.id);
      return entry.latestArtworkId != null &&
          progress != null &&
          (entry.latestArtworkId != progress.artwork.id || !progress.completed);
    }).toList();
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialNovels ? 2 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.mangaShelfPageTitle),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: context.l10n.mangaShelfPageText),
              Tab(text: context.l10n.mangaShelfPageText2),
              Tab(text: context.l10n.mangaShelfPageText3),
              Tab(text: context.l10n.mangaShelfPageText4),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(context.l10n.mangaShelfPageChildren),
                if (ref.watch(appDataModeProvider) == AppDataMode.demo)
                  TextButton(
                    onPressed: () => context.push('/manga/series/demo-manga'),
                    child: Text(context.l10n.mangaShelfPageChild),
                  ),
                if (reading.isLoading)
                  const Center(child: CircularProgressIndicator()),
                if (reading.failure != null)
                  TextButton(
                    onPressed: reading.library == null
                        ? () => ref.invalidate(mangaReadingProvider)
                        : () async {
                            final controller = ref.read(
                              mangaReadingProvider.notifier,
                            );
                            for (final entry in reading.library!.entries.where(
                              (entry) =>
                                  reading.unsavedIds.contains(entry.artwork.id),
                            )) {
                              await controller.record(entry);
                            }
                          },
                    child: Text(
                      '${mangaFailureLabel(reading.failure)} · ${reading.library == null ? context.l10n.reload : context.l10n.accountPageRetryLabel}',
                    ),
                  ),
                if (reading.library != null && reading.library!.entries.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      context.l10n.mangaShelfPageChild2,
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final entry in reading.library?.entries ?? [])
                  ListTile(
                    key: ValueKey('manga-continue-${entry.artwork.id}'),
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    leading: SizedBox(
                      width: 48,
                      height: 64,
                      child: ArtworkImage(artwork: entry.artwork),
                    ),
                    title: Text(entry.artwork.title),
                    subtitle: Text(
                      context.l10n.mangaShelfPageSubtitle3(
                        (entry.completed
                                ? context.l10n.mangaShelfPageSubtitle
                                : '')
                            .toString(),
                        (entry.pageIndex + 1).toString(),
                        (entry.pageCount == null ? '' : ' / ${entry.pageCount}')
                            .toString(),
                        (reading.unsavedIds.contains(entry.artwork.id)
                                ? context.l10n.mangaShelfPageSubtitle2
                                : '')
                            .toString(),
                      ),
                    ),
                    onTap: () => context.push(
                      '/artworks/${Uri.encodeComponent(entry.artwork.id)}/read',
                    ),
                    trailing: IconButton(
                      tooltip: context.l10n.mangaShelfPageTooltip,
                      onPressed: () => ref
                          .read(mangaReadingProvider.notifier)
                          .remove(entry.artwork.id),
                      icon: const Icon(Icons.close),
                    ),
                  ),
              ],
            ),
            RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(context.l10n.mangaShelfPageChildren2),
                  if (user == null)
                    TextButton(
                      onPressed: () => context.push('/settings/account'),
                      child: Text(context.l10n.mangaShelfPageChild3),
                    ),
                  if (user != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilterChip(
                        label: Text(context.l10n.mangaShelfPageLabel),
                        selected: _updatesOnly,
                        onSelected: (value) =>
                            setState(() => _updatesOnly = value),
                      ),
                    ),
                  if (watchlist.isInitialLoading || watchlist.isRefreshing)
                    const Center(child: CircularProgressIndicator()),
                  if (watchlist.hasLoaded && entries.isEmpty && user != null)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _updatesOnly
                            ? context.l10n.mangaShelfPageChild4
                            : context.l10n.mangaShelfPageChild5,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final entry in entries)
                    Builder(
                      builder: (context) {
                        final progress = reading.library?.forSeries(entry.id);
                        final known =
                            progress != null && entry.latestArtworkId != null;
                        final unread =
                            known &&
                            (entry.latestArtworkId != progress.artwork.id ||
                                !progress.completed);
                        return ListTile(
                          key: ValueKey('manga-watched-${entry.id}'),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          leading: const Icon(Icons.library_books_outlined),
                          title: Text(
                            entry.maskText?.isNotEmpty == true
                                ? entry.maskText!
                                : entry.title,
                          ),
                          subtitle: Text(
                            '${entry.publishedCount == null ? context.l10n.mangaShelfPageSubtitle4 : context.l10n.mangaSeriesPageSubtitle((entry.publishedCount).toString())} · ${unread
                                ? context.l10n.mangaShelfPageSubtitle5
                                : known
                                ? context.l10n.mangaShelfPageSubtitle6
                                : context.l10n.mangaShelfPageSubtitle7}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(
                            '/manga/series/${Uri.encodeComponent(entry.id)}',
                          ),
                        );
                      },
                    ),
                  if (watchlist.initialError != null ||
                      watchlist.refreshError != null ||
                      watchlist.loadMoreError != null)
                    Text(
                      mangaFailureLabel(
                        watchlist.initialError ??
                            watchlist.refreshError ??
                            watchlist.loadMoreError,
                      ),
                    ),
                  if (watchlist.initialError != null ||
                      watchlist.refreshError != null)
                    TextButton(
                      onPressed: controller.refresh,
                      child: Text(context.l10n.mangaShelfPageChild6),
                    ),
                  if (watchlist.nextCursor != null)
                    TextButton(
                      onPressed: watchlist.canLoadMore
                          ? controller.loadMore
                          : null,
                      child: Text(
                        watchlist.isLoadingMore
                            ? context.l10n.mangaSeriesPageChild3
                            : context.l10n.mangaShelfPageChild7,
                      ),
                    ),
                  if (watchlist.cursorLoopDetected)
                    TextButton(
                      onPressed: controller.refresh,
                      child: Text(context.l10n.mangaSeriesPageChild5),
                    ),
                ],
              ),
            ),
            const NovelShelfSection(remote: false),
            const NovelShelfSection(remote: true),
          ],
        ),
      ),
    );
  }
}

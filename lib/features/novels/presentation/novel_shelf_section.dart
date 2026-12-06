import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import 'novel_widgets.dart';

class NovelShelfSection extends ConsumerStatefulWidget {
  const NovelShelfSection({required this.remote, super.key});
  final bool remote;
  @override
  ConsumerState<NovelShelfSection> createState() => _NovelShelfSectionState();
}

class _NovelShelfSectionState extends ConsumerState<NovelShelfSection> {
  bool _updates = false;
  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(novelReadingProvider);
    if (!widget.remote) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.l10n.novelShelfSectionChildren),
          TextButton(
            onPressed: () => context.push('/novels'),
            child: Text(context.l10n.novelShelfSectionChild),
          ),
          if (reading.isLoading) const LinearProgressIndicator(),
          if (reading.failure != null)
            NovelError(reading.failure, () {
              if (reading.library == null) {
                ref.invalidate(novelReadingProvider);
              } else {
                for (final entry in reading.library!.entries.where(
                  (e) => reading.unsavedIds.contains(e.novel.id),
                )) {
                  ref.read(novelReadingProvider.notifier).record(entry);
                }
              }
            }),
          if (reading.library?.entries.isEmpty == true)
            Padding(
              padding: EdgeInsets.all(32),
              child: Text(context.l10n.novelShelfSectionChild2),
            ),
          for (final entry in reading.library?.entries ?? [])
            ListTile(
              key: ValueKey('novel-continue-${entry.novel.id}'),
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(entry.novel.title),
              subtitle: Text(
                '${entry.completed ? context.l10n.novelReaderPageChild7 : context.l10n.novelDetailPageLabel2}${reading.unsavedIds.contains(entry.novel.id) ? context.l10n.mangaShelfPageSubtitle2 : ''}',
              ),
              onTap: () => context.push('/novels/${entry.novel.id}/read'),
              trailing: IconButton(
                tooltip: context.l10n.novelShelfSectionTooltip,
                onPressed: () => ref
                    .read(novelReadingProvider.notifier)
                    .remove(entry.novel.id),
                icon: const Icon(Icons.close),
              ),
            ),
        ],
      );
    }
    final user = ref.watch(currentUserIdProvider);
    if (user == null) {
      return Center(child: Text(context.l10n.novelShelfSectionChild3));
    }
    final state = ref.watch(novelWatchlistProvider);
    final controller = ref.read(novelWatchlistProvider.notifier);
    final entries = state.items.where((series) {
      final p = reading.library?.forSeries(series.id);
      return !_updates ||
          !series.masked &&
              p != null &&
              series.latestNovelId != null &&
              (series.latestNovelId != p.novel.id || !p.completed);
    }).toList();
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(context.l10n.novelShelfSectionChildren2),
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: Text(context.l10n.mangaShelfPageLabel),
              selected: _updates,
              onSelected: (v) => setState(() => _updates = v),
            ),
          ),
          if (state.isInitialLoading || state.isRefreshing)
            const LinearProgressIndicator(),
          if (state.initialError != null || state.refreshError != null)
            NovelError(
              state.initialError ?? state.refreshError,
              controller.refresh,
            ),
          if (state.hasLoaded && entries.isEmpty)
            Text(
              _updates
                  ? context.l10n.novelShelfSectionChildren3
                  : context.l10n.novelShelfSectionChildren4,
            ),
          for (final series in entries)
            Builder(
              builder: (context) {
                final p = reading.library?.forSeries(series.id);
                final known = p != null && series.latestNovelId != null;
                return ListTile(
                  key: ValueKey('novel-watched-${series.id}'),
                  title: Text(series.title),
                  leading: const Icon(Icons.library_books_outlined),
                  trailing: const Icon(Icons.chevron_right),
                  subtitle: Text(
                    series.masked
                        ? context.l10n.novelShelfSectionSubtitle
                        : !known
                        ? context.l10n.mangaShelfPageSubtitle7
                        : series.latestNovelId != p.novel.id || !p.completed
                        ? context.l10n.mangaShelfPageSubtitle5
                        : context.l10n.mangaShelfPageSubtitle6,
                  ),
                  onTap: series.masked
                      ? null
                      : () => context.push('/novel-series/${series.id}'),
                );
              },
            ),
          if (state.loadMoreError != null)
            Text(novelFailureLabel(state.loadMoreError)),
          if (state.canLoadMore)
            TextButton(
              onPressed: state.isLoadingMore ? null : controller.loadMore,
              child: Text(context.l10n.mangaShelfPageChild7),
            ),
          if (state.cursorLoopDetected)
            TextButton(
              onPressed: controller.refresh,
              child: Text(context.l10n.commentsPageChild4),
            ),
        ],
      ),
    );
  }
}

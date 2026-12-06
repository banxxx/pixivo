import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import 'novel_widgets.dart';

class NovelSeriesPage extends ConsumerStatefulWidget {
  const NovelSeriesPage({required this.id, super.key});
  final String id;
  @override
  ConsumerState<NovelSeriesPage> createState() => _NovelSeriesPageState();
}

class _NovelSeriesPageState extends ConsumerState<NovelSeriesPage> {
  bool _reversed = false;
  @override
  Widget build(BuildContext context) {
    final info = ref.watch(novelSeriesProvider(widget.id));
    final chapters = ref.watch(novelChaptersProvider(widget.id));
    final controller = ref.read(novelChaptersProvider(widget.id).notifier);
    final progress = ref
        .watch(novelReadingProvider)
        .library
        ?.forSeries(widget.id);
    final provider = novelActionProvider((
      kind: NovelActionKind.watch,
      id: widget.id,
    ));
    final watching = ref.watch(provider);
    final action = ref.read(provider.notifier);
    final entries = _reversed
        ? chapters.items.reversed.toList()
        : chapters.items;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.novelSeriesPageTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(novelSeriesProvider(widget.id));
          await controller.refresh();
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          itemCount: entries.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  info.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => NovelError(
                      e,
                      () => ref.invalidate(novelSeriesProvider(widget.id)),
                    ),
                    data: (result) {
                      final series = result.series;
                      final value = watching.value ?? series.watching;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            series.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(series.caption),
                          Text(
                            series.count == null
                                ? context.l10n.novelSeriesPageChildren
                                : context.l10n.novelSeriesPageChildren2(
                                    (series.count).toString(),
                                  ),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton(
                                onPressed: watching.busy || watching.uncertain
                                    ? null
                                    : () async {
                                        if (value == true) {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              title: Text(
                                                context
                                                    .l10n
                                                    .novelSeriesPageTitle2,
                                              ),
                                              content: Text(
                                                context
                                                    .l10n
                                                    .novelSeriesPageContent,
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        context,
                                                        false,
                                                      ),
                                                  child: Text(
                                                    context.l10n.back,
                                                  ),
                                                ),
                                                FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        context,
                                                        true,
                                                      ),
                                                  child: Text(
                                                    context
                                                        .l10n
                                                        .mangaSeriesPageChild16,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm != true ||
                                              !context.mounted) {
                                            return;
                                          }
                                        }
                                        await action.set(!(value ?? false));
                                      },
                                child: Text(
                                  watching.busy
                                      ? context.l10n.novelDetailPageLabel3
                                      : value == true
                                      ? context.l10n.mangaSeriesPageChild16
                                      : context.l10n.novelSeriesPageChild,
                                ),
                              ),
                              if (progress != null)
                                TextButton(
                                  onPressed: () => context.push(
                                    '/novels/${progress.novel.id}/read',
                                  ),
                                  child: Text(
                                    context.l10n.novelDetailPageLabel2,
                                  ),
                                )
                              else if (series.firstNovelId != null)
                                TextButton(
                                  onPressed: () => context.push(
                                    '/novels/${series.firstNovelId}/read',
                                  ),
                                  child: Text(
                                    context.l10n.novelSeriesPageChild2,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  if (watching.failure != null)
                    Text(novelFailureLabel(watching.failure)),
                  if (watching.uncertain)
                    TextButton(
                      onPressed: watching.busy ? null : action.verify,
                      child: Text(context.l10n.novelSeriesPageChild3),
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.novelSeriesPageTitle3),
                    subtitle: Text(context.l10n.novelSeriesPageSubtitle),
                    value: _reversed,
                    onChanged: (v) => setState(() => _reversed = v),
                  ),
                  if (chapters.isInitialLoading || chapters.isRefreshing)
                    const LinearProgressIndicator(),
                  if (chapters.initialError != null ||
                      chapters.refreshError != null)
                    NovelError(
                      chapters.initialError ?? chapters.refreshError,
                      controller.refresh,
                    ),
                  if (chapters.hasLoaded && chapters.items.isEmpty)
                    Text(context.l10n.novelSeriesPageChildren3),
                ],
              );
            }
            if (index <= entries.length) {
              return NovelRow(novel: entries[index - 1]);
            }
            return Column(
              children: [
                if (chapters.loadMoreError != null)
                  Text(novelFailureLabel(chapters.loadMoreError)),
                if (chapters.canLoadMore)
                  TextButton(
                    onPressed: chapters.isLoadingMore
                        ? null
                        : controller.loadMore,
                    child: Text(context.l10n.mangaSeriesPageChild13),
                  ),
                if (chapters.cursorLoopDetected)
                  TextButton(
                    onPressed: controller.refresh,
                    child: Text(context.l10n.commentsPageChild4),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/novel_providers.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/novel.dart';
import 'novel_widgets.dart';

class NovelBrowsePage extends ConsumerStatefulWidget {
  const NovelBrowsePage({super.key});
  @override
  ConsumerState<NovelBrowsePage> createState() => _NovelBrowsePageState();
}

class _NovelBrowsePageState extends ConsumerState<NovelBrowsePage> {
  final _text = TextEditingController();
  NovelFeedKind _kind = NovelFeedKind.recommended;
  NovelRanking _ranking = NovelRanking.day;
  NovelSearchTarget _target = NovelSearchTarget.partialMatchForTags;
  String _word = '';
  String? _date;
  bool _oldest = false;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = NovelQuery(
      kind: _kind,
      word: _word,
      target: _target,
      oldestFirst: _oldest,
      ranking: _ranking,
      date: _date,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.novels),
        actions: [
          IconButton(
            tooltip: context.l10n.novelBookmarksPageTitle2,
            onPressed: () => context.push('/novels/bookmarks'),
            icon: const Icon(Icons.favorite_border),
          ),
          IconButton(
            tooltip: context.l10n.novelBrowsePageTooltip,
            onPressed: () => context.push('/reading?type=novel'),
            icon: const Icon(Icons.library_books_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const ValueKey('novel-search'),
              controller: _text,
              decoration: InputDecoration(
                labelText: context.l10n.novelBrowsePageLabelText,
                suffixIcon: IconButton(
                  tooltip: context.l10n.novelBrowsePageTooltip2,
                  onPressed: _search,
                  icon: const Icon(Icons.search),
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(context.l10n.navigationHome),
                  selected: _kind == NovelFeedKind.recommended,
                  onSelected: (_) =>
                      setState(() => _kind = NovelFeedKind.recommended),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(context.l10n.rankingPageTitle),
                  selected: _kind == NovelFeedKind.ranking,
                  onSelected: (_) =>
                      setState(() => _kind = NovelFeedKind.ranking),
                ),
                if (_kind == NovelFeedKind.search) ...[
                  const SizedBox(width: 8),
                  DropdownButton<NovelSearchTarget>(
                    value: _target,
                    onChanged: (v) => setState(() => _target = v!),
                    items: [
                      for (final target in NovelSearchTarget.values)
                        DropdownMenuItem(
                          value: target,
                          child: Text(switch (target) {
                            NovelSearchTarget.partialMatchForTags =>
                              context.l10n.novelBrowsePageChild,
                            NovelSearchTarget.exactMatchForTags =>
                              context.l10n.novelBrowsePageChild2,
                            NovelSearchTarget.text =>
                              context.l10n.novelBrowsePageChild3,
                            NovelSearchTarget.keyword =>
                              context.l10n.novelBrowsePageChild4,
                          }),
                        ),
                    ],
                  ),
                  FilterChip(
                    label: Text(context.l10n.novelBrowsePageLabel),
                    selected: _oldest,
                    onSelected: (v) => setState(() => _oldest = v),
                  ),
                ],
                if (_kind == NovelFeedKind.ranking) ...[
                  const SizedBox(width: 8),
                  DropdownButton<NovelRanking>(
                    value: _ranking,
                    onChanged: (v) => setState(() => _ranking = v!),
                    items: [
                      for (final rank in NovelRanking.values)
                        DropdownMenuItem(
                          value: rank,
                          child: Text(switch (rank) {
                            NovelRanking.day => context.l10n.dailyRanking,
                            NovelRanking.week => context.l10n.weeklyRanking,
                            NovelRanking.month => context.l10n.monthlyRanking,
                            NovelRanking.weekRookie =>
                              context.l10n.novelBrowsePageChild5,
                          }),
                        ),
                    ],
                  ),
                  TextButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final value = await showDatePicker(
                        context: context,
                        initialDate: _date == null
                            ? now
                            : DateTime.parse(_date!),
                        firstDate: DateTime(2007),
                        lastDate: now,
                      );
                      if (mounted && value != null) {
                        setState(
                          () => _date =
                              '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
                        );
                      }
                    },
                    child: Text(_date ?? context.l10n.novelBrowsePageChild6),
                  ),
                  if (_date != null)
                    IconButton(
                      tooltip: context.l10n.novelBrowsePageTooltip3,
                      onPressed: () => setState(() => _date = null),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ],
            ),
          ),
          Expanded(child: NovelFeedList(query: query)),
        ],
      ),
    );
  }

  void _search() {
    if (_text.text.trim().isNotEmpty) {
      setState(() {
        _word = _text.text.trim();
        _kind = NovelFeedKind.search;
      });
    }
  }
}

class NovelFeedList extends ConsumerWidget {
  const NovelFeedList({
    required this.query,
    this.header,
    this.emptyBuilder,
    this.itemBuilder,
    super.key,
  });
  final NovelQuery query;
  final Widget? header;
  final Widget Function(bool hasMore)? emptyBuilder;
  final Widget Function(BuildContext, Novel)? itemBuilder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(novelFeedProvider(query));
    final controller = ref.read(novelFeedProvider(query).notifier);
    final scope = ref.watch(artworkAccountScopeProvider);
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        key: PageStorageKey(('novels', query, scope, controller)),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: itemBuilder == null ? 16 : 0),
        itemCount: state.items.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                ?header,
                if (state.isInitialLoading || state.isRefreshing)
                  const LinearProgressIndicator(),
                if (state.initialError != null || state.refreshError != null)
                  NovelError(
                    state.initialError ?? state.refreshError,
                    controller.refresh,
                  ),
                if (state.hasLoaded && state.items.isEmpty)
                  emptyBuilder?.call(state.nextCursor != null) ??
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(context.l10n.novelBrowsePageChild7),
                      ),
              ],
            );
          }
          if (index <= state.items.length) {
            return itemBuilder?.call(context, state.items[index - 1]) ??
                NovelRow(novel: state.items[index - 1]);
          }
          return Column(
            children: [
              if (state.loadMoreError != null)
                Text(novelFailureLabel(state.loadMoreError)),
              if (state.isLoadingMore)
                const CircularProgressIndicator()
              else if (state.canLoadMore)
                TextButton(
                  onPressed: controller.loadMore,
                  child: Text(context.l10n.novelBrowsePageChild8),
                ),
              if (state.cursorLoopDetected)
                TextButton(
                  onPressed: controller.refresh,
                  child: Text(context.l10n.commentsPageChild4),
                ),
            ],
          );
        },
      ),
    );
  }
}

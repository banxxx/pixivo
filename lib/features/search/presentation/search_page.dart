import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artists/domain/artist_query.dart';
import '../../artists/presentation/artist_list_page.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../history/application/history_controller.dart';
import '../../history/domain/history_entry.dart';
import '../application/search_filters.dart';
import 'search_filters_sheet.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({
    this.initialWord = '',
    this.initialTarget = SearchTarget.partialMatchForTags,
    this.initialArtists = false,
    super.key,
  });

  final String initialWord;
  final SearchTarget initialTarget;
  final bool initialArtists;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _input;
  late SearchFilters _filters;
  late String _word;
  late String _lastText;
  bool _wasComposing = false;
  late bool _searchArtists;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _word = widget.initialWord.trim();
    _searchArtists = widget.initialArtists;
    _lastText = widget.initialWord;
    _filters = SearchFilters(target: widget.initialTarget);
    _input = TextEditingController(text: widget.initialWord)
      ..addListener(_inputChanged);
    _recordInitialSearch();
  }

  @override
  void didUpdateWidget(covariant SearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialWord == oldWidget.initialWord &&
        widget.initialTarget == oldWidget.initialTarget &&
        widget.initialArtists == oldWidget.initialArtists) {
      return;
    }
    _debounce?.cancel();
    _word = widget.initialWord.trim();
    _searchArtists = widget.initialArtists;
    _lastText = widget.initialWord;
    _wasComposing = false;
    _filters = SearchFilters(target: widget.initialTarget);
    _input.value = TextEditingValue(
      text: widget.initialWord,
      selection: TextSelection.collapsed(offset: widget.initialWord.length),
    );
    _recordInitialSearch();
  }

  void _recordInitialSearch() {
    final word = widget.initialWord.trim();
    if (word.isEmpty) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final kind = widget.initialArtists
        ? SearchHistoryKind.artists
        : SearchHistoryKind.artworks;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          scope == ref.read(artworkAccountScopeProvider) &&
          _word == word) {
        unawaited(_recordSearch(word, kind: kind));
      }
    });
  }

  Future<void> _recordSearch(String word, {SearchHistoryKind? kind}) async {
    if (word.trim().isEmpty) return;
    final scope = ref.read(artworkAccountScopeProvider);
    await ref
        .read(historyControllerProvider.notifier)
        .recordSearch(
          word,
          kind:
              kind ??
              (_searchArtists
                  ? SearchHistoryKind.artists
                  : SearchHistoryKind.artworks),
        );
    if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
    if (ref.read(historyControllerProvider).error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.searchPageContent)));
    }
  }

  void _selectHistory(SearchHistoryEntry entry) {
    _debounce?.cancel();
    setState(() {
      _searchArtists = entry.kind == SearchHistoryKind.artists;
      _word = entry.word;
      _lastText = entry.word;
      _wasComposing = false;
      _filters = const SearchFilters();
      _input.value = TextEditingValue(
        text: entry.word,
        selection: TextSelection.collapsed(offset: entry.word.length),
      );
    });
    FocusScope.of(context).unfocus();
    unawaited(_recordSearch(entry.word, kind: entry.kind));
  }

  void _inputChanged() {
    final value = _input.value;
    final composing = value.composing.isValid && !value.composing.isCollapsed;
    if (value.text == _lastText && composing == _wasComposing) return;
    _lastText = value.text;
    _wasComposing = composing;
    _debounce?.cancel();
    setState(() {});
    if (value.text.trim().isEmpty) {
      _commit('');
    } else if (!composing) {
      _debounce = Timer(artworkSearchDebounce, () => _commit(value.text));
    }
  }

  void _commit(String value) {
    _debounce?.cancel();
    final word = value.trim();
    if (_word != word) setState(() => _word = word);
  }

  void _submit(String value) {
    if (_wasComposing) return;
    _commit(value);
    FocusScope.of(context).unfocus();
    unawaited(_recordSearch(value));
  }

  Future<void> _editFilters() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SearchFiltersSheet(filters: _filters),
    );
    if (!mounted || result == null) return;
    _debounce?.cancel();
    setState(() {
      _filters = result;
      if (!_wasComposing) _word = _input.text.trim();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      _debounce?.cancel();
      setState(() {
        _word = '';
        _lastText = '';
        _wasComposing = false;
        _searchArtists = false;
        _filters = const SearchFilters();
        _input.clear();
      });
    });
    final query = _word.isEmpty ? null : _filters.queryFor(_word);
    final scope = ref.watch(artworkAccountScopeProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/discover');
            }
          },
        ),
        title: TextField(
          key: const ValueKey('search-input'),
          controller: _input,
          autofocus: widget.initialWord.trim().isEmpty,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: _searchArtists
                ? context.l10n.blockingManagementPageChild9
                : context.l10n.searchPageHintText,
            border: InputBorder.none,
            suffixIcon: _input.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.l10n.searchPageTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _input.clear,
                  ),
          ),
          onSubmitted: _submit,
        ),
        actions: [
          if (!_searchArtists)
            IconButton(
              tooltip: context.l10n.searchPageTooltip2,
              icon: const Icon(Icons.tune_rounded),
              onPressed: _editFilters,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      key: const ValueKey('search-kind-artworks'),
                      label: Text(context.l10n.bookmarkTagCreatePageChild5),
                      selected: !_searchArtists,
                      onSelected: (_) => setState(() => _searchArtists = false),
                    ),
                    ChoiceChip(
                      key: const ValueKey('search-kind-artists'),
                      label: Text(context.l10n.blockingManagementPageContent2),
                      selected: _searchArtists,
                      onSelected: (_) => setState(() => _searchArtists = true),
                    ),
                  ],
                ),
              ),
            ),
            if (!_searchArtists)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    [
                      searchTargetLabel(_filters.target),
                      searchSortLabel(_filters.sort),
                      if (_filters.hasDateRange)
                        context.l10n.searchPageChild3(
                          (_filters.startDate ?? context.l10n.searchPageChild)
                              .toString(),
                          (_filters.endDate ?? context.l10n.searchPageChild2)
                              .toString(),
                        ),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            Expanded(
              child: _word.isEmpty
                  ? _SearchHistory(
                      searchArtists: _searchArtists,
                      onSelected: _selectHistory,
                    )
                  : _searchArtists
                  ? ArtistListView(query: ArtistQuery.search(_word))
                  : _SearchResults(query: query!, scope: scope),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHistory extends ConsumerWidget {
  const _SearchHistory({required this.searchArtists, required this.onSelected});

  final bool searchArtists;
  final ValueChanged<SearchHistoryEntry> onSelected;

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.historySettingsPageTitle8),
        content: Text(context.l10n.historySettingsPageMessage2),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.historySettingsPageChild),
          ),
        ],
      ),
    );
    if (!context.mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    await ref.read(historyControllerProvider.notifier).clearSearches();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final busy = state.isLoading || state.isSaving;
    if (state.searches.isEmpty && state.error == null) {
      return PageMessage(
        title: searchArtists
            ? context.l10n.searchPageTitle
            : context.l10n.searchPageTitle2,
        message: state.preferences.searchEnabled
            ? searchArtists
                  ? context.l10n.searchPageMessage
                  : context.l10n.searchPageMessage2
            : context.l10n.searchPageMessage3,
        icon: Icons.search_rounded,
      );
    }
    return ListView(
      key: const PageStorageKey('search-history-scroll'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.searchPageChild4,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              TextButton(
                onPressed: busy || state.searches.isEmpty
                    ? null
                    : () => _clear(context, ref),
                child: Text(context.l10n.accountSwitcherChild6),
              ),
            ],
          ),
        ),
        if (busy)
          LinearProgressIndicator(
            semanticsLabel: context.l10n.searchPageSemanticsLabel,
          ),
        if (state.error != null)
          ListTile(
            title: Text(context.l10n.searchPageTitle3),
            trailing: TextButton(
              onPressed: busy ? null : controller.reload,
              child: Text(context.l10n.reload),
            ),
          ),
        if (!state.preferences.searchEnabled)
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(context.l10n.searchPageChild5),
          ),
        for (final entry in state.searches)
          ListTile(
            key: ValueKey(('search-history', entry.kind, entry.word)),
            leading: Icon(
              entry.kind == SearchHistoryKind.artists
                  ? Icons.person_outline
                  : Icons.history,
            ),
            title: Text(
              entry.word,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: entry.kind == SearchHistoryKind.artists
                ? Text(context.l10n.blockingManagementPageContent2)
                : null,
            onTap: () => onSelected(entry),
            trailing: IconButton(
              tooltip: context.l10n.searchPageTooltip3((entry.word).toString()),
              onPressed: busy ? null : () => controller.removeSearch(entry),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ),
      ],
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.scope});

  final SearchFeedQuery query;
  final ArtworkAccountScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return ArtworkFeedView(
      state: state,
      onRefresh: controller.refresh,
      onLoadMore: controller.loadMore,
      scrollKey: const PageStorageKey('search-scroll'),
      scrollIdentity: (query, controller, scope),
      slivers: [
        ArtworkFeedSliver(
          state: state,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          emptyTitle: context.l10n.searchPageEmptyTitle,
          emptyMessage: context.l10n.searchPageEmptyMessage,
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

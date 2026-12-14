import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart'
    show artworkSearchDebounce;
import '../../artworks/domain/feed_query.dart';
import '../../novels/domain/novel.dart';
import '../../novels/application/novel_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../history/application/history_controller.dart';
import '../../history/domain/history_entry.dart';
import '../application/demo_search_order.dart';
import '../application/search_filters.dart';
import 'search_filters_sheet.dart';
import 'search_landing.dart';
import 'search_results.dart';
import 'search_artist_results.dart';
import 'search_novel_results.dart';
import 'search_novel_filters_sheet.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({
    this.initialWord = '',
    this.initialTarget = SearchTarget.partialMatchForTags,
    this.initialArtists = false,
    this.initialNovels = false,
    super.key,
  });

  final String initialWord;
  final SearchTarget initialTarget;
  final bool initialArtists;
  final bool initialNovels;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _input;
  late SearchFilters _filters;
  late String _word;
  late String _lastText;
  bool _wasComposing = false;
  late SearchHistoryKind _kind;
  bool get _searchArtists => _kind == SearchHistoryKind.artists;
  bool get _artworkKind =>
      _kind == SearchHistoryKind.artworks || _kind == SearchHistoryKind.manga;
  Timer? _debounce;
  final _inputFocus = FocusNode();
  NovelSearchTarget _novelTarget = NovelSearchTarget.partialMatchForTags;
  bool _novelOldest = false;

  @override
  void initState() {
    super.initState();
    _word = widget.initialWord.trim();
    _kind = widget.initialNovels
        ? SearchHistoryKind.novels
        : widget.initialArtists
        ? SearchHistoryKind.artists
        : SearchHistoryKind.artworks;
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
        widget.initialArtists == oldWidget.initialArtists &&
        widget.initialNovels == oldWidget.initialNovels) {
      return;
    }
    _debounce?.cancel();
    _word = widget.initialWord.trim();
    _kind = widget.initialNovels
        ? SearchHistoryKind.novels
        : widget.initialArtists
        ? SearchHistoryKind.artists
        : SearchHistoryKind.artworks;
    _lastText = widget.initialWord;
    _wasComposing = false;
    _filters = SearchFilters(target: widget.initialTarget);
    _input.value = TextEditingValue(
      text: widget.initialWord,
      selection: TextSelection.collapsed(offset: widget.initialWord.length),
    );
    _novelTarget = NovelSearchTarget.partialMatchForTags;
    _novelOldest = false;
    _recordInitialSearch();
  }

  void _recordInitialSearch() {
    final word = widget.initialWord.trim();
    if (word.isEmpty) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final kind = _kind;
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
        .recordSearch(word, kind: kind ?? _kind);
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
      _kind = entry.kind;
      _word = entry.word;
      _lastText = entry.word;
      _wasComposing = false;
      _filters = const SearchFilters();
      _novelTarget = NovelSearchTarget.partialMatchForTags;
      _novelOldest = false;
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

  NovelQuery get _novelQuery => NovelQuery(
    kind: NovelFeedKind.search,
    word: _word,
    target: _novelTarget,
    oldestFirst: _novelOldest,
  );

  // Applying the sheet explicitly selects its time order, even if the
  // underlying query did not change (e.g. reset from a local popularity sort).
  void _clearSampleOrder() {
    if (_word.isEmpty || _searchArtists) return;
    final query = _artworkKind ? _filters.queryFor(_word) : _novelQuery;
    ref.invalidate(demoSearchOrderProvider(query));
  }

  Future<void> _editFilters() async {
    FocusScope.of(context).unfocus();
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(artworkRepositoryProvider);
    final result = await showAppBottomSheet<SearchFilters>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => SearchFiltersSheet(filters: _filters),
    );
    if (!mounted ||
        result == null ||
        scope != ref.read(artworkAccountScopeProvider) ||
        repository != ref.read(artworkRepositoryProvider)) {
      return;
    }
    _debounce?.cancel();
    _clearSampleOrder();
    setState(() {
      _filters = result;
      if (!_wasComposing) _word = _input.text.trim();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    _inputFocus.dispose();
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
        _kind = SearchHistoryKind.artworks;
        _filters = const SearchFilters();
        _novelTarget = NovelSearchTarget.partialMatchForTags;
        _novelOldest = false;
        _input.clear();
      });
    });

    void resetNovelScope({bool clearWord = true}) {
      if (_kind != SearchHistoryKind.novels) return;
      _debounce?.cancel();
      setState(() {
        if (clearWord) {
          _word = '';
          _lastText = '';
          _input.clear();
        }
        _wasComposing = false;
        _novelTarget = NovelSearchTarget.partialMatchForTags;
        _novelOldest = false;
      });
    }

    ref.listen(currentUserIdProvider, (_, _) => resetNovelScope());
    ref.listen(
      novelRepositoryProvider,
      (_, _) => resetNovelScope(clearWord: false),
    );

    final scope = ref.watch(artworkAccountScopeProvider);
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final router = GoRouter.maybeOf(context);
    void editWord() {
      _inputFocus.requestFocus();
      _input.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _input.text.length,
      );
    }

    Future<void> editNovelTarget() async {
      FocusScope.of(context).unfocus();
      _debounce?.cancel();
      final owner = (
        scope,
        ref.read(currentUserIdProvider),
        ref.read(novelRepositoryProvider),
      );
      final result = await showAppBottomSheet<NovelSearchChoice>(
        context: context,
        backgroundColor: Colors.transparent,
        showDragHandle: false,
        builder: (_) => SearchNovelFiltersSheet(
          choice: (target: _novelTarget, oldest: _novelOldest),
          scope: owner,
        ),
      );
      if (!mounted ||
          result == null ||
          owner !=
              (
                ref.read(artworkAccountScopeProvider),
                ref.read(currentUserIdProvider),
                ref.read(novelRepositoryProvider),
              )) {
        return;
      }
      _clearSampleOrder();
      setState(() {
        _novelTarget = result.target;
        _novelOldest = result.oldest;
        if (!_wasComposing) _word = _input.text.trim();
      });
    }

    void leave() {
      FocusScope.of(context).unfocus();
      if (router?.canPop() == true) {
        router!.pop();
      } else {
        router?.go('/discover');
      }
    }

    final kinds = [
      (SearchHistoryKind.artworks, l.illustrations),
      (SearchHistoryKind.manga, l.manga),
      (SearchHistoryKind.novels, l.novels),
      (SearchHistoryKind.artists, l.searchUsers),
    ];
    void tagSearch(String word) {
      _debounce?.cancel();
      setState(() {
        _kind = SearchHistoryKind.artworks;
        _word = word;
        _lastText = word;
        _wasComposing = false;
        _filters = const SearchFilters(target: SearchTarget.exactMatchForTags);
        _input.value = TextEditingValue(
          text: word,
          selection: TextSelection.collapsed(offset: word.length),
        );
      });
      FocusScope.of(context).unfocus();
      unawaited(_recordSearch(word));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              key: const ValueKey('search-header'),
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: IconButton(
                      tooltip: router?.canPop() == true
                          ? MaterialLocalizations.of(context).backButtonTooltip
                          : l.navigationDiscover,
                      onPressed: leave,
                      icon: AppGlyphIcon(
                        router?.canPop() == true
                            ? AppGlyph.chevronLeft
                            : AppGlyph.home,
                        size: 22,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.brightness == Brightness.light
                            ? const Color(0xFFEDF0F5)
                            : colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: TextField(
                        key: const ValueKey('search-input'),
                        controller: _input,
                        focusNode: _inputFocus,
                        autofocus: widget.initialWord.trim().isEmpty,
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(fontSize: 12, height: 17 / 12),
                        decoration: InputDecoration(
                          hintText: l.searchHint,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          prefixIcon: const Padding(
                            padding: EdgeInsets.all(12),
                            child: AppGlyphIcon(AppGlyph.search, size: 16),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 38,
                            minHeight: 40,
                          ),
                          suffixIcon: _input.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: l.searchPageTooltip,
                                  onPressed: _input.clear,
                                  icon: const AppGlyphIcon(
                                    AppGlyph.close,
                                    size: 14,
                                  ),
                                ),
                        ),
                        onSubmitted: _submit,
                      ),
                    ),
                  ),
                  if (_word.isEmpty)
                    TextButton(
                      key: const ValueKey('search-cancel'),
                      onPressed: leave,
                      child: Text(
                        l.cancel,
                        style: const TextStyle(fontSize: 12),
                      ),
                    )
                  else if (_artworkKind)
                    IconButton(
                      key: const ValueKey('search-filter'),
                      tooltip: l.searchPageTooltip2,
                      onPressed: _editFilters,
                      icon: AppGlyphIcon(
                        AppGlyph.sliders,
                        size: 22,
                        color: _filters.activeCount > 0
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    )
                  else if (_kind == SearchHistoryKind.novels)
                    IconButton(
                      key: const ValueKey('search-novel-filter'),
                      tooltip: l.searchPageTooltip2,
                      onPressed: editNovelTarget,
                      icon: AppGlyphIcon(
                        AppGlyph.sliders,
                        size: 22,
                        color:
                            _novelTarget !=
                                    NovelSearchTarget.partialMatchForTags ||
                                _novelOldest
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    )
                  else
                    const SizedBox(width: 16),
                ],
              ),
            ),
            SizedBox(
              key: const ValueKey('search-tabs'),
              width: double.infinity,
              height: (MediaQuery.textScalerOf(context).scale(13) * 1.5 + 24)
                  .clamp(48.0, double.infinity),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    for (final entry in kinds)
                      Semantics(
                        key: ValueKey('search-kind-state-${entry.$1.name}'),
                        selected: _kind == entry.$1,
                        inMutuallyExclusiveGroup: true,
                        button: true,
                        child: InkWell(
                          key: ValueKey('search-kind-${entry.$1.name}'),
                          onTap: () => setState(() => _kind = entry.$1),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    entry.$2,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: _kind == entry.$1
                                          ? colors.onSurface
                                          : colors.onSurfaceVariant,
                                      fontWeight: _kind == entry.$1
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 18,
                                    height: 2,
                                    color: _kind == entry.$1
                                        ? colors.primary
                                        : Colors.transparent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _word.isEmpty
                  ? SearchLanding(
                      onHistory: _selectHistory,
                      onTag: tagSearch,
                      novels: _kind == SearchHistoryKind.novels,
                    )
                  : _searchArtists
                  ? SearchArtistResults(word: _word, onEditWord: editWord)
                  : _kind == SearchHistoryKind.novels
                  ? SearchNovelResults(
                      query: _novelQuery,
                      onSort: (value) => setState(
                        () => _novelOldest = value == SearchSort.dateAscending,
                      ),
                      onReset: () => setState(() {
                        _clearSampleOrder();
                        _novelTarget = NovelSearchTarget.partialMatchForTags;
                        _novelOldest = false;
                      }),
                      onEditWord: editWord,
                      onFilter: editNovelTarget,
                      onClearWord: _input.clear,
                    )
                  : SearchResults(
                      query: _filters.queryFor(_word),
                      scope: scope,
                      filters: _filters,
                      manga: _kind == SearchHistoryKind.manga,
                      onTag: tagSearch,
                      onArtists: () =>
                          setState(() => _kind = SearchHistoryKind.artists),
                      onFilter: _editFilters,
                      onSort: (value) =>
                          setState(() => _filters = _filters.withSort(value)),
                      onReset: () => setState(() {
                        _clearSampleOrder();
                        _filters = const SearchFilters();
                      }),
                      onEditWord: editWord,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

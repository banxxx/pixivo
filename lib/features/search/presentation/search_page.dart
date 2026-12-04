import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../application/search_filters.dart';
import 'search_filters_sheet.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({
    this.initialWord = '',
    this.initialTarget = SearchTarget.partialMatchForTags,
    super.key,
  });

  final String initialWord;
  final SearchTarget initialTarget;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _input;
  late SearchFilters _filters;
  late String _word;
  late String _lastText;
  bool _wasComposing = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _word = widget.initialWord.trim();
    _lastText = widget.initialWord;
    _filters = SearchFilters(target: widget.initialTarget);
    _input = TextEditingController(text: widget.initialWord)
      ..addListener(_inputChanged);
  }

  @override
  void didUpdateWidget(covariant SearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialWord == oldWidget.initialWord &&
        widget.initialTarget == oldWidget.initialTarget) {
      return;
    }
    _debounce?.cancel();
    _word = widget.initialWord.trim();
    _lastText = widget.initialWord;
    _wasComposing = false;
    _filters = SearchFilters(target: widget.initialTarget);
    _input.value = TextEditingValue(
      text: widget.initialWord,
      selection: TextSelection.collapsed(offset: widget.initialWord.length),
    );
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
            hintText: '搜索作品或标签',
            border: InputBorder.none,
            suffixIcon: _input.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '清空搜索',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _input.clear,
                  ),
          ),
          onSubmitted: _submit,
        ),
        actions: [
          IconButton(
            tooltip: '筛选搜索',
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  [
                    searchTargetLabel(_filters.target),
                    searchSortLabel(_filters.sort),
                    if (_filters.hasDateRange)
                      '${_filters.startDate ?? '不限开始'} 至 ${_filters.endDate ?? '不限结束'}',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            Expanded(
              child: query == null
                  ? const PageMessage(
                      title: '搜索喜欢的作品',
                      message: '输入关键词或标签开始搜索',
                      icon: Icons.search_rounded,
                    )
                  : _SearchResults(query: query, scope: scope),
            ),
          ],
        ),
      ),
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
          emptyTitle: '没有找到作品',
          emptyMessage: '试试其他关键词或调整筛选条件。',
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

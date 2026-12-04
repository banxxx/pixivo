import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/config/app_data_mode.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _searchOpen = false;
  bool _savedOnly = false;
  String _query = '';

  void _submitSearch(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query != _query) setState(() => _query = query);
  }

  void _scheduleSearch(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(artworkSearchDebounce, () => _submitSearch(value));
  }

  Future<void> _refreshSaved() async {
    ref.invalidate(savedArtworksProvider);
    try {
      await ref.read(savedArtworksProvider.future);
    } catch (_) {
      // The saved provider exposes this failure to the current view.
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const recommended = FeedQuery.recommended();
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final savedOnly = demo && _savedOnly;
    final scope = ref.watch(artworkAccountScopeProvider);
    final recommendation = ref.watch(artworkFeedProvider(recommended));
    const query = recommended;
    var feed = recommendation;
    final controller = ref.read(artworkFeedProvider(query).notifier);
    if (savedOnly) {
      feed = ref
          .watch(savedArtworksProvider)
          .when(
            data: (items) => ArtworkFeedState(
              items: items
                  .where(
                    (item) =>
                        item.title.toLowerCase().contains(_query.toLowerCase()),
                  )
                  .toList(),
              hasLoaded: true,
            ),
            loading: () => ArtworkFeedState(isInitialLoading: true),
            error: (error, _) => ArtworkFeedState(
              initialError: error is AppFailure
                  ? error
                  : const AppFailure(AppFailureKind.unknown),
            ),
          );
    }
    final refresh = savedOnly ? _refreshSaved : controller.refresh;
    return SafeArea(
      bottom: false,
      child: ArtworkFeedView(
        state: feed,
        onRefresh: refresh,
        onLoadMore: controller.loadMore,
        scrollKey: const PageStorageKey('home-scroll'),
        scrollIdentity: (
          query,
          controller,
          scope,
          savedOnly,
          savedOnly ? _query : '',
        ),
        automaticLoadingEnabled: !savedOnly,
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: savedOnly ? '我的收藏' : '推荐',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (demo)
                    IconButton(
                      tooltip: savedOnly ? '查看全部作品' : '只看收藏',
                      isSelected: savedOnly,
                      icon: const Icon(Icons.favorite_border_rounded),
                      selectedIcon: const Icon(Icons.favorite_rounded),
                      onPressed: () => setState(() => _savedOnly = !_savedOnly),
                    ),
                  IconButton(
                    tooltip: savedOnly && _searchOpen ? '关闭搜索' : '搜索作品',
                    icon: Icon(
                      savedOnly && _searchOpen ? Icons.close : Icons.search,
                    ),
                    onPressed: () {
                      if (!savedOnly) {
                        context.push('/search');
                        return;
                      }
                      setState(() {
                        _searchOpen = !_searchOpen;
                        if (!_searchOpen) {
                          _searchDebounce?.cancel();
                          _query = '';
                          _searchController.clear();
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          if (savedOnly && _searchOpen)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: '搜索收藏作品标题',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: _scheduleSearch,
                  onSubmitted: _submitSearch,
                ),
              ),
            ),
          ArtworkFeedSliver(
            state: feed,
            onRefresh: refresh,
            onLoadMore: controller.loadMore,
            emptyTitle: savedOnly ? '还没有收藏作品' : '没有找到作品',
            emptyMessage: savedOnly ? '点击作品下方的爱心，将喜欢的画留在这里。' : '试试其他作品名称。',
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

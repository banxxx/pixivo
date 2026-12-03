import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../artworks/application/artwork_providers.dart';
import '../../../shared/widgets/artwork_grid.dart';
import '../../../shared/widgets/page_header.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  bool _searchOpen = false;
  bool _savedOnly = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(artworksProvider);
    final saved = _savedOnly ? ref.watch(savedArtworkIdsProvider) : <String>{};
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('home-scroll'),
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: _savedOnly ? '我的收藏' : '推荐',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: _savedOnly ? '查看全部作品' : '只看收藏',
                    isSelected: _savedOnly,
                    icon: const Icon(Icons.bookmark_border_rounded),
                    selectedIcon: const Icon(Icons.bookmark_rounded),
                    onPressed: () => setState(() => _savedOnly = !_savedOnly),
                  ),
                  IconButton(
                    tooltip: _searchOpen ? '关闭搜索' : '搜索示例作品',
                    icon: Icon(_searchOpen ? Icons.close : Icons.search),
                    onPressed: () => setState(() {
                      _searchOpen = !_searchOpen;
                      if (!_searchOpen) {
                        _query = '';
                        _searchController.clear();
                      }
                    }),
                  ),
                ],
              ),
            ),
          ),
          if (_searchOpen)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: '搜索作品、画师或标签',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value.trim()),
                ),
              ),
            ),
          ...feed.when(
            data: (artworks) {
              final query = _query.toLowerCase();
              final visible = artworks.where((artwork) {
                final matchesSaved = !_savedOnly || saved.contains(artwork.id);
                final matchesQuery =
                    '${artwork.title} ${artwork.author} ${artwork.tags.join(' ')}'
                        .toLowerCase()
                        .contains(query);
                return matchesSaved && matchesQuery;
              }).toList();
              return [
                if (visible.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: _savedOnly ? '还没有收藏作品' : '没有找到作品',
                      message: _savedOnly
                          ? '点击作品下方的书签，将喜欢的画留在这里。'
                          : '试试其他作品名称、画师或标签。',
                    ),
                  )
                else
                  ArtworkGrid(artworks: visible),
              ];
            },
            loading: () => const [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, stackTrace) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: PageMessage(
                  title: '作品加载失败',
                  action: TextButton(
                    onPressed: () => ref.invalidate(artworksProvider),
                    child: const Text('重试'),
                  ),
                ),
              ),
            ],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

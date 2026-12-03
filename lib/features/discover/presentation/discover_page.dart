import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/artwork_grid.dart';
import '../../../shared/widgets/artwork_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_providers.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  String? _tag;

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(artworksProvider);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('discover-scroll'),
        slivers: [
          const SliverToBoxAdapter(
            child: PageHeader(title: '发现', subtitle: '按喜欢的主题浏览作品'),
          ),
          ...feed.when(
            data: (artworks) {
              final featured = artworks.lastOrNull;
              final tags = artworks.expand((art) => art.tags).toSet().toList();
              final visible = _tag == null
                  ? artworks
                  : artworks.where((art) => art.tags.contains(_tag)).toList();
              return [
                if (featured != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Semantics(
                        button: true,
                        label: '查看 ${featured.title}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: GestureDetector(
                            onTap: () => context.push('/artworks/${featured.id}'),
                            child: AspectRatio(
                              aspectRatio: 1.9,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ArtworkImage(artwork: featured),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Color(0xB3000000),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 16,
                                    right: 16,
                                    bottom: 14,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          featured.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(color: Colors.white),
                                        ),
                                        Text(
                                          featured.author,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final tag in tags)
                          FilterChip(
                            label: Text(tag),
                            selected: _tag == tag,
                            selectedColor: AppColors.accentSoft,
                            onSelected: (value) =>
                                setState(() => _tag = value ? tag : null),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Text(
                      _tag == null ? '精选作品' : '#$_tag',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                ArtworkGrid(artworks: visible),
              ];
            },
            loading: () => const [
              SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, stackTrace) => [
              SliverFillRemaining(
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

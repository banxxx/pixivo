import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/artwork_grid.dart';
import '../../../shared/widgets/artwork_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../settings/application/viewing_preferences.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork.dart';

class ArtworkDetailPage extends ConsumerWidget {
  const ArtworkDetailPage({required this.artworkId, super.key});

  final String artworkId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref.watch(artworkProvider(artworkId));
    return artwork.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('作品详情')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('作品详情')),
        body: PageMessage(
          title: '作品加载失败',
          action: TextButton(
            onPressed: () => ref.invalidate(artworkProvider(artworkId)),
            child: const Text('重试'),
          ),
        ),
      ),
      data: (item) {
        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('作品详情')),
            body: PageMessage(
              title: '找不到这件作品',
              action: TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('返回推荐'),
              ),
            ),
          );
        }
        return _ArtworkContent(artwork: item);
      },
    );
  }
}

class _ArtworkContent extends ConsumerWidget {
  const _ArtworkContent({required this.artwork});

  final Artwork artwork;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final immersive = ref.watch(immersiveArtworkProvider);
    final saved = ref.watch(
      savedArtworkIdsProvider.select((ids) => ids.contains(artwork.id)),
    );
    final related = ref.watch(artworksProvider);
    final topInset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: immersive
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              top: !immersive,
              bottom: false,
              child: CustomScrollView(
                key: PageStorageKey('artwork-${artwork.id}'),
                slivers: [
                  SliverToBoxAdapter(
                    child: Semantics(
                      image: true,
                      label: artwork.title,
                      child: AspectRatio(
                        aspectRatio: artwork.aspectRatio,
                        child: ArtworkImage(artwork: artwork, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            artwork.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            artwork.author,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            artwork.tags.map((tag) => '#$tag').join('  '),
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 13,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => ref
                                  .read(savedArtworkIdsProvider.notifier)
                                  .toggle(artwork.id),
                              icon: Icon(
                                saved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                              ),
                              label: Text(saved ? '已收藏' : '收藏作品'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: Divider()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '推荐作品',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  related.when(
                    data: (items) => ArtworkGrid(
                      artworks: items
                          .where((item) => item.id != artwork.id)
                          .toList(),
                    ),
                    loading: () => const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, stackTrace) => SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: () => ref.invalidate(artworksProvider),
                        child: const Text('重新加载推荐作品'),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.viewPaddingOf(context).bottom + 24,
                    ),
                  ),
                ],
              ),
            ),
            if (immersive)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 72,
                child: const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x88000000), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: topInset,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PictureButton(
                    label: '返回',
                    icon: Icons.arrow_back,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  _PictureButton(
                    label: '看图设置',
                    icon: Icons.tune,
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PictureButton extends StatelessWidget {
  const _PictureButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x88000000),
        foregroundColor: Colors.white,
      ),
      icon: Icon(icon, size: 21),
    );
  }
}

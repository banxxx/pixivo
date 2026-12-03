import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../features/artworks/application/artwork_providers.dart';
import '../../features/artworks/domain/artwork.dart';
import 'artwork_image.dart';

class ArtworkGrid extends StatelessWidget {
  const ArtworkGrid({required this.artworks, super.key});

  final List<Artwork> artworks;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) => SliverMasonryGrid.count(
          crossAxisCount: constraints.crossAxisExtent >= 700 ? 3 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childCount: artworks.length,
          itemBuilder: (context, index) => ArtworkCard(
            key: ValueKey(artworks[index].id),
            artwork: artworks[index],
          ),
        ),
      ),
    );
  }
}

class ArtworkCard extends ConsumerWidget {
  const ArtworkCard({required this.artwork, super.key});

  final Artwork artwork;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      savedArtworkIdsProvider.select((ids) => ids.contains(artwork.id)),
    );
    return Material(
      color: AppColors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push('/artworks/${artwork.id}'),
            child: Semantics(
              label: '${artwork.title}，${artwork.author}',
              button: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: artwork.aspectRatio.clamp(0.72, 1.5),
                    child: ArtworkImage(artwork: artwork),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Text(
                      artwork.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    artwork.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: saved ? '取消收藏 ${artwork.title}' : '收藏 ${artwork.title}',
                  isSelected: saved,
                  icon: const Icon(Icons.bookmark_border_rounded, size: 18),
                  selectedIcon: const Icon(
                    Icons.bookmark_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  onPressed: () => ref
                      .read(savedArtworkIdsProvider.notifier)
                      .toggle(artwork.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

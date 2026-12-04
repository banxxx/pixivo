import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/artwork.dart';
import 'artwork_bookmark_control.dart';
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

class ArtworkCard extends StatelessWidget {
  const ArtworkCard({required this.artwork, super.key});

  final Artwork artwork;

  @override
  Widget build(BuildContext context) {
    final title = artwork.title.isEmpty ? '未命名作品' : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? '未知作者'
        : artwork.artist.name;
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
              label: '$title，$artistName',
              button: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: (artwork.size?.aspectRatio ?? 1.0).clamp(
                      0.72,
                      1.5,
                    ),
                    child: ArtworkImage(artwork: artwork),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Text(
                      title,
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
                    artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                ArtworkBookmarkControl(artwork: artwork),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

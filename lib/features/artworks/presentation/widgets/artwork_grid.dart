import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/artwork.dart';
import 'artwork_bookmark_control.dart';
import 'artwork_image.dart';

class ArtworkGrid extends StatelessWidget {
  const ArtworkGrid({
    required this.artworks,
    this.selectedIds,
    this.onSelectionChanged,
    this.selectionEnabled = true,
    super.key,
  });

  final List<Artwork> artworks;
  final Set<String>? selectedIds;
  final ValueChanged<String>? onSelectionChanged;
  final bool selectionEnabled;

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
            selected: selectedIds?.contains(artworks[index].id),
            onSelectionChanged: selectionEnabled
                ? () => onSelectionChanged?.call(artworks[index].id)
                : null,
          ),
        ),
      ),
    );
  }
}

class ArtworkCard extends StatelessWidget {
  const ArtworkCard({
    required this.artwork,
    this.selected,
    this.onSelectionChanged,
    super.key,
  });

  final Artwork artwork;
  final bool? selected;
  final VoidCallback? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final title = artwork.title.isEmpty ? '未命名作品' : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? '未知作者'
        : artwork.artist.name;
    final artistId = artwork.artist.id;
    final selecting = selected != null;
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
            key: selecting ? ValueKey('bookmark-select-${artwork.id}') : null,
            onTap: selecting
                ? onSelectionChanged
                : () => context.push('/artworks/${artwork.id}'),
            child: Semantics(
              label: '$title，$artistName',
              button: true,
              selected: selected,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: (artwork.size?.aspectRatio ?? 1.0).clamp(
                          0.72,
                          1.5,
                        ),
                        child: ArtworkImage(artwork: artwork),
                      ),
                      if (selecting)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: IgnorePointer(
                            child: Material(
                              color: Theme.of(context).colorScheme.surface,
                              shape: const CircleBorder(),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  selected!
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color: selected!
                                      ? AppColors.accent
                                      : AppColors.secondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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
                  child: InkWell(
                    key: ValueKey('artwork-artist-${artwork.id}'),
                    onTap: selecting
                        ? onSelectionChanged
                        : artistId == null || artistId.trim().isEmpty
                        ? null
                        : () => context.push(
                            '/artists/${Uri.encodeComponent(artistId)}',
                          ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          artistName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!selecting) ArtworkBookmarkControl(artwork: artwork),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

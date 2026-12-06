import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_layout.dart';

import '../../domain/artwork.dart';
import 'artwork_bookmark_control.dart';
import 'artwork_image.dart';

/// Keep a usable image and author row when system text grows.
int artworkGridColumns(double availableWidth, double textScale) {
  final minimum =
      (availableWidth >= 600 ? 200.0 : 136.0) * textScale.clamp(1.0, 1.5);
  return ((availableWidth + 12) / (minimum + 12)).floor().clamp(1, 6);
}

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
      padding: EdgeInsets.symmetric(
        horizontal: AppLayout.of(context).pageInset,
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) => SliverMasonryGrid.count(
          crossAxisCount: artworkGridColumns(
            constraints.crossAxisExtent,
            MediaQuery.textScalerOf(context).scale(14) / 14,
          ),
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
    final title = artwork.title.isEmpty
        ? context.l10n.untitledArtwork
        : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? context.l10n.unknownArtist
        : artwork.artist.name;
    final artistId = artwork.artist.id;
    final selecting = selected != null;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppLayout.of(context).imageRadius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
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
              label: context.l10n.artworkCardDescription(title, artistName),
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
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: ExcludeSemantics(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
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

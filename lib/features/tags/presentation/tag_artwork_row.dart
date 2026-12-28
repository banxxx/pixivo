import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_surface.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/application/bookmark_controller.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';

class TagArtworkRow extends ConsumerWidget {
  const TagArtworkRow({required this.artwork, super.key});
  final Artwork artwork;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final gate = ref.watch(artworkContentGateProvider(artwork));
    final bookmark = ref.watch(bookmarkProvider(artwork.id));
    final count = bookmark.hasSnapshot
        ? bookmark.bookmarkCount
        : artwork.bookmarkCount;
    final large = MediaQuery.textScalerOf(context).scale(12) > 18;
    final metadataInset = EdgeInsets.only(bottom: large ? 0 : 20);
    final artistId = artwork.artist.id;
    final title = Text(
      gate == null
          ? (artwork.title.isEmpty ? l.untitledArtwork : artwork.title)
          : l.tagProtectedArtwork,
      maxLines: large ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 12,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
    );
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: artwork.isAiGenerated
            ? colors.primary.withValues(alpha: .1)
            : const Color(0xFFF6C453),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        artwork.isAiGenerated
            ? l.latestOnlyAiTab
            : artwork.kind == ArtworkKind.manga
            ? l.manga
            : l.illustrations,
        style: TextStyle(
          fontSize: 9,
          height: 14 / 9,
          color: artwork.isAiGenerated ? colors.primary : Colors.white,
        ),
      ),
    );
    final author = InkWell(
      key: ValueKey('tag-artist-${artwork.id}'),
      onTap: artistId == null || artistId.isEmpty
          ? null
          : () => context.push('/artists/${Uri.encodeComponent(artistId)}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: metadataInset,
          child: Row(
            children: [
              ArtistAvatar(artist: artwork.artist, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  artwork.artist.name.isEmpty
                      ? l.unknownArtist
                      : artwork.artist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final stats = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArtworkBookmarkControl(
          artwork: artwork,
          cardStyle: true,
          alignment: Alignment.centerRight,
          iconPadding: metadataInset.copyWith(right: count == null ? 0 : 4),
        ),
        if (count != null)
          Padding(
            padding: metadataInset,
            child: Semantics(
              label: l.latestBookmarkCount(count),
              excludeSemantics: true,
              child: Text(
                (count < 10000
                        ? NumberFormat.decimalPattern(l.localeName)
                        : NumberFormat.compact(locale: l.localeName))
                    .format(count),
                style: TextStyle(
                  fontSize: 10,
                  height: 1.2,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
    return AppSurface.frosted(
      cornerRadius: 16,
      child: InkWell(
        onTap: () =>
            context.push('/artworks/${Uri.encodeComponent(artwork.id)}'),
        child: Container(
          key: ValueKey('tag-row-${artwork.id}'),
          constraints: const BoxConstraints(minHeight: 110),
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                key: ValueKey('artwork-open-${artwork.id}'),
                borderRadius: BorderRadius.circular(9),
                child: SizedBox.square(
                  key: ValueKey('tag-thumb-${artwork.id}'),
                  dimension: 94,
                  child: ArtworkImage(
                    artwork: artwork,
                    compactPlaceholder: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (gate != null)
                      title
                    else if (large) ...[
                      Align(alignment: Alignment.centerLeft, child: badge),
                      title,
                    ] else
                      Row(
                        children: [
                          badge,
                          const SizedBox(width: 6),
                          Expanded(child: title),
                        ],
                      ),
                    if (gate == null) ...[
                      if (artwork.tags.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          artwork.tags
                              .take(2)
                              .map((t) => '#${t.name}')
                              .join(' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.3,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (large) ...[
                        const SizedBox(height: 3),
                        author,
                        Align(alignment: Alignment.centerRight, child: stats),
                      ] else
                        Row(
                          children: [
                            Expanded(child: author),
                            stats,
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

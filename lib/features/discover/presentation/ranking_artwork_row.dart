import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';

import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';

/// A position in the permitted source list, never an inferred official rank.
class RankingArtworkRow extends StatelessWidget {
  const RankingArtworkRow({
    required this.artwork,
    required this.position,
    required this.colors,
    super.key,
  });
  final Artwork artwork;
  final int position;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final featured = position == 1;
    final title = artwork.title.isEmpty ? l.untitledArtwork : artwork.title;
    final artist = artwork.artist.name.trim().isEmpty
        ? l.unknownArtist
        : artwork.artist.name;
    final authorId = artwork.artist.id;
    final VoidCallback? openArtist = authorId == null || authorId.trim().isEmpty
        ? null
        : () => context.push('/artists/${Uri.encodeComponent(authorId)}');
    void open() => context.push('/artworks/${Uri.encodeComponent(artwork.id)}');
    final tag = artwork.tags.firstOrNull;
    final name = tag?.translatedName ?? tag?.name;
    final kind = switch (artwork.kind) {
      ArtworkKind.illustration => l.detailIllustration,
      ArtworkKind.manga => l.manga,
      ArtworkKind.ugoira => l.detailAnimation,
      ArtworkKind.unknown => null,
    };
    final metadata = [
      if (featured) artist,
      if (name != null) featured ? '#$name' : '# $name',
      if (!featured && kind != null) kind,
      if (artwork.isAiGenerated) l.latestOnlyAiTab,
    ].join(' · ');
    Widget author({required bool overlay}) => Semantics(
      button: openArtist != null,
      enabled: openArtist != null,
      label: artist,
      excludeSemantics: true,
      onTap: openArtist,
      child: InkWell(
        key: ValueKey('ranking-artist-${artwork.id}'),
        onTap: openArtist,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: overlay ? Alignment.centerLeft : Alignment.topLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!overlay)
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                if (metadata.isNotEmpty) ...[
                  if (!overlay) const SizedBox(height: 4),
                  Text(
                    metadata,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: overlay
                          ? const Color(0xB3FFFFFF)
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    final stats = ArtworkBookmarkControl(
      artwork: artwork,
      rankingStyle: true,
      overlay: featured,
    );
    Widget titleText({required bool overlay}) => Text(
      title,
      maxLines: scale > 1.3 ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: overlay ? 17 : 14,
        height: overlay ? 25 / 17 : 20 / 14,
        fontFamily: RegExp(r'[ぁ-ヿ]').hasMatch(title) ? 'Noto Sans JP' : null,
        fontWeight: overlay ? FontWeight.w600 : const FontWeight(460),
        color: overlay ? Colors.white : colors.onSurface,
      ),
    );
    final description = l.rankingListPosition(position, title);
    if (featured) {
      final dark = colors.brightness == Brightness.dark;
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            Positioned.fill(
              child: ArtworkImage(artwork: artwork, compactPlaceholder: true),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: const [Color(0x330B0C0E), Color(0xD90B0C0E)],
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              label: description,
              button: true,
              onTap: open,
              child: InkWell(
                key: ValueKey('artwork-open-${artwork.id}'),
                onTap: open,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 22),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            // Paint the title above the enlarged author target
                            // so a tap on the title opens the artwork.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: author(overlay: true),
                            ),
                            Padding(
                              padding: EdgeInsets.only(
                                top: 10,
                                bottom: 27 * scale.clamp(1.0, double.infinity),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    key: ValueKey(
                                      'ranking-first-${artwork.id}',
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 20,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: dark
                                          ? colors.primaryContainer
                                          : colors.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      l.rankingFirstItem,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 9,
                                        height: 14 / 9,
                                        fontWeight: FontWeight.w700,
                                        color: dark
                                            ? colors.onPrimaryContainer
                                            : colors.onPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  titleText(overlay: true),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      stats,
                    ],
                  ),
                ),
              ),
            ),
            if ((artwork.pageCount ?? 0) > 1)
              Positioned(
                top: 12,
                right: 10,
                child: IgnorePointer(
                  child: Container(
                    key: ValueKey('ranking-pages-${artwork.id}'),
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: const Color(0x3D000000),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppGlyphIcon(
                          AppGlyph.copy,
                          size: 9,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${artwork.pageCount}',
                          style: const TextStyle(
                            fontSize: 9,
                            height: 16 / 9,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return Semantics(
      label: description,
      button: true,
      onTap: open,
      child: InkWell(
        key: ValueKey('artwork-open-${artwork.id}'),
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Text(
                  position.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    // Keep covers aligned as the position changes from 10 to 11.
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontSize: 20,
                    letterSpacing: 0.35,
                    height: 24 / 20,
                    fontWeight: FontWeight.w700,
                    color: position < 4
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  key: ValueKey('ranking-thumb-${artwork.id}'),
                  width: 64,
                  height: 64,
                  child: ArtworkImage(
                    artwork: artwork,
                    minDecodeWidth: 192,
                    compactPlaceholder: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 15, bottom: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleText(overlay: false),
                      const SizedBox(height: 4),
                      author(overlay: false),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              stats,
            ],
          ),
        ),
      ),
    );
  }
}

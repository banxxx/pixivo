import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';

import '../../artworks/application/bookmark_controller.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';

/// A position in the permitted source list, never an inferred official rank.
class RankingArtworkRow extends ConsumerWidget {
  const RankingArtworkRow({
    required this.artwork,
    required this.position,
    required this.mode,
    super.key,
  });
  final Artwork artwork;
  final int position;
  final RankingMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final featured = position == 1;
    final title = artwork.title.isEmpty ? l.untitledArtwork : artwork.title;
    final artist = artwork.artist.name.trim().isEmpty
        ? l.unknownArtist
        : artwork.artist.name;
    final bookmark = ref.watch(bookmarkProvider(artwork.id));
    final count = bookmark.hasSnapshot
        ? bookmark.bookmarkCount
        : artwork.bookmarkCount;
    final authorId = artwork.artist.id;
    final VoidCallback? openArtist = authorId == null || authorId.trim().isEmpty
        ? null
        : () => context.push('/artists/${Uri.encodeComponent(authorId)}');
    void open() => context.push('/artworks/${Uri.encodeComponent(artwork.id)}');
    final tagLabels = artwork.tags
        .take(2)
        .map((t) => '#${t.translatedName ?? t.name}')
        .join(' ');
    final tags = [
      tagLabels,
      if (artwork.isAiGenerated) l.latestOnlyAiTab,
    ].where((s) => s.isNotEmpty).join(' · ');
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
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    color: overlay ? Colors.white : colors.onSurfaceVariant,
                  ),
                ),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    tags,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: overlay ? Colors.white : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    Widget stats({required bool overlay}) => SizedBox(
      width: 48,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArtworkBookmarkControl(
            artwork: artwork,
            cardStyle: true,
            overlay: overlay,
          ),
          if (count != null)
            Semantics(
              label: l.latestBookmarkCount(count),
              excludeSemantics: true,
              child: Text(
                NumberFormat.compact(locale: l.localeName).format(count),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  height: 12 / 10,
                  color: overlay ? Colors.white : colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
    Widget titleText({required bool overlay}) => Text(
      title,
      maxLines: scale > 1.3 ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: overlay ? 17 : 14,
        height: overlay ? 25 / 17 : 20 / 14,
        fontWeight: FontWeight.w600,
        color: overlay ? Colors.white : colors.onSurface,
      ),
    );
    final description = l.rankingListPosition(position, title);
    if (featured) {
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
                      colors: mode == RankingMode.week
                          ? const [Color(0xA617181A), Color(0xA617181A)]
                          : const [Color(0x990B0C0E), Color(0xD90B0C0E)],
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
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              key: ValueKey('ranking-first-${artwork.id}'),
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 20,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                l.rankingFirstItem,
                                style: TextStyle(
                                  fontSize: 9,
                                  height: 14 / 9,
                                  fontWeight: FontWeight.w700,
                                  color: colors.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            titleText(overlay: true),
                            author(overlay: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      stats(overlay: true),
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
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x3D000000),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppGlyphIcon(
                          AppGlyph.layers,
                          size: 8,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: math.max(
                  27,
                  position.toString().padLeft(2, '0').length * 14 * scale,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    position.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 20,
                      height: 24 / 20,
                      fontWeight: FontWeight.w700,
                      color: position < 4
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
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
                    compactPlaceholder: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleText(overlay: false), author(overlay: false)],
                ),
              ),
              const SizedBox(width: 4),
              stats(overlay: false),
            ],
          ),
        ),
      ),
    );
  }
}

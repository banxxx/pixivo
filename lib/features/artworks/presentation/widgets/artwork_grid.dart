import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_layout.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../artists/presentation/artist_avatar.dart';
import '../../../content_control/application/content_control_providers.dart';
import '../../../content_control/application/demo_blocks.dart';
import '../../../content_control/presentation/artwork_gate_card.dart';
import '../../../settings/application/app_preferences_provider.dart';
import '../../../settings/domain/artwork_display_preferences.dart';
import '../../domain/artwork.dart';
import 'artwork_bookmark_control.dart';
import 'artwork_image.dart';

int artworkGridColumns(
  double availableWidth,
  double textScale, {
  double? windowWidth,
  ArtworkDisplayPreferences preferences = const ArtworkDisplayPreferences(),
}) => preferences.effectiveColumns(
  windowWidth: windowWidth ?? availableWidth,
  availableWidth: availableWidth,
  textScale: textScale,
);

class ArtworkGrid extends ConsumerStatefulWidget {
  const ArtworkGrid({
    required this.artworks,
    this.selectedIds,
    this.onSelectionChanged,
    this.selectionEnabled = true,
    this.cardBuilder,
    super.key,
  });
  final List<Artwork> artworks;
  final Set<String>? selectedIds;
  final ValueChanged<String>? onSelectionChanged;
  final bool selectionEnabled;
  final Widget Function(Artwork)? cardBuilder;

  @override
  ConsumerState<ArtworkGrid> createState() => _ArtworkGridState();
}

class _ArtworkGridState extends ConsumerState<ArtworkGrid> {
  final _keys = <String, GlobalKey>{};
  final _idsForKey = <Key, String>{};
  Object? _layout;
  int _anchorGeneration = 0;
  int _columns = 2;

  void _retainVisibleAnchor() {
    final generation = ++_anchorGeneration;
    for (final artwork in widget.artworks) {
      final itemContext = _keys[artwork.id]?.currentContext;
      final box = itemContext?.findRenderObject();
      final viewport = itemContext
          ?.findAncestorRenderObjectOfType<RenderViewport>();
      final position = itemContext == null
          ? null
          : Scrollable.maybeOf(itemContext)?.position;
      if (box is! RenderBox ||
          !box.hasSize ||
          viewport == null ||
          !viewport.hasSize ||
          position == null) {
        continue;
      }
      // At the top, keep new accessibility notices visible instead of scrolling
      // past them to maintain the first image's previous screen coordinate.
      if (position.pixels <= position.minScrollExtent + .5) return;
      final viewportTop = viewport.localToGlobal(Offset.zero).dy;
      final top = box.localToGlobal(Offset.zero).dy - viewportTop;
      if (top + box.size.height <= 0 || top >= viewport.size.height) continue;
      // Preserve the visible fraction of a partially clipped card when its
      // image becomes shorter. A fixed negative pixel offset could hide it.
      final clippedFraction = top < 0 ? top / box.size.height : null;
      void restore(int estimatesLeft) {
        if (!mounted ||
            generation != _anchorGeneration ||
            !position.hasPixels ||
            !viewport.attached) {
          return;
        }
        final current = _keys[artwork.id]?.currentContext?.findRenderObject();
        if (current is! RenderBox || !current.attached || !current.hasSize) {
          // A large width change can move the anchor outside masonry's cache.
          // Use the nearest mounted card to bring it into the cache, then make
          // the exact geometry correction on the next frame. Never refetch.
          if (estimatesLeft == 0) return;
          final anchorIndex = widget.artworks.indexWhere(
            (a) => a.id == artwork.id,
          );
          if (anchorIndex < 0) return;
          RenderBox? nearest;
          var nearestIndex = 0, distance = widget.artworks.length + 1;
          for (var i = 0; i < widget.artworks.length; i++) {
            final candidate = _keys[widget.artworks[i].id]?.currentContext
                ?.findRenderObject();
            if (candidate is RenderBox &&
                candidate.attached &&
                candidate.hasSize &&
                (i - anchorIndex).abs() < distance) {
              nearest = candidate;
              nearestIndex = i;
              distance = (i - anchorIndex).abs();
            }
          }
          if (nearest == null) return;
          final estimatedTop =
              nearest.localToGlobal(Offset.zero).dy -
              viewport.localToGlobal(Offset.zero).dy +
              (anchorIndex - nearestIndex) /
                  _columns *
                  (nearest.size.height + 12);
          final target = clippedFraction == null
              ? top
              : clippedFraction * nearest.size.height;
          final offset = (position.pixels + estimatedTop - target).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          );
          if ((offset - position.pixels).abs() <= .5) return;
          position.jumpTo(offset);
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => restore(estimatesLeft - 1),
          );
          return;
        }
        final now =
            current.localToGlobal(Offset.zero).dy -
            viewport.localToGlobal(Offset.zero).dy;
        final target = clippedFraction == null
            ? top
            : clippedFraction * current.size.height;
        final offset = (position.pixels + now - target).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        if ((offset - position.pixels).abs() > .5) position.jumpTo(offset);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) => restore(2));
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(artworkDisplayPreferencesProvider);
    final windowWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final layout = (
      windowWidth,
      textScale,
      preferences.compactColumns,
      preferences.expandedColumns,
      preferences.pureImages,
      preferences.showTitle,
      preferences.showAuthor,
      preferences.showBookmark,
      preferences.infoPosition,
      preferences.typePosition,
    );
    if (_layout != null && _layout != layout) _retainVisibleAnchor();
    _layout = layout;
    final indexes = {
      for (var i = 0; i < widget.artworks.length; i++) widget.artworks[i].id: i,
    };
    _keys.removeWhere((id, key) {
      if (indexes.containsKey(id)) return false;
      _idsForKey.remove(key);
      return true;
    });
    return SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: AppLayout.of(context).pageInset,
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = artworkGridColumns(
            constraints.crossAxisExtent,
            MediaQuery.textScalerOf(context).scale(13) / 13,
            windowWidth: windowWidth,
            preferences: preferences,
          );
          _columns = columns;
          return SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: columns == preferences.preferredColumns(windowWidth)
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          context.l10n.displayEffectiveColumns(columns),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
              ),
              // Preserve masonry state and then correct its cache-origin drift
              // against the actual visible artwork, without touching feed data.
              SliverMasonryGrid(
                // Masonry 0.7 caches leading extents by column count. A width
                // change with the same count leaves those extents stale, so
                // rebuild its geometry while retaining our viewport anchor.
                key: ValueKey(constraints.crossAxisExtent),
                gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                ),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final artwork = widget.artworks[index];
                    final key = _keys.putIfAbsent(artwork.id, GlobalKey.new);
                    _idsForKey[key] = artwork.id;
                    return KeyedSubtree(
                      key: key,
                      child: widget.cardBuilder != null
                          ? KeyedSubtree(
                              key: ValueKey(artwork.id),
                              child: widget.cardBuilder!(artwork),
                            )
                          : ArtworkCard(
                              key: ValueKey(artwork.id),
                              artwork: artwork,
                              selected: widget.selectedIds?.contains(
                                artwork.id,
                              ),
                              onSelectionChanged: widget.selectionEnabled
                                  ? () => widget.onSelectionChanged?.call(
                                      artwork.id,
                                    )
                                  : null,
                            ),
                    );
                  },
                  childCount: widget.artworks.length,
                  findChildIndexCallback: (key) => indexes[_idsForKey[key]],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ArtworkCard extends ConsumerWidget {
  const ArtworkCard({
    required this.artwork,
    this.selected,
    this.onSelectionChanged,
    this.showAiBadge = false,
    this.showBlockedBadge = false,
    this.bottomSpacing = 4,
    this.showMotionIndicator = false,
    this.preserveAspectRatio = false,
    this.typeBadgeForeground = Colors.white,
    this.typeBadgeBackground,
    super.key,
  });
  final Artwork artwork;
  final bool? selected;
  final VoidCallback? onSelectionChanged;
  final bool showAiBadge, showMotionIndicator, showBlockedBadge;
  final double bottomSpacing;
  final Color typeBadgeForeground;
  final Color? typeBadgeBackground;
  final bool preserveAspectRatio;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) =>
        _buildCard(context, ref, constraints.maxWidth),
  );

  Widget _buildCard(BuildContext context, WidgetRef ref, double cardWidth) {
    final p = ref.watch(artworkDisplayPreferencesProvider);
    final gate = ref.watch(artworkContentGateProvider(artwork));
    if (gate == ArtworkContentGate.localRule ||
        gate == ArtworkContentGate.muted) {
      return ArtworkGateCard(
        artwork: artwork,
        bottomSpacing: bottomSpacing,
        gate: gate!,
        preferences: p,
        preserveAspectRatio: preserveAspectRatio,
        selected: selected,
        onSelectionChanged: onSelectionChanged,
      );
    }
    final title = artwork.title.isEmpty
        ? context.l10n.untitledArtwork
        : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? context.l10n.unknownArtist
        : artwork.artist.name;
    final blocked = ref.watch(artistBlockedProvider(artwork.artist.id));
    final blockedBadge =
        blocked &&
        showBlockedBadge &&
        !p.pureImages &&
        p.typePosition != ArtworkTypePosition.inside &&
        selected == null;
    final artist = blocked && !blockedBadge
        ? context.l10n.blockDemoAuthor(artistName)
        : artistName;
    final selecting = selected != null;
    final showTitle = !p.pureImages && p.showTitle;
    final showAuthor = !p.pureImages && p.showAuthor;
    final showBookmark = !p.pureImages && p.showBookmark && !selecting;
    final typeBelow =
        !p.pureImages && p.typePosition == ArtworkTypePosition.below;
    final inside = p.infoPosition == ArtworkInfoPosition.inside;
    final generated = showAiBadge && artwork.isAiGenerated;
    final type = generated
        ? context.l10n.latestAiBadge
        : switch (artwork.kind) {
            ArtworkKind.illustration => context.l10n.illustrations,
            ArtworkKind.manga => context.l10n.manga,
            ArtworkKind.ugoira => context.l10n.displayAnimation,
            ArtworkKind.unknown => null,
          };
    final scale = MediaQuery.textScalerOf(context);
    final separateType =
        typeBelow &&
        type != null &&
        showTitle &&
        !inside &&
        cardWidth < 140 * scale.scale(13) / 13;
    final textTitleHeight = showTitle ? scale.scale(13) * 17 / 13 : 0.0;
    final badgeHeight = scale.scale(9) * 13 / 9 + 3;
    final titleHeight = separateType
        ? badgeHeight + 6 + textTitleHeight
        : math.max(
            textTitleHeight,
            typeBelow && type != null && !inside ? badgeHeight : 0.0,
          );
    final authorHeight = math.max(20.0, scale.scale(11) * 16 / 11);
    final hasOutsideRow = !inside && (showAuthor || showBookmark);
    final outsideTitle = !inside
        ? titleHeight
        : typeBelow && type != null
        ? badgeHeight
        : 0.0;
    final outsideBody = hasOutsideRow ? authorHeight : 0.0;
    final outsideGap = outsideTitle > 0 && outsideBody > 0 ? 6.0 : 0.0;
    final outsideHeight = outsideTitle + outsideGap + outsideBody;
    final colors = Theme.of(context).colorScheme;
    void open() => context.push('/artworks/${artwork.id}');
    final VoidCallback? activate = selecting ? onSelectionChanged : open;

    Widget titleText({required bool overlay}) => Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        height: 17 / 13,
        fontWeight: FontWeight.w500,
        color: overlay ? Colors.white : colors.onSurface,
      ),
    );
    Widget titleRow({required bool overlay, required bool badge}) => InkWell(
      onTap: activate,
      child: separateType && badge
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TypeBadge(
                  label: type,
                  generated: generated,
                  foreground: typeBadgeForeground,
                  background: typeBadgeBackground,
                ),
                const SizedBox(height: 6),
                titleText(overlay: overlay),
              ],
            )
          : Row(
              children: [
                if (badge && type != null) ...[
                  _TypeBadge(
                    label: type,
                    generated: generated,
                    foreground: typeBadgeForeground,
                    background: typeBadgeBackground,
                  ),
                  if (showTitle) const SizedBox(width: 6),
                ],
                if (showTitle) Expanded(child: titleText(overlay: overlay)),
              ],
            ),
    );
    final VoidCallback? openArtist = selecting
        ? onSelectionChanged
        : artwork.artist.id == null || artwork.artist.id!.trim().isEmpty
        ? null
        : () => context.push(
            '/artists/${Uri.encodeComponent(artwork.artist.id!)}',
          );
    Widget authorAction({required bool overlay}) => Semantics(
      label: artist,
      button: true,
      excludeSemantics: true,
      onTap: openArtist,
      enabled: openArtist != null,
      child: InkWell(
        key: ValueKey('artwork-artist-${artwork.id}'),
        onTap: openArtist,
        child: Align(
          alignment: Alignment.bottomLeft,
          child: SizedBox(
            height: authorHeight,
            child: Row(
              children: [
                ArtistAvatar(artist: artwork.artist, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      color: overlay
                          ? const Color(0xE6FFFFFF)
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final insideTitleHeight = textTitleHeight;
    final insideAuthorHeight = showAuthor || showBookmark ? authorHeight : 0.0;
    final insideGap = insideTitleHeight > 0 && insideAuthorHeight > 0
        ? 6.0
        : 0.0;
    final insideHeight = insideTitleHeight + insideAuthorHeight + insideGap;
    final pages = !p.pureImages && (artwork.pageCount ?? 0) > 1;
    final foreground = Stack(
      children: [
        if (!p.pureImages &&
            showMotionIndicator &&
            artwork.kind == ArtworkKind.ugoira)
          const Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x80000000),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 42,
                    child: Icon(
                      Icons.play_arrow_outlined,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!p.pureImages && inside && insideHeight > 0) ...[
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                height: math.max(100, insideHeight + 54),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x000B0C0E),
                      Color(0x940B0C0E),
                      Color(0xF20B0C0E),
                    ],
                    stops: [0, .52, 1],
                  ),
                ),
              ),
            ),
          ),
          if (showAuthor)
            Positioned(
              left: 10,
              right: showBookmark ? 58 : 10,
              bottom: 12,
              height: math.max(48, authorHeight),
              child: authorAction(overlay: true),
            ),
          if (showTitle)
            Positioned(
              left: 10,
              right: showBookmark ? 58 : 10,
              bottom: 12 + insideAuthorHeight + insideGap,
              height: insideTitleHeight,
              child: titleRow(overlay: true, badge: false),
            ),
          if (showBookmark)
            Positioned(
              right: 9,
              bottom: 14,
              width: 48,
              height: 48,
              child: ArtworkBookmarkControl(
                artwork: artwork,
                cardStyle: true,
                overlay: true,
                alignment: Alignment.bottomRight,
              ),
            ),
        ],
        if (!p.pureImages &&
            p.typePosition == ArtworkTypePosition.inside &&
            type != null)
          Positioned(
            top: 8,
            left: selecting ? 44 : 8,
            child: IgnorePointer(
              child: _TypeBadge(
                label: type,
                generated: generated,
                foreground: typeBadgeForeground,
                background: typeBadgeBackground,
              ),
            ),
          ),
        if (blockedBadge)
          Positioned(
            top: 8,
            left: 8,
            right: pages ? 54 : 8,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  key: ValueKey('blocked-author-${artwork.id}'),
                  constraints: const BoxConstraints(minWidth: 58),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6C453),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    context.l10n.blockDemoBadge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF3D2C00),
                      fontSize: 9,
                      height: 13 / 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (pages)
          Positioned(
            right: 6,
            top: 6,
            child: IgnorePointer(
              child: _PageBadge(
                key: ValueKey('artwork-pages-${artwork.id}'),
                count: artwork.pageCount!,
              ),
            ),
          ),
      ],
    );
    return Material(
      color: colors.surface,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: selecting
                    ? ValueKey('bookmark-select-${artwork.id}')
                    : ValueKey('artwork-open-${artwork.id}'),
                onTap: activate,
                child: Semantics(
                  label: context.l10n.artworkCardDescription(title, artist),
                  button: true,
                  selected: selected,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppLayout.of(context).imageRadius,
                    ),
                    child: AspectRatio(
                      aspectRatio: preserveAspectRatio
                          ? artwork.size?.aspectRatio ?? 1.0
                          : (artwork.size?.aspectRatio ?? 1.0).clamp(.72, 1.5),
                      child: ArtworkImage(
                        artwork: artwork,
                        fit: preserveAspectRatio
                            ? BoxFit.contain
                            : BoxFit.cover,
                        foreground: foreground,
                      ),
                    ),
                  ),
                ),
              ),
              if (outsideHeight > 0)
                SizedBox(height: 8 + outsideHeight + bottomSpacing),
              if (outsideHeight == 0 && (p.pureImages || inside))
                SizedBox(height: bottomSpacing),
            ],
          ),
          if (!inside && showAuthor)
            Positioned(
              left: 0,
              right: showBookmark ? 48 : 0,
              bottom: bottomSpacing,
              height: math.max(48, authorHeight),
              child: authorAction(overlay: false),
            ),
          if (!inside && showBookmark)
            Positioned(
              right: 0,
              bottom: bottomSpacing,
              width: 48,
              height: 48,
              child: ArtworkBookmarkControl(
                artwork: artwork,
                cardStyle: true,
                alignment: Alignment.bottomRight,
                iconPadding: EdgeInsets.only(bottom: (authorHeight - 14) / 2),
              ),
            ),
          // The title's own action wins where compact rows and expanded hit areas meet.
          if (outsideTitle > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomSpacing + outsideBody + outsideGap,
              height: outsideTitle,
              child: inside
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: _TypeBadge(
                        label: type!,
                        generated: generated,
                        foreground: typeBadgeForeground,
                        background: typeBadgeBackground,
                      ),
                    )
                  : titleRow(overlay: false, badge: typeBelow),
            ),
          if (selecting)
            Positioned(
              top: 6,
              left: 6,
              child: IgnorePointer(
                child: Material(
                  color: colors.surface,
                  shape: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      selected! ? Icons.check_circle : Icons.circle_outlined,
                      color: selected!
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({
    required this.label,
    this.generated = false,
    this.foreground = Colors.white,
    this.background,
  });
  final String label;
  final bool generated;
  final Color foreground;
  final Color? background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(5, 1, 5, 2),
    decoration: BoxDecoration(
      color: generated
          ? (Theme.of(context).brightness == Brightness.light
                ? const Color(0xFFEAF0FF)
                : background ?? Theme.of(context).colorScheme.primaryContainer)
          : const Color(0xFFF6C453),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9,
        height: 13 / 9,
        fontWeight: generated ? FontWeight.w600 : FontWeight.w400,
        color: generated
            ? (Theme.of(context).brightness == Brightness.light
                  ? const Color(0xFF2F6BFF)
                  : foreground)
            : foreground,
      ),
    ),
  );
}

class _PageBadge extends StatelessWidget {
  const _PageBadge({required this.count, super.key});
  final int count;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.displayPageCount(count),
    child: ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: 28, minHeight: 16),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0x3D000000),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppGlyphIcon(AppGlyph.copy, size: 9, color: Colors.white),
            const SizedBox(width: 2),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 9,
                height: 11 / 9,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

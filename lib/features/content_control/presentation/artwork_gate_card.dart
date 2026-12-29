import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_layout.dart';
import '../../../shared/widgets/artwork_selection_mark.dart';
import '../../artworks/domain/artwork.dart';
import '../../settings/domain/artwork_display_preferences.dart';
import '../application/content_control_providers.dart';
import 'artwork_content_guard.dart';

/// A rule placeholder contains no artwork image, author image or original title.
class ArtworkGateCard extends StatelessWidget {
  const ArtworkGateCard({
    required this.artwork,
    required this.gate,
    required this.preferences,
    required this.preserveAspectRatio,
    this.bottomSpacing = 4,
    this.selected,
    this.onSelectionChanged,
    super.key,
  });
  final Artwork artwork;
  final ArtworkContentGate gate;
  final ArtworkDisplayPreferences preferences;
  final bool preserveAspectRatio;
  final double bottomSpacing;
  final bool? selected;
  final VoidCallback? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final local = gate == ArtworkContentGate.localRule;
    final badge = local ? l.contentLocalBadge : l.contentMutedBadge;
    final title = local ? l.contentLocalTitle : l.contentMutedTitle;
    final note = local ? l.contentLocalNote : l.contentMutedNote;
    final selecting = selected != null;
    final VoidCallback? open = selecting
        ? onSelectionChanged
        : () => context.push('/artworks/${artwork.id}');
    final p = preferences;
    return Material(
      key: ValueKey('content-card-${artwork.id}'),
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              InkWell(
                key: ValueKey(
                  '${selecting ? 'bookmark-select' : 'artwork-open'}-${artwork.id}',
                ),
                onTap: open,
                child: Semantics(
                  label: title,
                  button: true,
                  selected: selected,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppLayout.of(context).imageRadius,
                    ),
                    child: AspectRatio(
                      aspectRatio: preserveAspectRatio
                          ? artwork.size?.aspectRatio ?? 1
                          : (artwork.size?.aspectRatio ?? 1).clamp(.72, 1.5),
                      child: IgnorePointer(
                        ignoring: selecting,
                        child: ArtworkContentGuard(
                          artwork: artwork,
                          cardStyle: true,
                          allowReveal: !selecting,
                          child: const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (selecting)
                Positioned(
                  top: 7,
                  left: 7,
                  child: ArtworkSelectionMark(selected: selected!),
                ),
            ],
          ),
          if (!p.pureImages && p.showTitle) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: local
                        ? colors.surfaceContainerHighest
                        : colors.brightness == Brightness.dark
                        ? const Color(0xFF3B232B)
                        : const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 9,
                        height: 13 / 9,
                        color: local
                            ? colors.onSurfaceVariant
                            : colors.brightness == Brightness.dark
                            ? const Color(0xFFFF9AA1)
                            : const Color(0xFFC92A2A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 17 / 13,
                      fontWeight: FontWeight.w500,
                      color: local ? colors.onSurfaceVariant : colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (!p.pureImages && p.showAuthor) ...[
            const SizedBox(height: 6),
            Text(
              note,
              style: TextStyle(
                fontSize: 11,
                height: 16 / 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: bottomSpacing),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork.dart';
import '../../artworks/application/bookmark_controller.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../../shared/widgets/app_glyph.dart';

/// Metadata comes from the artwork; absent statistics are omitted, never zeroed.
class LatestArtworkCard extends ConsumerWidget {
  const LatestArtworkCard({
    required this.artwork,
    required this.now,
    super.key,
  });
  final Artwork artwork;
  final DateTime now;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pure = ref.watch(artworkDisplayPreferencesProvider).pureImages;
    final bookmark = ref.watch(bookmarkProvider(artwork.id));
    final bookmarkCount = bookmark.hasSnapshot
        ? bookmark.bookmarkCount
        : artwork.bookmarkCount;
    final locale = context.l10n.localeName;
    String countLabel(int count) =>
        (count >= 10000
                ? NumberFormat.compact(locale: locale)
                : NumberFormat.decimalPattern(locale))
            .format(count);
    final time = artwork.createdAt;
    final age = time == null ? null : now.difference(time);
    final timeLabel = age == null || age.isNegative
        ? null
        : age.inDays > 0
        ? context.l10n.latestDaysAgo(age.inDays)
        : age.inHours > 0
        ? context.l10n.latestHoursAgo(age.inHours)
        : context.l10n.latestJustNow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArtworkCard(
          artwork: artwork,
          showAiBadge: true,
          showMotionIndicator: true,
          typeBadgeForeground: const Color(0xFF3D2C00),
        ),
        if (!pure &&
            (timeLabel != null ||
                bookmarkCount != null ||
                artwork.viewCount != null))
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontSize: 10,
                height: 14 / 10,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  if (bookmarkCount case final count?)
                    Semantics(
                      label: context.l10n.latestBookmarkCount(count),
                      excludeSemantics: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppGlyphIcon(AppGlyph.heartOutline, size: 12),
                          const SizedBox(width: 3),
                          Text(countLabel(count)),
                        ],
                      ),
                    ),
                  if (artwork.viewCount case final count?)
                    Semantics(
                      label: context.l10n.latestViewCount(count),
                      excludeSemantics: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.visibility_outlined, size: 12),
                          const SizedBox(width: 3),
                          Text(countLabel(count)),
                        ],
                      ),
                    ),
                  if (timeLabel != null) Text(timeLabel),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

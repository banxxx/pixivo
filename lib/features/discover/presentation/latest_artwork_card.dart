import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork.dart';
import '../../artworks/application/bookmark_controller.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../settings/domain/artwork_display_preferences.dart';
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
    final preferences = ref.watch(artworkDisplayPreferencesProvider);
    final inside = preferences.infoPosition == ArtworkInfoPosition.inside;
    final gate = ref.watch(artworkContentGateProvider(artwork));
    final hidden =
        preferences.pureImages ||
        gate == ArtworkContentGate.muted ||
        gate == ArtworkContentGate.localRule;
    final interactive = preferences.showBookmark && !inside;
    final besideAuthor = !inside && preferences.showAuthor;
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
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasStats =
        !hidden &&
        (interactive ||
            (!besideAuthor && timeLabel != null) ||
            bookmarkCount != null ||
            artwork.viewCount != null);
    Widget statistic(int count, {required bool views}) => Semantics(
      label: views
          ? context.l10n.latestViewCount(count)
          : context.l10n.latestBookmarkCount(count),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppGlyphIcon(
            views ? AppGlyph.eyeOutline : AppGlyph.heartOutline,
            size: 12,
            color: secondary,
          ),
          const SizedBox(width: 3),
          Flexible(child: Text(countLabel(count))),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArtworkCard(
          artwork: artwork,
          presentation: ArtworkCardPresentation.latest,
          authorTime: besideAuthor ? timeLabel : null,
          bottomSpacing: hasStats ? 0 : 16,
          showAiBadge: true,
          showMotionIndicator: true,
          typeBadgeForeground: const Color(0xFF3D2C00),
        ),
        if (hasStats)
          Padding(
            padding: interactive
                ? EdgeInsets.zero
                : const EdgeInsets.only(top: 6, bottom: 12),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(fontSize: 10, height: 14 / 10, color: secondary),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: interactive ? 0 : 10,
                runSpacing: 4,
                children: [
                  if (interactive)
                    ArtworkBookmarkControl(artwork: artwork, latestStyle: true)
                  else if (bookmarkCount case final count?)
                    statistic(count, views: false),
                  if (artwork.viewCount case final count?)
                    Padding(
                      padding: interactive
                          ? ArtworkBookmarkControl.latestSpacing
                          : EdgeInsets.zero,
                      child: statistic(count, views: true),
                    ),
                  if (!besideAuthor && timeLabel != null)
                    Padding(
                      padding: interactive
                          ? ArtworkBookmarkControl.latestSpacing.add(
                              const EdgeInsets.only(left: 10),
                            )
                          : EdgeInsets.zero,
                      child: Text(timeLabel),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

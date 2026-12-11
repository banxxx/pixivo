import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_loading.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/domain/artwork_display_preferences.dart';

/// Match the user's actual grid settings while first-page metadata is pending.
class HomeArtworkSkeleton extends ConsumerWidget {
  const HomeArtworkSkeleton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(artworkDisplayPreferencesProvider);
    return AppSkeleton(
      label: context.l10n.artworkListLoading,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, c) {
            final columns = artworkGridColumns(
              c.maxWidth,
              MediaQuery.textScalerOf(context).scale(13) / 13,
              windowWidth: MediaQuery.sizeOf(context).width,
              preferences: prefs,
            );
            final width = (c.maxWidth - (columns - 1) * 12) / columns;
            final showInfo =
                !prefs.pureImages &&
                prefs.infoPosition == ArtworkInfoPosition.below;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        for (var row = 0; row < 3; row++) ...[
                          if (row > 0) const SizedBox(height: 12),
                          AppSkeletonBlock(
                            key: ValueKey('home-skeleton-image-$col-$row'),
                            width: double.infinity,
                            height:
                                width *
                                [150 / 173, 170 / 173, 180 / 173][(col + row) %
                                    3],
                            radius: 8,
                          ),
                          if (showInfo && prefs.showTitle) ...[
                            const SizedBox(height: 8),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: AppSkeletonBlock(width: 110, height: 10),
                            ),
                            const SizedBox(height: 6),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: AppSkeletonBlock(width: 68, height: 8),
                            ),
                          ],
                          if (showInfo && prefs.showAuthor) ...[
                            const SizedBox(height: 6),
                            const Row(
                              children: [
                                AppSkeletonBlock(
                                  width: 20,
                                  height: 20,
                                  radius: 10,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: AppSkeletonBlock(width: 64, height: 8),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

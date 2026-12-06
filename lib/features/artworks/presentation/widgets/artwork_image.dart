import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/application/app_preferences_provider.dart';
import '../../../settings/domain/app_preferences.dart';

import '../../domain/artwork.dart';
import '../../domain/artwork_page.dart';
import '../artwork_image_source.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../content_control/presentation/artwork_content_guard.dart';

export '../artwork_image_source.dart' show ArtworkImageUsage;

class ArtworkImage extends ConsumerWidget {
  const ArtworkImage({
    required this.artwork,
    this.page,
    this.fit = BoxFit.cover,
    this.usage = ArtworkImageUsage.thumbnail,
    super.key,
  });

  final Artwork artwork;
  final ArtworkPage? page;
  final BoxFit fit;
  final ArtworkImageUsage usage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final images = page?.images ?? artwork.images;
    final size = page == null || page!.index == 0
        ? page?.size ?? artwork.size
        : page!.size;
    return ArtworkContentGuard(
      artwork: artwork,
      child: AppImage(
        uri: selectArtworkImage(
          images,
          usage:
              usage == ArtworkImageUsage.thumbnail &&
                  ref.watch(
                        appPreferencesProvider.select(
                          (s) => s.value.listQuality,
                        ),
                      ) ==
                      ListImageQuality.large
              ? ArtworkImageUsage.detail
              : usage,
        ),
        sourceWidth: size?.width,
        fit: fit,
      ),
    );
  }
}

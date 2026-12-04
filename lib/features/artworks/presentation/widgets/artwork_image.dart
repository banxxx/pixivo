import 'package:material_ui/material_ui.dart';

import '../../domain/artwork.dart';
import '../../domain/artwork_page.dart';
import '../artwork_image_source.dart';
import '../../../../shared/widgets/app_image.dart';

export '../artwork_image_source.dart' show ArtworkImageUsage;

class ArtworkImage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final images = page?.images ?? artwork.images;
    final size = page == null || page!.index == 0
        ? page?.size ?? artwork.size
        : page!.size;
    return AppImage(
      uri: selectArtworkImage(images, usage: usage),
      sourceWidth: size?.width,
      fit: fit,
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../features/artworks/domain/artwork.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({required this.artwork, this.fit = BoxFit.cover, super.key});

  final Artwork artwork;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final decodeWidth =
            (logicalWidth * MediaQuery.devicePixelRatioOf(context))
                .ceil()
                .clamp(1, artwork.width);
        return Image.asset(
          artwork.assetPath,
          width: double.infinity,
          fit: fit,
          cacheWidth: decodeWidth,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) => const ColoredBox(
            color: AppColors.line,
            child: Center(child: Icon(Icons.broken_image_outlined)),
          ),
        );
      },
    );
  }
}

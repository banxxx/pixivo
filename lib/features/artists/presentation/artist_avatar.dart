import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/artist.dart';

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({
    required this.artist,
    this.size = 48,
    this.minDecodeWidth = 1,
    super.key,
  });

  final Artist artist;
  final double size;
  final int minDecodeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: IconTheme.merge(
        data: IconThemeData(size: size * .5),
        child: ClipOval(
          child: artist.avatarUrl != null
              ? AppImage(
                  uri: artist.avatarUrl,
                  minDecodeWidth: minDecodeWidth,
                  filterQuality:
                      minDecodeWidth > 1 && artist.avatarUrl?.scheme == 'asset'
                      ? FilterQuality.low
                      : FilterQuality.medium,
                  placeholderKind: AppImagePlaceholderKind.avatar,
                )
              : ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(child: Icon(Icons.person_outline)),
                ),
        ),
      ),
    );
  }
}

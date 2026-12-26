import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/artist.dart';

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({required this.artist, this.size = 48, super.key});

  final Artist artist;
  final double size;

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

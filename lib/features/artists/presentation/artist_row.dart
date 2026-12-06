import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/presentation/widgets/artwork_image.dart';
import '../domain/artist_preview.dart';
import 'artist_avatar.dart';
import 'artist_follow_button.dart';

class ArtistRow extends StatelessWidget {
  const ArtistRow({required this.preview, super.key});

  final ArtistPreview preview;

  @override
  Widget build(BuildContext context) {
    final artist = preview.artist;
    final id = artist.id;
    final name = artist.name.trim().isEmpty
        ? context.l10n.unknownArtist
        : artist.name;
    final works = preview.artworks.take(3).toList(growable: false);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('artist-entry-$id'),
            borderRadius: BorderRadius.circular(8),
            onTap: id == null || id.trim().isEmpty
                ? null
                : () => context.push('/artists/${Uri.encodeComponent(id)}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  ArtistAvatar(artist: artist),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (id != null) const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 60),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ArtistFollowButton(artist: artist),
            ),
          ),
          if (works.isNotEmpty) ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  for (var index = 0; index < works.length; index++) ...[
                    if (index > 0) const SizedBox(width: 6),
                    SizedBox.square(
                      dimension: (constraints.maxWidth - 12) / 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Semantics(
                          button: true,
                          label: works[index].title.trim().isEmpty
                              ? context.l10n.artistRowLabel
                              : context.l10n.artistRowLabel2(
                                  (works[index].title).toString(),
                                ),
                          child: InkWell(
                            onTap: () => context.push(
                              '/artworks/${Uri.encodeComponent(works[index].id)}',
                            ),
                            child: ArtworkImage(artwork: works[index]),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/presentation/widgets/artwork_image.dart';
import '../domain/artist_preview.dart';
import 'artist_avatar.dart';
import 'artist_follow_button.dart';

class ArtistRow extends StatelessWidget {
  const ArtistRow({required this.preview, this.compact = false, super.key});

  final ArtistPreview preview;
  final bool compact;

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
          if (compact)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: ValueKey('artist-entry-$id'),
                    onTap: id == null || id.trim().isEmpty
                        ? null
                        : () => context.push(
                            '/artists/${Uri.encodeComponent(id)}',
                          ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          ArtistAvatar(artist: artist, size: 44),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 20 / 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (preview.accountName
                                    case final account?) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '@$account',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 17 / 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: 0,
                  child: ArtistFollowButton(artist: artist, compact: true),
                ),
              ],
            )
          else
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
          if (!compact)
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
                    SizedBox(
                      width: (constraints.maxWidth - 12) / 3,
                      height: compact ? 84 : (constraints.maxWidth - 12) / 3,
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

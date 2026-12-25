import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artists/domain/artist_preview.dart';
import '../../artists/domain/artist_query.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artists/presentation/artist_follow_button.dart';
import '../../artists/presentation/artist_list_page.dart';
import 'search_empty_state.dart';
import 'search_result_chrome.dart';

class SearchArtistResults extends StatelessWidget {
  const SearchArtistResults({
    required this.word,
    required this.onEditWord,
    super.key,
  });
  final String word;
  final VoidCallback onEditWord;
  @override
  Widget build(BuildContext context) => ArtistListView(
    query: ArtistQuery.search(word),
    header: SearchResultMeta(
      label: context.l10n.searchArtistResultsFor(word),
      action: Tooltip(
        message: context.l10n.searchUserOrderHint,
        triggerMode: TooltipTriggerMode.longPress,
        child: Text(
          context.l10n.searchSortLatest,
          style: TextStyle(
            fontSize: 10,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ),
    emptyBuilder: (hasMore) => SearchEmptyState(
      title: context.l10n.artistListPageTitle3,
      partial: hasMore,
      onEditWord: onEditWord,
    ),
    itemBuilder: (_, item) => SearchArtistRow(preview: item),
  );
}

class SearchArtistRow extends StatelessWidget {
  const SearchArtistRow({required this.preview, super.key});
  final ArtistPreview preview;
  @override
  Widget build(BuildContext context) {
    final artist = preview.artist, colors = Theme.of(context).colorScheme;
    final name = artist.name.trim().isEmpty
        ? context.l10n.unknownArtist
        : artist.name;
    final large = MediaQuery.textScalerOf(context).scale(13) > 19;
    final entry = InkWell(
      key: ValueKey('artist-entry-${artist.id}'),
      onTap: artist.id?.trim().isNotEmpty == true
          ? () => context.push('/artists/${Uri.encodeComponent(artist.id!)}')
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Row(
          children: [
            ArtistAvatar(
              key: ValueKey('search-user-avatar-${artist.id}'),
              artist: artist,
              size: 52,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (preview.accountName?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 3),
                    Text(
                      '@${preview.accountName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final follow = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        widthFactor: 1,
        child: ArtistFollowButton(
          artist: artist,
          compact: true,
          paddedTapTarget: true,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        key: ValueKey('search-user-${artist.id}'),
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  entry,
                  Align(alignment: Alignment.centerRight, child: follow),
                ],
              )
            : Row(
                children: [
                  Expanded(child: entry),
                  const SizedBox(width: 10),
                  follow,
                ],
              ),
      ),
    );
  }
}

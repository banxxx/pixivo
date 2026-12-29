import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../novels/application/novel_providers.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../novels/domain/novel.dart';
import '../application/artist_browse_state.dart';
import 'artist_browse_chrome.dart';
import 'artist_novel_content.dart';
import 'following_timeline.dart';

class FollowingPage extends ConsumerWidget {
  const FollowingPage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtistBrowseTheme(
    child: _FollowingBody(
      key: ValueKey((initialVisibility, ref.watch(artistBrowseScopeProvider))),
      initialVisibility: initialVisibility,
    ),
  );
}

class _FollowingBody extends ConsumerStatefulWidget {
  const _FollowingBody({required this.initialVisibility, super.key});
  final BookmarkVisibility initialVisibility;
  @override
  ConsumerState<_FollowingBody> createState() => _FollowingBodyState();
}

class _FollowingBodyState extends ConsumerState<_FollowingBody> {
  late BookmarkVisibility _visibility = widget.initialVisibility;
  FollowingSection _section = FollowingSection.illustration;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Keep the common source alive across illustration/manga projections.
    final query = FeedQuery.following(visibility: _visibility);
    final source = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final state = projectArtistItems(
      source,
      (item) => _section == FollowingSection.manga
          ? item.kind == ArtworkKind.manga
          : item.kind != ArtworkKind.manga,
    );
    final novelQuery = NovelQuery(
      kind: NovelFeedKind.following,
      visibility: _visibility,
    );
    final content = _section == FollowingSection.novels
        ? ArtistNovelFeed(
            query: novelQuery,
            prefix: const [],
            itemBuilder: (context, item, previous) =>
                FollowingNovelEntry(novel: item, previous: previous),
            footer: const FollowingRecommendations(),
          )
        : ArtworkFeedView(
            state: state,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            scrollKey: const ValueKey('following-scroll'),
            scrollIdentity: (
              query,
              _section,
              controller,
              ref.watch(artistBrowseScopeProvider),
            ),
            slivers: [
              ArtworkFeedSliver(
                state: state,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                fillRemaining: false,
                emptyTitle: state.nextCursor == null
                    ? l.followingPageEmptyTitle
                    : l.artistNoLoadedMatches,
                emptyMessage: l.followingPageEmptyMessage,
                artworkSliver: SliverList.builder(
                  itemCount: state.items.length,
                  itemBuilder: (context, index) => FollowingArtworkEntry(
                    artwork: state.items[index],
                    previous: index == 0 ? null : state.items[index - 1],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: FollowingRecommendations()),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtistBrowseHeader(
              key: const ValueKey('following-header'),
              title: l.followingPageTitle,
              actions: [
                ArtistVisibilityButton(
                  key: const ValueKey('following-visibility'),
                  value: _visibility,
                  onChanged: (value) => setState(() => _visibility = value),
                ),
                IconButton(
                  key: const ValueKey('following-refresh'),
                  tooltip: l.refresh,
                  onPressed: _section == FollowingSection.novels
                      ? () => ref
                            .read(novelFeedProvider(novelQuery).notifier)
                            .refresh()
                      : controller.refresh,
                  icon: AppGlyphIcon(
                    AppGlyph.refresh,
                    size: 19,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            ArtistSectionTabs<FollowingSection>(
              key: const ValueKey('following-tabs'),
              values: FollowingSection.values,
              selected: _section,
              label: (section) => switch (section) {
                FollowingSection.illustration => l.illustrations,
                FollowingSection.manga => l.manga,
                FollowingSection.novels => l.novels,
              },
              keyFor: (section) => 'following-tab-${section.name}',
              onChanged: (value) => setState(() => _section = value),
            ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

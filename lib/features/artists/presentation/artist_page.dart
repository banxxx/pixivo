import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../content_control/presentation/artist_block_banner.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../../content_control/domain/official_mute.dart';
import '../../content_control/presentation/artist_mute_banner.dart';
import '../../novels/domain/novel.dart';
import '../application/artist_browse_state.dart';
import '../application/artist_providers.dart';
import 'artist_about.dart';
import 'artist_browse_chrome.dart';
import 'artist_failure_message.dart';
import 'artist_novel_content.dart';
import 'artist_profile_hero.dart';

class ArtistPage extends ConsumerWidget {
  const ArtistPage({
    required this.artistId,
    this.initialSection = ArtistSection.illustration,
    super.key,
  });
  final String artistId;
  final ArtistSection initialSection;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtistBrowseTheme(
    child: _ArtistBody(
      key: ValueKey((
        artistId,
        initialSection,
        ref.watch(artistBrowseScopeProvider),
      )),
      artistId: artistId,
      initialSection: initialSection,
    ),
  );
}

class _ArtistBody extends ConsumerStatefulWidget {
  const _ArtistBody({
    required this.artistId,
    required this.initialSection,
    super.key,
  });
  final String artistId;
  final ArtistSection initialSection;
  @override
  ConsumerState<_ArtistBody> createState() => _ArtistBodyState();
}

class _ArtistBodyState extends ConsumerState<_ArtistBody> {
  late ArtistSection _section = widget.initialSection;
  Future<void> _refreshDetail() async {
    ref.invalidate(artistDetailProvider(widget.artistId));
    try {
      await ref.read(artistDetailProvider(widget.artistId).future);
    } catch (_) {
      /* independent profile retry */
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (widget.artistId.trim().isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ArtistBrowseHeader(title: l.artistPageTitle),
              Expanded(
                child: PageMessage(
                  title: l.artistPageTitle2,
                  glyph: AppGlyph.userRound,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final now = ref.watch(followingClockProvider)();
    String? published(DateTime? date) {
      if (date == null || date.isAfter(now)) return null;
      final age = now.difference(date);
      if (age.inDays > 0) return l.latestDaysAgo(age.inDays);
      if (age.inHours > 0) return l.latestHoursAgo(age.inHours);
      return l.latestJustNow;
    }

    final detail = ref.watch(artistDetailProvider(widget.artistId));
    final profile = detail.asData?.value;
    final blocked = ref.watch(artistBlockedProvider(widget.artistId));
    final mute = ref.watch(officialMuteProvider);
    final muted = mute.value?.entries
        .where(
          (entry) =>
              entry.kind == OfficialMuteKind.artist &&
              entry.value == widget.artistId,
        )
        .firstOrNull;
    final prefix = <Widget>[
      SliverToBoxAdapter(
        child: detail.when(
          data: (value) => ArtistProfileHero(
            detail: value,
            statusBanner: blocked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (muted != null) ArtistMuteBanner(entry: muted),
                      ArtistBlockBanner(artist: value.artist),
                    ],
                  )
                : muted == null
                ? null
                : ArtistMuteBanner(entry: muted),
          ),
          loading: () => SafeArea(
            bottom: false,
            child: Column(
              children: [
                ArtistBrowseHeader(title: l.artistPageTitle),
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ],
            ),
          ),
          error: (error, _) => SafeArea(
            bottom: false,
            child: Column(
              children: [
                ArtistBrowseHeader(title: l.artistPageTitle),
                ArtistFailureMessage(
                  placement: MessagePlacement.section,
                  error: error,
                  onRetry: _refreshDetail,
                ),
              ],
            ),
          ),
        ),
      ),
      if (muted != null && profile == null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ArtistMuteBanner(entry: muted),
          ),
        ),
      SliverToBoxAdapter(
        child: ArtistSectionTabs<ArtistSection>(
          key: const ValueKey('artist-section-tabs'),
          values: ArtistSection.values,
          selected: _section,
          distribute: true,
          label: (section) => switch (section) {
            ArtistSection.illustration => l.illustrations,
            ArtistSection.manga => l.manga,
            ArtistSection.novels => l.novels,
            ArtistSection.bookmarks => l.bookmark,
            ArtistSection.about => l.artistAbout,
          },
          keyFor: (section) => 'artist-works-${section.name}',
          onChanged: (section) => setState(() => _section = section),
        ),
      ),
    ];
    Widget content;
    if (_section == ArtistSection.about) {
      content = RefreshIndicator(
        onRefresh: _refreshDetail,
        child: CustomScrollView(
          key: PageStorageKey(('artist-about', widget.artistId)),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...prefix,
            if (profile != null)
              SliverToBoxAdapter(
                child: ArtistAbout(key: ValueKey(profile), detail: profile),
              ),
          ],
        ),
      );
    } else if (_section == ArtistSection.novels) {
      content = ArtistNovelFeed(
        query: NovelQuery(kind: NovelFeedKind.artist, userId: widget.artistId),
        prefix: prefix,
        onRefreshProfile: _refreshDetail,
        total: profile?.novelCount,
      );
    } else {
      final query = _section == ArtistSection.bookmarks
          ? FeedQuery.bookmarks(userId: widget.artistId)
          : FeedQuery.artistWorks(
              artistId: widget.artistId,
              contentType: _section == ArtistSection.manga
                  ? ArtworkContentType.manga
                  : ArtworkContentType.illustration,
            );
      final feed = ref.watch(artworkFeedProvider(query)),
          ctl = ref.read(artworkFeedProvider(query).notifier);
      final headerNamesArtist =
          _section == ArtistSection.illustration &&
          profile != null &&
          profile.artist.id == widget.artistId &&
          profile.artist.name.trim().isNotEmpty;
      final total = switch (_section) {
        ArtistSection.manga => profile?.mangaCount,
        ArtistSection.bookmarks => profile?.publicBookmarkCount,
        _ => profile?.illustrationCount,
      };
      content = ArtworkFeedView(
        state: feed,
        onRefresh: () async {
          await Future.wait([_refreshDetail(), ctl.refresh()]);
        },
        onLoadMore: ctl.loadMore,
        scrollKey: PageStorageKey(('artist', widget.artistId, _section)),
        scrollIdentity: (query, ctl, ref.watch(artistBrowseScopeProvider)),
        slivers: [
          ...prefix,
          ArtworkFeedSliver(
            state: feed,
            artworkSliver: ArtworkGrid(
              artworks: feed.items,
              cardBuilder: (artwork) => ArtworkCard(
                artwork: artwork,
                authorInHeader:
                    headerNamesArtist && artwork.artist.id == widget.artistId,
                blockedAuthorAnnounced:
                    blocked && artwork.artist.id == widget.artistId,
                preserveAspectRatio: artwork.kind == ArtworkKind.manga,
                authorTime: _section == ArtistSection.illustration
                    ? published(artwork.createdAt)
                    : null,
                showAiBadge: true,
              ),
            ),
            onRefresh: ctl.refresh,
            onLoadMore: ctl.loadMore,
            fillRemaining: false,
            emptyTitle: _section == ArtistSection.illustration
                ? l.artistPageEmptyTitle
                : _section == ArtistSection.manga
                ? l.artistPageEmptyTitle2
                : l.artistPublicBookmarksEmpty,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.paddingOf(context).bottom + 8,
              ),
              child: feed.items.isEmpty
                  ? null
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_section == ArtistSection.bookmarks) ...[
                          AppGlyphIcon(
                            AppGlyph.globe,
                            size: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            _section == ArtistSection.bookmarks
                                ? l.artistPublicBookmarksCount(
                                    total?.toString() ?? '—',
                                  )
                                : l.artistItemTotal(total?.toString() ?? '—'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      );
    }
    return Scaffold(body: SafeArea(top: false, bottom: false, child: content));
  }
}

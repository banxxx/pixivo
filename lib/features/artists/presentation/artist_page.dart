import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../../content_control/domain/official_mute.dart';
import '../../content_control/presentation/blocking_management_page.dart';
import '../application/artist_providers.dart';
import '../domain/artist_detail.dart';
import 'artist_avatar.dart';
import 'artist_failure_message.dart';
import 'artist_follow_button.dart';

class ArtistPage extends ConsumerStatefulWidget {
  const ArtistPage({required this.artistId, super.key});

  final String artistId;

  @override
  ConsumerState<ArtistPage> createState() => _ArtistPageState();
}

class _ArtistPageState extends ConsumerState<ArtistPage> {
  ArtworkContentType _contentType = ArtworkContentType.illustration;

  @override
  void didUpdateWidget(covariant ArtistPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artistId != widget.artistId) {
      _contentType = ArtworkContentType.illustration;
    }
  }

  Future<void> _refreshDetail() async {
    ref.invalidate(artistDetailProvider(widget.artistId));
    try {
      await ref.read(artistDetailProvider(widget.artistId).future);
    } catch (_) {
      // The profile section presents its own error and retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(
      title: Text(context.l10n.artistPageTitle),
      actions: [
        if (widget.artistId.trim().isNotEmpty)
          IconButton(
            tooltip: context.l10n.artistPageTooltip,
            onPressed: () => context.push(
              '/artists/${Uri.encodeComponent(widget.artistId)}/series',
            ),
            icon: const Icon(Icons.library_books_outlined),
          ),
      ],
      leading: BackButton(
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/discover');
          }
        },
      ),
    );
    if (widget.artistId.trim().isEmpty) {
      return Scaffold(
        appBar: appBar,
        body: PageMessage(
          title: context.l10n.artistPageTitle2,
          icon: Icons.person_outline,
        ),
      );
    }
    final query = FeedQuery.artistWorks(
      artistId: widget.artistId,
      contentType: _contentType,
    );
    final scope = ref.watch(artworkAccountScopeProvider);
    final detail = ref.watch(artistDetailProvider(widget.artistId));
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final knownDetail = detail.asData?.value;
    Future<void> refresh() async {
      await Future.wait([_refreshDetail(), controller.refresh()]);
    }

    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        top: false,
        child: ArtworkFeedView(
          state: feed,
          onRefresh: refresh,
          onLoadMore: controller.loadMore,
          scrollKey: PageStorageKey('artist-scroll-${widget.artistId}'),
          scrollIdentity: (query, controller, scope),
          slivers: [
            SliverToBoxAdapter(
              child: detail.when(
                data: (profile) => _ArtistProfile(detail: profile),
                loading: () => Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: context.l10n.artistPageSemanticsLabel,
                    ),
                  ),
                ),
                error: (error, _) =>
                    ArtistFailureMessage(error: error, onRetry: _refreshDetail),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final type in ArtworkContentType.values)
                      ChoiceChip(
                        key: ValueKey('artist-works-${type.name}'),
                        label: Text(_typeLabel(type, knownDetail)),
                        selected: _contentType == type,
                        onSelected: (_) => setState(() => _contentType = type),
                      ),
                  ],
                ),
              ),
            ),
            ArtworkFeedSliver(
              state: feed,
              onRefresh: controller.refresh,
              onLoadMore: controller.loadMore,
              emptyTitle: _contentType == ArtworkContentType.illustration
                  ? context.l10n.artistPageEmptyTitle
                  : context.l10n.artistPageEmptyTitle2,
              fillRemaining: false,
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  String _typeLabel(ArtworkContentType type, ArtistDetail? detail) {
    final label = type == ArtworkContentType.illustration
        ? context.l10n.illustrations
        : context.l10n.manga;
    final count = type == ArtworkContentType.illustration
        ? detail?.illustrationCount
        : detail?.mangaCount;
    return count == null ? label : '$label $count';
  }
}

class _ArtistProfile extends ConsumerWidget {
  const _ArtistProfile({required this.detail});

  final ArtistDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artist = detail.artist;
    final artistId = artist.id;
    final ownProfile =
        artistId != null && ref.watch(currentUserIdProvider) == artistId;
    final routeId = artistId == null ? null : Uri.encodeComponent(artistId);
    final mute = ref.watch(officialMuteProvider);
    final muteEntry = mute.value?.entries
        .where(
          (entry) =>
              entry.kind == OfficialMuteKind.artist && entry.value == artistId,
        )
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detail.backgroundImageUrl != null)
          SizedBox(
            height: 120,
            child: AppImage(uri: detail.backgroundImageUrl),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ArtistAvatar(artist: artist, size: 64),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      artist.name.trim().isEmpty
                          ? context.l10n.unknownArtist
                          : artist.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ArtistFollowButton(artist: artist),
              if (muteEntry != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(context.l10n.artistPageChildren),
                      TextButton(
                        onPressed:
                            mute.isSaving ||
                                mute.isLoading ||
                                mute.needsVerification
                            ? null
                            : () => confirmOfficialMute(
                                context,
                                ref,
                                muteEntry,
                                muted: false,
                              ),
                        child: Text(context.l10n.artistPageChild),
                      ),
                    ],
                  ),
                ),
              if (detail.description.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(detail.description),
              ],
              if (routeId != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton(
                      key: const ValueKey('artist-following'),
                      onPressed: () =>
                          context.push('/artists/$routeId/following'),
                      child: Text(
                        detail.followingCount == null
                            ? context.l10n.artistFollowButtonBuild6
                            : context.l10n.artistPageChild2(
                                (detail.followingCount).toString(),
                              ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('artist-followers'),
                      onPressed: () =>
                          context.push('/artists/$routeId/followers'),
                      child: Text(context.l10n.followers),
                    ),
                    TextButton(
                      key: const ValueKey('artist-mypixiv'),
                      onPressed: () =>
                          context.push('/artists/$routeId/mypixiv'),
                      child: Text(
                        detail.myPixivCount == null
                            ? context.l10n.friends
                            : context.l10n.artistPageChild3(
                                (detail.myPixivCount).toString(),
                              ),
                      ),
                    ),
                    if (ownProfile)
                      TextButton(
                        key: const ValueKey('artist-private-following'),
                        onPressed: () => context.push(
                          '/artists/$routeId/following?visibility=private',
                        ),
                        child: Text(context.l10n.privateFollowing),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../auth/application/auth_providers.dart';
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
      title: const Text('作者主页'),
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
        body: const PageMessage(title: '缺少作者信息', icon: Icons.person_outline),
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
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: '正在加载作者资料',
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
                  ? '暂无可展示的插画'
                  : '暂无可展示的漫画',
              fillRemaining: false,
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  String _typeLabel(ArtworkContentType type, ArtistDetail? detail) {
    final label = type == ArtworkContentType.illustration ? '插画' : '漫画';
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
                      artist.name.trim().isEmpty ? '未知作者' : artist.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ArtistFollowButton(artist: artist),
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
                            ? '关注'
                            : '关注 ${detail.followingCount}',
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('artist-followers'),
                      onPressed: () =>
                          context.push('/artists/$routeId/followers'),
                      child: const Text('粉丝'),
                    ),
                    TextButton(
                      key: const ValueKey('artist-mypixiv'),
                      onPressed: () =>
                          context.push('/artists/$routeId/mypixiv'),
                      child: Text(
                        detail.myPixivCount == null
                            ? '好 P 友'
                            : '好 P 友 ${detail.myPixivCount}',
                      ),
                    ),
                    if (ownProfile)
                      TextButton(
                        key: const ValueKey('artist-private-following'),
                        onPressed: () => context.push(
                          '/artists/$routeId/following?visibility=private',
                        ),
                        child: const Text('私密关注'),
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

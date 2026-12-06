import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';

class FollowingPage extends ConsumerStatefulWidget {
  const FollowingPage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });

  final BookmarkVisibility initialVisibility;

  @override
  ConsumerState<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends ConsumerState<FollowingPage> {
  late BookmarkVisibility _visibility = widget.initialVisibility;

  @override
  Widget build(BuildContext context) {
    final query = FeedQuery.following(visibility: _visibility);
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.followingPageTitle),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/discover');
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: ArtworkFeedView(
          state: feed,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          scrollKey: const PageStorageKey('following-scroll'),
          scrollIdentity: (query, controller, scope),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final visibility in BookmarkVisibility.values)
                      ChoiceChip(
                        label: Text(
                          visibility == BookmarkVisibility.public
                              ? context.l10n.artistFollowButtonTitle
                              : context.l10n.privateFollowing,
                        ),
                        selected: _visibility == visibility,
                        onSelected: (_) =>
                            setState(() => _visibility = visibility),
                      ),
                  ],
                ),
              ),
            ),
            ArtworkFeedSliver(
              state: feed,
              onRefresh: controller.refresh,
              onLoadMore: controller.loadMore,
              emptyTitle: context.l10n.followingPageEmptyTitle,
              emptyMessage: context.l10n.followingPageEmptyMessage,
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

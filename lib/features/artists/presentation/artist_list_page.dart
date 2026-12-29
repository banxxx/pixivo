import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../application/artist_list_controller.dart';
import '../application/artist_list_state.dart';
import '../domain/artist_query.dart';
import '../domain/artist_preview.dart';
import 'artist_failure_message.dart';
import 'artist_row.dart';
import 'artist_relationship_page.dart';
import '../application/artist_browse_state.dart';

class ArtistListPage extends ConsumerStatefulWidget {
  const ArtistListPage({required this.query, required this.title, super.key});

  final ArtistQuery query;
  final String title;

  @override
  ConsumerState<ArtistListPage> createState() => _ArtistListPageState();
}

class _ArtistListPageState extends ConsumerState<ArtistListPage> {
  late ArtistQuery _query = widget.query;

  @override
  void didUpdateWidget(covariant ArtistListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) _query = widget.query;
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    if (query is RecommendedArtistsQuery) {
      return BrowseSurface(
        body: SafeArea(
          child: Column(
            children: [
              BrowseBackHeader(title: widget.title),
              Expanded(child: ArtistListView(query: query)),
            ],
          ),
        ),
      );
    }
    if (query is FollowingArtistsQuery ||
        query is FollowersQuery ||
        query is MyPixivQuery) {
      return ArtistRelationshipPage(initialQuery: query);
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BrowseBackHeader(title: widget.title),
            Expanded(child: ArtistListView(query: query)),
          ],
        ),
      ),
    );
  }
}

/// Shared by relation pages and the author search results tab.
class ArtistListView extends ConsumerWidget {
  const ArtistListView({
    required this.query,
    this.header,
    this.emptyBuilder,
    this.itemBuilder,
    this.localFilter = '',
    this.restrictIds,
    this.footer,
    this.showDividers = true,
    super.key,
  });

  final ArtistQuery query;
  final Widget? header;
  final Widget Function(bool hasMore)? emptyBuilder;
  final Widget Function(BuildContext, ArtistPreview)? itemBuilder;
  final String localFilter;
  final Set<String>? restrictIds;
  final Widget? footer;
  final bool showDividers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(currentUserIdProvider);
    if (query
        case FollowingArtistsQuery(
          :final userId,
          visibility: BookmarkVisibility.private,
        )
        when userId != currentUserId) {
      return PageMessage(
        title: context.l10n.artistListPageTitle,
        icon: Icons.lock_outline,
      );
    }
    final scope = ref.watch(artworkAccountScopeProvider);
    final source = ref.watch(artistListProvider(query));
    final word = localFilter.trim().toLowerCase();
    final state = word.isEmpty && restrictIds == null
        ? source
        : projectArtistItems(
            source,
            (item) =>
                (restrictIds == null ||
                    restrictIds!.contains(item.artist.id)) &&
                (item.artist.name.toLowerCase().contains(word) ||
                    (item.accountName?.toLowerCase().contains(word) ?? false)),
          );
    final controller = ref.read(artistListProvider(query).notifier);
    final recommended = query is RecommendedArtistsQuery;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final movingForward =
            (notification is ScrollUpdateNotification &&
                (notification.scrollDelta ?? 0) > 0) ||
            (notification is OverscrollNotification &&
                notification.overscroll > 0);
        if (notification.depth == 0 &&
            movingForward &&
            state.canAutoLoadMore &&
            notification.metrics.extentAfter < 300) {
          unawaited(controller.loadMore(automatic: true));
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: controller.refresh,
        child: CustomScrollView(
          key: PageStorageKey(('artists', query, scope, controller)),
          scrollCacheExtent: const ScrollCacheExtent.pixels(300),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (header != null) SliverToBoxAdapter(child: header!),
            if (recommended)
              SliverToBoxAdapter(
                child: BrowseRefreshRow(
                  key: const ValueKey('recommended-artists-intro'),
                  description: context.l10n.browseArtistsSource,
                  busy: state.isInitialLoading || state.isRefreshing,
                  onRefresh: controller.refresh,
                ),
              ),
            if (state.isInitialLoading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: context.l10n.artistListPageSemanticsLabel,
                  ),
                ),
              )
            else if (state.initialError != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ArtistFailureMessage(
                  error: state.initialError!,
                  title: context.l10n.artistListPageTitle2,
                  onRetry: controller.refresh,
                ),
              )
            else ...[
              if (state.isRefreshing)
                SliverToBoxAdapter(
                  child: LinearProgressIndicator(
                    semanticsLabel: context.l10n.artistListPageSemanticsLabel2,
                  ),
                ),
              if (state.refreshError != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(context.l10n.artistListPageChildren),
                        TextButton(
                          onPressed: controller.refresh,
                          child: Text(context.l10n.retryRefresh),
                        ),
                      ],
                    ),
                  ),
                ),
              if (state.items.isEmpty)
                SliverToBoxAdapter(
                  child:
                      emptyBuilder?.call(state.nextCursor != null) ??
                      PageMessage(
                        title: query is SearchArtistsQuery
                            ? context.l10n.artistListPageTitle3
                            : context.l10n.artistListPageTitle4,
                        icon: Icons.person_outline,
                      ),
                )
              else
                SliverList.builder(
                  itemCount: state.items.length,
                  itemBuilder: (context, index) => Column(
                    children: [
                      itemBuilder?.call(context, state.items[index]) ??
                          ArtistRow(
                            key: ValueKey(state.items[index].artist.id),
                            preview: state.items[index],
                            compact: recommended,
                          ),
                      if (showDividers &&
                          (recommended || itemBuilder != null) &&
                          index < state.items.length - 1)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(height: 1, thickness: 1),
                        ),
                    ],
                  ),
                ),
              SliverToBoxAdapter(
                child: _ArtistListFooter(
                  state: state,
                  onRefresh: controller.refresh,
                  onLoadMore: controller.loadMore,
                ),
              ),
              if (footer != null) SliverToBoxAdapter(child: footer!),
              if (recommended &&
                  state.hasLoaded &&
                  state.items.isNotEmpty &&
                  state.nextCursor == null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      context.l10n.browseArtistsEnd,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        height: 14 / 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArtistListFooter extends StatelessWidget {
  const _ArtistListFooter({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final ArtistListState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.cursorLoopDetected) {
      return PageMessage(
        title: context.l10n.artistListPageTitle5,
        action: TextButton(
          onPressed: onRefresh,
          child: Text(context.l10n.refreshAgain),
        ),
      );
    }
    if (state.loadMoreError != null) {
      return ArtistFailureMessage(
        error: state.loadMoreError!,
        title: context.l10n.artistListPageTitle6,
        onRetry: () => onLoadMore(),
      );
    }
    if (state.canLoadMore) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: TextButton(
            onPressed: () => onLoadMore(),
            child: Text(
              state.requiresManualLoad
                  ? context.l10n.continueLoading
                  : context.l10n.loadMore,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

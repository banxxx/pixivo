import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../../search/presentation/search_failure.dart';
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
        glyph: AppGlyph.lockKeyhole,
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
    final search = query is SearchArtistsQuery;
    final error =
        state.initialError ?? state.refreshError ?? state.loadMoreError;
    Future<void> refresh() async {
      if (!search || !searchRetryBlocked(ref, error)) {
        await controller.refresh();
      }
    }

    final showEmpty =
        state.items.isEmpty &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        state.refreshError == null &&
        state.loadMoreError == null &&
        !state.cursorLoopDetected;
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
        onRefresh: refresh,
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
                child: search
                    ? SearchFailure(
                        error: state.initialError!,
                        title: context.l10n.artistListPageTitle2,
                        loginTitle: context.l10n.artistFailureMessageTitle,
                        onRetry: refresh,
                      )
                    : ArtistFailureMessage(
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
                )
              else if (state.refreshError case final error?)
                SliverToBoxAdapter(
                  child: search
                      ? SearchFailure(
                          error: error,
                          title: context.l10n.artistListPageChildren,
                          loginTitle: context.l10n.artistFailureMessageTitle,
                          placement: state.items.isEmpty
                              ? MessagePlacement.section
                              : MessagePlacement.inline,
                          retryLabel: context.l10n.retryRefresh,
                          onRetry: refresh,
                        )
                      : ArtistFailureMessage(
                          error: error,
                          placement: state.items.isEmpty
                              ? MessagePlacement.section
                              : MessagePlacement.inline,
                          title: state.items.isEmpty
                              ? context.l10n.artistListPageTitle2
                              : context.l10n.artistListPageChildren,
                          retryLabel: context.l10n.retryRefresh,
                          onRetry: controller.refresh,
                        ),
                ),
              if (showEmpty)
                SliverToBoxAdapter(
                  child:
                      emptyBuilder?.call(state.nextCursor != null) ??
                      PageMessage(
                        title: query is SearchArtistsQuery
                            ? context.l10n.artistListPageTitle3
                            : context.l10n.artistListPageTitle4,
                        glyph: AppGlyph.userRound,
                      ),
                )
              else if (state.items.isNotEmpty)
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
              if (!state.isRefreshing &&
                  search &&
                  state.loadMoreError != null &&
                  !state.cursorLoopDetected &&
                  state.refreshError == null)
                SliverToBoxAdapter(
                  child: SearchFailure(
                    error: state.loadMoreError!,
                    title: context.l10n.artistListPageTitle6,
                    loginTitle: context.l10n.artistFailureMessageTitle,
                    placement: MessagePlacement.footer,
                    onRetry: () => controller.loadMore(),
                  ),
                )
              else if (!state.isRefreshing &&
                  (!search || state.refreshError == null) &&
                  (state.refreshError == null ||
                      (state.canLoadMore && state.loadMoreError == null)))
                SliverToBoxAdapter(
                  child: _ArtistListFooter(
                    state: state,
                    onRefresh: controller.refresh,
                    onLoadMore: controller.loadMore,
                  ),
                ),
              if (footer != null && state.items.isNotEmpty)
                SliverToBoxAdapter(child: footer!),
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
        placement: MessagePlacement.footer,
        title: context.l10n.artistListPageTitle5,
        action: TextButton(
          onPressed: onRefresh,
          child: Text(context.l10n.refreshAgain),
        ),
      );
    }
    if (state.loadMoreError != null) {
      return ArtistFailureMessage(
        placement: MessagePlacement.footer,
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

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'artwork_grid.dart';
import 'artwork_login_message.dart';
import 'artwork_snapshot_notice.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../application/artwork_feed_state.dart';

const artworkSearchDebounce = Duration(milliseconds: 300);

/// Scroll notifications from user movement are the only automatic trigger.
class ArtworkFeedView extends StatelessWidget {
  const ArtworkFeedView({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.scrollKey,
    required this.scrollIdentity,
    required this.slivers,
    this.automaticLoadingEnabled = true,
    this.scrollController,
    super.key,
  });

  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;
  final Key scrollKey;
  final Object scrollIdentity;
  final List<Widget> slivers;
  final bool automaticLoadingEnabled;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: scrollKey,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          final movingForward =
              (notification is ScrollUpdateNotification &&
                  (notification.scrollDelta ?? 0) > 0) ||
              (notification is OverscrollNotification &&
                  notification.overscroll > 0);
          if (notification.depth == 0 &&
              movingForward &&
              automaticLoadingEnabled &&
              state.canAutoLoadMore &&
              notification.metrics.extentAfter < 300) {
            unawaited(onLoadMore(automatic: true));
          }
          return false;
        },
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: CustomScrollView(
            controller: scrollController,
            key: PageStorageKey(scrollIdentity),
            scrollCacheExtent: const ScrollCacheExtent.pixels(300),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: slivers,
          ),
        ),
      ),
    );
  }
}

class ArtworkFeedSliver extends StatelessWidget {
  const ArtworkFeedSliver({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    this.emptyTitle,
    this.emptyMessage,
    this.initialErrorTitle,
    this.retryLabel,
    this.fillRemaining = true,
    this.loadMorePadding = const EdgeInsets.all(12),
    this.artworkSliver,
    this.emptyWidget,
    this.loadingWidget,
    super.key,
  });

  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;
  final String? emptyTitle;
  final String? emptyMessage;
  final String? initialErrorTitle;
  final String? retryLabel;
  final bool fillRemaining;
  final EdgeInsetsGeometry loadMorePadding;
  final Widget? artworkSliver;
  final Widget? emptyWidget;
  final Widget? loadingWidget;

  Widget _message(Widget child) => fillRemaining && state.nextCursor == null
      ? SliverFillRemaining(hasScrollBody: false, child: child)
      : SliverToBoxAdapter(child: child);

  @override
  Widget build(BuildContext context) {
    if (state.isInitialLoading) {
      if (loadingWidget != null) {
        return SliverToBoxAdapter(child: loadingWidget);
      }
      return _message(
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (state.initialError != null) {
      if (requiresArtworkLogin(state.initialError)) {
        return _message(const ArtworkLoginMessage());
      }
      return _message(
        PageMessage(
          title: initialErrorTitle ?? context.l10n.artworkLoadFailed,
          action: TextButton(
            onPressed: onRefresh,
            child: Text(retryLabel ?? context.l10n.retry),
          ),
        ),
      );
    }
    final visible = state.items;
    return SliverMainAxisGroup(
      slivers: [
        if (state.snapshotSavedAt case final savedAt?)
          SliverToBoxAdapter(
            child: ArtworkSnapshotNotice(
              savedAt: savedAt,
              onRefresh: onRefresh,
            ),
          ),
        if (state.isRefreshing)
          SliverToBoxAdapter(
            child: LinearProgressIndicator(
              semanticsLabel: context.l10n.artworkFeedViewSemanticsLabel,
            ),
          ),
        if (state.refreshError != null)
          SliverToBoxAdapter(
            child: requiresArtworkLogin(state.refreshError)
                ? const ArtworkLoginMessage()
                : Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(context.l10n.artworkFeedViewChild),
                          ),
                          TextButton(
                            onPressed: onRefresh,
                            child: Text(context.l10n.retryRefresh),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        if (visible.isEmpty)
          _message(
            emptyWidget ??
                PageMessage(
                  title: emptyTitle ?? context.l10n.noArtworks,
                  message: emptyMessage,
                ),
          )
        else
          artworkSliver ?? ArtworkGrid(artworks: visible),
        SliverToBoxAdapter(
          child: _ArtworkFeedFooter(
            loadMorePadding: loadMorePadding,
            state: state,
            onRefresh: onRefresh,
            onLoadMore: onLoadMore,
          ),
        ),
      ],
    );
  }
}

class _ArtworkFeedFooter extends StatelessWidget {
  const _ArtworkFeedFooter({
    required this.loadMorePadding,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final EdgeInsetsGeometry loadMorePadding;
  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(20),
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
      if (requiresArtworkLogin(state.loadMoreError)) {
        return const ArtworkLoginMessage();
      }
      return PageMessage(
        title: context.l10n.artworkFeedViewTitle,
        action: TextButton(
          onPressed: () => onLoadMore(),
          child: Text(context.l10n.retryLoadMore),
        ),
      );
    }
    if (state.canLoadMore) {
      return Padding(
        padding: loadMorePadding,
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

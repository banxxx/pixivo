import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'artwork_grid.dart';
import 'artwork_login_message.dart';
import 'artwork_snapshot_notice.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_loading.dart';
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

typedef ArtworkFailureBuilder = Widget Function(
  AppFailure error,
  MessagePlacement placement,
  String title,
  String retry,
  VoidCallback onRetry,
);

class ArtworkFeedSliver extends StatelessWidget {
  const ArtworkFeedSliver({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    this.emptyTitle,
    this.emptyMessage,
    this.partialEmptyMessage,
    this.initialErrorTitle,
    this.failureBuilder,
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
  final String? partialEmptyMessage;
  final String? initialErrorTitle;
  final ArtworkFailureBuilder? failureBuilder;
  final String? retryLabel;
  final bool fillRemaining;
  final EdgeInsetsGeometry loadMorePadding;
  final Widget? artworkSliver;
  final Widget? emptyWidget;
  final Widget? loadingWidget;

  MessagePlacement get _placement => fillRemaining && state.nextCursor == null
      ? MessagePlacement.page
      : MessagePlacement.section;

  Widget _message(Widget child) => _placement == MessagePlacement.page
      ? SliverFillRemaining(hasScrollBody: false, child: child)
      : SliverToBoxAdapter(child: child);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (state.isInitialLoading) {
      if (loadingWidget != null) {
        return SliverToBoxAdapter(child: loadingWidget);
      }
      return _message(
        AppSkeleton(
          label: l.browseTagsLoading,
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: AppInlineProgress(size: 24)),
          ),
        ),
      );
    }
    if (state.initialError case final error?) {
      return _message(
        _FeedFailure(
          builder: failureBuilder,
          error: error,
          placement: _placement,
          title: initialErrorTitle ?? l.artworkLoadFailed,
          retry: retryLabel ?? l.retry,
          onRetry: onRefresh,
        ),
      );
    }
    final visible = state.items;
    final partial = state.nextCursor != null;
    final showEmpty =
        visible.isEmpty &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        state.refreshError == null &&
        state.loadMoreError == null &&
        !state.cursorLoopDetected;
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
            child: Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  l.artworkFeedViewSemanticsLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.6,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else if (state.refreshError case final error?)
          SliverToBoxAdapter(
            child: _FeedFailure(
              builder: failureBuilder,
              error: error,
              placement: visible.isEmpty ? _placement : MessagePlacement.inline,
              title: visible.isEmpty
                  ? initialErrorTitle ?? l.artworkLoadFailed
                  : l.artworkFeedViewChild,
              retry: l.retryRefresh,
              onRetry: onRefresh,
            ),
          ),
        if (showEmpty)
          _message(
            emptyWidget ??
                PageMessage(
                  placement: _placement,
                  glyph: partial
                      ? AppGlyph.slidersHorizontal
                      : AppGlyph.layersOutline,
                  title: partial
                      ? l.searchLoadedEmpty
                      : emptyTitle ?? l.noArtworks,
                  message: partial ? partialEmptyMessage : emptyMessage,
                ),
          )
        else if (visible.isNotEmpty)
          artworkSliver ?? ArtworkGrid(artworks: visible),
        if (!state.isRefreshing && !requiresArtworkLogin(state.refreshError))
          SliverToBoxAdapter(
            child: _ArtworkFeedFooter(
              failureBuilder: failureBuilder,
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

class _FeedFailure extends StatelessWidget {
  const _FeedFailure({
    this.builder,
    required this.error,
    required this.placement,
    required this.title,
    required this.retry,
    required this.onRetry,
  });

  final AppFailure error;
  final ArtworkFailureBuilder? builder;
  final MessagePlacement placement;
  final String title, retry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (builder != null) {
      return builder!(error, placement, title, retry, onRetry);
    }
    if (requiresArtworkLogin(error)) {
      return ArtworkLoginMessage(placement: placement);
    }
    final l = context.l10n;
    final unavailable =
        l.authorizationRejection(error) ??
        switch (error.kind) {
          AppFailureKind.permissionDenied => l.mangaLabelsMangaFailureLabel,
          AppFailureKind.notFound => l.mangaLabelsMangaFailureLabel2,
          _ => null,
        };
    return Semantics(
      liveRegion: true,
      child: PageMessage(
        placement: placement,
        glyph: unavailable == null
            ? AppGlyph.circleAlert
            : AppGlyph.lockKeyhole,
        title: unavailable ?? title,
        action: unavailable == null
            ? TextButton(
                onPressed: onRetry,
                child: Text(retry, textAlign: TextAlign.center),
              )
            : null,
      ),
    );
  }
}

class _ArtworkFeedFooter extends StatelessWidget {
  const _ArtworkFeedFooter({
    required this.failureBuilder,
    required this.loadMorePadding,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final EdgeInsetsGeometry loadMorePadding;
  final ArtworkFailureBuilder? failureBuilder;
  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const AppListStatusNotice(AppListStatus.loadingMore);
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
    if (state.loadMoreError case final error?) {
      return _FeedFailure(
        builder: failureBuilder,
        error: error,
        placement: MessagePlacement.footer,
        title: context.l10n.artworkFeedViewTitle,
        retry: context.l10n.retryLoadMore,
        onRetry: () => onLoadMore(),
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

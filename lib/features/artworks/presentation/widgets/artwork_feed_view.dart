import 'dart:async';

import 'package:material_ui/material_ui.dart';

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
    super.key,
  });

  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;
  final Key scrollKey;
  final Object scrollIdentity;
  final List<Widget> slivers;
  final bool automaticLoadingEnabled;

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
    this.emptyTitle = '没有找到作品',
    this.emptyMessage,
    this.initialErrorTitle = '作品加载失败',
    this.retryLabel = '重试',
    this.fillRemaining = true,
    this.artworkSliver,
    super.key,
  });

  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function({bool automatic}) onLoadMore;
  final String emptyTitle;
  final String? emptyMessage;
  final String initialErrorTitle;
  final String retryLabel;
  final bool fillRemaining;
  final Widget? artworkSliver;

  Widget _message(Widget child) => fillRemaining && state.nextCursor == null
      ? SliverFillRemaining(hasScrollBody: false, child: child)
      : SliverToBoxAdapter(child: child);

  @override
  Widget build(BuildContext context) {
    if (state.isInitialLoading) {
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
          title: initialErrorTitle,
          action: TextButton(onPressed: onRefresh, child: Text(retryLabel)),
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
          const SliverToBoxAdapter(
            child: LinearProgressIndicator(semanticsLabel: '正在刷新作品'),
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
                          const Expanded(child: Text('刷新失败，已保留当前作品')),
                          TextButton(
                            onPressed: onRefresh,
                            child: const Text('重试刷新'),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        if (visible.isEmpty)
          _message(PageMessage(title: emptyTitle, message: emptyMessage))
        else
          artworkSliver ?? ArtworkGrid(artworks: visible),
        SliverToBoxAdapter(
          child: _ArtworkFeedFooter(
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
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
  });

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
        title: '分页数据暂时无法继续',
        action: TextButton(onPressed: onRefresh, child: const Text('重新刷新')),
      );
    }
    if (state.loadMoreError != null) {
      if (requiresArtworkLogin(state.loadMoreError)) {
        return const ArtworkLoginMessage();
      }
      return PageMessage(
        title: '更多作品加载失败',
        action: TextButton(
          onPressed: () => onLoadMore(),
          child: const Text('重试加载更多'),
        ),
      );
    }
    if (state.canLoadMore) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: TextButton(
            onPressed: () => onLoadMore(),
            child: Text(state.requiresManualLoad ? '继续加载' : '加载更多'),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

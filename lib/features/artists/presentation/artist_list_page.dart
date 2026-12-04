import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../application/artist_list_controller.dart';
import '../application/artist_list_state.dart';
import '../domain/artist_query.dart';
import 'artist_failure_message.dart';
import 'artist_row.dart';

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
    final currentUserId = ref.watch(currentUserIdProvider);
    final query = _query;
    return Scaffold(
      appBar: AppBar(
        title: Text(query is FollowingArtistsQuery ? '关注作者' : widget.title),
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
        child: Column(
          children: [
            if (query is FollowingArtistsQuery && query.userId == currentUserId)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final visibility in BookmarkVisibility.values)
                        ChoiceChip(
                          label: Text(
                            visibility == BookmarkVisibility.public
                                ? '公开关注'
                                : '私密关注',
                          ),
                          selected: query.visibility == visibility,
                          onSelected: (_) => setState(
                            () => _query = ArtistQuery.following(
                              userId: query.userId,
                              visibility: visibility,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(child: ArtistListView(query: query)),
          ],
        ),
      ),
    );
  }
}

/// Shared by relation pages and the author search results tab.
class ArtistListView extends ConsumerWidget {
  const ArtistListView({required this.query, super.key});

  final ArtistQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(currentUserIdProvider);
    if (query
        case FollowingArtistsQuery(
          :final userId,
          visibility: BookmarkVisibility.private,
        )
        when userId != currentUserId) {
      return const PageMessage(title: '仅可查看自己的私密关注', icon: Icons.lock_outline);
    }
    final scope = ref.watch(artworkAccountScopeProvider);
    final state = ref.watch(artistListProvider(query));
    final controller = ref.read(artistListProvider(query).notifier);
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
            if (state.isInitialLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(semanticsLabel: '正在加载作者'),
                ),
              )
            else if (state.initialError != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ArtistFailureMessage(
                  error: state.initialError!,
                  title: '作者列表加载失败',
                  onRetry: controller.refresh,
                ),
              )
            else ...[
              if (state.isRefreshing)
                const SliverToBoxAdapter(
                  child: LinearProgressIndicator(semanticsLabel: '正在刷新作者'),
                ),
              if (state.refreshError != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('刷新失败，已保留当前列表'),
                        TextButton(
                          onPressed: controller.refresh,
                          child: const Text('重试刷新'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (state.items.isEmpty)
                SliverToBoxAdapter(
                  child: PageMessage(
                    title: query is SearchArtistsQuery ? '没有找到作者' : '暂无作者',
                    icon: Icons.person_outline,
                  ),
                )
              else
                SliverList.builder(
                  itemCount: state.items.length,
                  itemBuilder: (context, index) => ArtistRow(
                    key: ValueKey(state.items[index].artist.id),
                    preview: state.items[index],
                  ),
                ),
              SliverToBoxAdapter(
                child: _ArtistListFooter(
                  state: state,
                  onRefresh: controller.refresh,
                  onLoadMore: controller.loadMore,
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
        title: '分页数据暂时无法继续',
        action: TextButton(onPressed: onRefresh, child: const Text('重新刷新')),
      );
    }
    if (state.loadMoreError != null) {
      return ArtistFailureMessage(
        error: state.loadMoreError!,
        title: '更多作者加载失败',
        onRetry: () => onLoadMore(),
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

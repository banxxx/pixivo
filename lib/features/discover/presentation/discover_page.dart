import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../application/discovery_providers.dart';
import '../domain/trending_tag.dart';

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  Future<void> _refreshTags(WidgetRef ref) async {
    ref.invalidate(trendingTagsProvider);
    try {
      await ref.read(trendingTagsProvider.future);
    } catch (_) {
      // The module renders its own safe failure and retry action.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingQuery = FeedQuery.ranking();
    final tags = ref.watch(trendingTagsProvider);
    final ranking = ref.watch(artworkFeedProvider(rankingQuery));
    final rankingController = ref.read(
      artworkFeedProvider(rankingQuery).notifier,
    );
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_refreshTags(ref), rankingController.refresh()]);
        },
        child: CustomScrollView(
          key: const PageStorageKey('discover-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: PageHeader(
                title: '发现',
                trailing: IconButton(
                  tooltip: '搜索作品',
                  onPressed: () => context.push('/search'),
                  icon: const Icon(Icons.search),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.push('/latest'),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('新作广场'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/following'),
                      icon: const Icon(Icons.people_outline_rounded),
                      label: const Text('关注动态'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/artists/recommended'),
                      icon: const Icon(Icons.person_add_alt_rounded),
                      label: const Text('推荐作者'),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: _SectionHeading(title: '热门标签')),
            SliverToBoxAdapter(
              child: tags.when(
                skipLoadingOnRefresh: false,
                data: (items) => items.isEmpty
                    ? const PageMessage(title: '暂无热门标签')
                    : _TrendingTags(tags: items),
                loading: () => const _ModuleLoading(label: '正在加载热门标签'),
                error: (error, _) => requiresArtworkLogin(error)
                    ? const ArtworkLoginMessage()
                    : PageMessage(
                        title: '热门标签加载失败',
                        action: TextButton(
                          onPressed: () => _refreshTags(ref),
                          child: const Text('重试热门标签'),
                        ),
                      ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SectionHeading(
                title: '日榜精选',
                action: TextButton(
                  onPressed: () => context.push('/rankings'),
                  child: const Text('全部排行'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _RankingPreview(
                state: ranking,
                onRefresh: rankingController.refresh,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?action,
        ],
      ),
    );
  }
}

class _TrendingTags extends StatelessWidget {
  const _TrendingTags({required this.tags});

  final List<TrendingTag> tags;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < tags.length; index++)
            Padding(
              padding: EdgeInsets.only(
                right: index == tags.length - 1 ? 0 : 12,
              ),
              child: SizedBox(
                width: 140,
                child: Material(
                  color: AppColors.background,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    key: ValueKey('trending-tag-${tags[index].name}'),
                    onTap: () => context.push(
                      Uri(
                        path: '/search',
                        queryParameters: {
                          'word': tags[index].name,
                          'target': SearchTarget.exactMatchForTags.name,
                        },
                      ).toString(),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: tags[index].artwork != null
                              ? ArtworkImage(artwork: tags[index].artwork!)
                              : const ColoredBox(
                                  color: AppColors.accentSoft,
                                  child: Center(
                                    child: Icon(
                                      Icons.tag,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tags[index].name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              if (tags[index].translatedName
                                  case final translated?
                                  when translated != tags[index].name)
                                Text(
                                  translated,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RankingPreview extends StatelessWidget {
  const _RankingPreview({required this.state, required this.onRefresh});

  final ArtworkFeedState state;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (state.isInitialLoading) {
      return const _ModuleLoading(label: '正在加载日榜');
    }
    if (state.initialError != null) {
      return requiresArtworkLogin(state.initialError)
          ? const ArtworkLoginMessage()
          : PageMessage(
              title: '日榜加载失败',
              action: TextButton(
                onPressed: onRefresh,
                child: const Text('重试日榜'),
              ),
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isRefreshing)
          const LinearProgressIndicator(semanticsLabel: '正在刷新日榜'),
        if (state.refreshError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('日榜刷新失败'),
                TextButton(onPressed: onRefresh, child: const Text('重试日榜')),
              ],
            ),
          ),
        if (state.items.isEmpty)
          const PageMessage(title: '日榜暂无作品')
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (
                  var index = 0;
                  index < state.items.length && index < 3;
                  index++
                )
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 180,
                      child: ArtworkCard(artwork: state.items[index]),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ModuleLoading extends StatelessWidget {
  const _ModuleLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator(semanticsLabel: label)),
    );
  }
}

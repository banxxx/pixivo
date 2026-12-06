import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../application/discovery_providers.dart';
import '../domain/trending_tag.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/domain/app_preferences.dart';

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
                title: context.l10n.navigationDiscover,
                trailing: IconButton(
                  tooltip: context.l10n.discoverPageTooltip,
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
                      onPressed: () => context.push('/spotlights'),
                      icon: const Icon(Icons.auto_stories_outlined),
                      label: Text(context.l10n.discoverPageLabel),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/novels'),
                      icon: const Icon(Icons.menu_book_outlined),
                      label: Text(context.l10n.novels),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/latest'),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(context.l10n.discoverPageLabel2),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/following'),
                      icon: const Icon(Icons.people_outline_rounded),
                      label: Text(context.l10n.followingPageTitle),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/artists/recommended'),
                      icon: const Icon(Icons.person_add_alt_rounded),
                      label: Text(context.l10n.recommendedArtists),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SectionHeading(title: context.l10n.discoverPageTitle),
            ),
            SliverToBoxAdapter(
              child: tags.when(
                skipLoadingOnRefresh: false,
                data: (items) => items.isEmpty
                    ? PageMessage(title: context.l10n.discoverPageTitle2)
                    : _TrendingTags(tags: items),
                loading: () =>
                    _ModuleLoading(label: context.l10n.discoverPageLabel3),
                error: (error, _) => requiresArtworkLogin(error)
                    ? const ArtworkLoginMessage()
                    : PageMessage(
                        title: context.l10n.discoverPageTitle3,
                        action: TextButton(
                          onPressed: () => _refreshTags(ref),
                          child: Text(context.l10n.discoverPageChild),
                        ),
                      ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SectionHeading(
                title: context.l10n.discoverPageTitle4,
                action: TextButton(
                  onPressed: () => context.push('/rankings'),
                  child: Text(context.l10n.discoverPageChild2),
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

class _TrendingTags extends ConsumerWidget {
  const _TrendingTags({required this.tags});

  final List<TrendingTag> tags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final original = ref.watch(
      appPreferencesProvider.select(
        (s) => s.value.contentLanguage == ContentLanguage.original,
      ),
    );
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
                  color: Theme.of(context).colorScheme.surface,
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
                              : ColoredBox(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  child: Center(
                                    child: Icon(
                                      Icons.tag,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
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
                                  when !original &&
                                      translated != tags[index].name)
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
      return _ModuleLoading(label: context.l10n.discoverPageLabel4);
    }
    if (state.initialError != null) {
      return requiresArtworkLogin(state.initialError)
          ? const ArtworkLoginMessage()
          : PageMessage(
              title: context.l10n.discoverPageTitle5,
              action: TextButton(
                onPressed: onRefresh,
                child: Text(context.l10n.discoverPageChild3),
              ),
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isRefreshing)
          LinearProgressIndicator(
            semanticsLabel: context.l10n.discoverPageSemanticsLabel,
          ),
        if (state.refreshError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(context.l10n.discoverPageChildren),
                TextButton(
                  onPressed: onRefresh,
                  child: Text(context.l10n.discoverPageChild3),
                ),
              ],
            ),
          ),
        if (state.items.isEmpty)
          PageMessage(title: context.l10n.discoverPageTitle6)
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

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../core/config/app_data_mode.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../../settings/presentation/settings_sections.dart';
import '../application/spotlight_providers.dart';
import '../domain/spotlight.dart';

class SpotlightPage extends ConsumerStatefulWidget {
  const SpotlightPage({super.key});
  @override
  ConsumerState<SpotlightPage> createState() => _SpotlightState();
}

class _SpotlightState extends ConsumerState<SpotlightPage> {
  SpotlightCategory _category = SpotlightCategory.all;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(spotlightFeedProvider(_category)),
        controller = ref.read(spotlightFeedProvider(_category).notifier);
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.discoverPageLabel),
        actions: const [BrowseHomeAction()],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final category in SpotlightCategory.values)
                  ChoiceChip(
                    label: Text(
                      category == SpotlightCategory.all
                          ? context.l10n.all
                          : context.l10n.manga,
                    ),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            if (demo)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(context.l10n.spotlightPageChild),
              ),
            if (state.isInitialLoading || state.isRefreshing)
              const LinearProgressIndicator(),
            if (state.initialError != null)
              requiresArtworkLogin(state.initialError!)
                  ? const ArtworkLoginMessage()
                  : TextButton(
                      onPressed: controller.refresh,
                      child: Text(context.l10n.spotlightPageChild2),
                    ),
            if (state.hasLoaded && state.items.isEmpty)
              Padding(
                padding: EdgeInsets.all(24),
                child: Text(context.l10n.spotlightPageChild3),
              ),
            if (state.refreshError != null)
              TextButton(
                onPressed: controller.refresh,
                child: Text(context.l10n.spotlightPageChild4),
              ),
            for (final article in state.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push(
                      '/spotlights/${article.id}',
                      extra: article,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (article.thumbnail != null)
                          SizedBox(
                            height: 180,
                            child: AppImage(uri: article.thumbnail),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                article.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (article.category.isNotEmpty)
                                Text(article.category),
                              if (article.publishedAt != null)
                                Text(
                                  article.publishedAt!
                                      .toIso8601String()
                                      .substring(0, 10),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (state.isLoadingMore) const LinearProgressIndicator(),
            if (state.loadMoreError != null || state.canLoadMore)
              TextButton(
                onPressed: state.isLoadingMore
                    ? null
                    : () => controller.loadMore(),
                child: Text(
                  state.loadMoreError != null
                      ? context.l10n.spotlightPageChild5
                      : context.l10n.spotlightPageChild6,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SpotlightDetailPage extends ConsumerWidget {
  const SpotlightDetailPage({required this.id, this.article, super.key});
  final String id;
  final SpotlightArticle? article;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = article?.id == id ? article : null;
    final valid = RegExp(r'^[1-9]\d*$').hasMatch(id);
    final url = data != null
        ? spotlightArticleUri(data.url.toString())
        : (valid ? Uri.https('www.pixivision.net', '/zh/a/$id') : null);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.spotlightPageTitle),
        actions: const [BrowseHomeAction()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            data?.title ?? context.l10n.spotlightPageChildren,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),
          if (data?.body != null) ...[
            Text(data!.body!, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            for (final work in data.relatedArtworkIds)
              _RelatedArtwork(id: work),
          ] else if (url != null) ...[
            Text(context.l10n.spotlightPageChildren2),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => openSettingsLink(context, ref, url),
              icon: const Icon(Icons.open_in_new),
              label: Text(context.l10n.spotlightPageLabel),
            ),
          ] else
            Text(context.l10n.spotlightPageChildren3),
        ],
      ),
    );
  }
}

class _RelatedArtwork extends ConsumerWidget {
  const _RelatedArtwork({required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(artworkProvider(id))
      .when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => TextButton(
          onPressed: () => ref.invalidate(artworkProvider(id)),
          child: Text(context.l10n.spotlightPageChild7),
        ),
        data: (d) => InkWell(
          onTap: () => context.push('/artworks/$id'),
          child: Column(
            children: [
              SizedBox(height: 210, child: ArtworkImage(artwork: d.artwork)),
              Text(d.artwork.title),
            ],
          ),
        ),
      );
}

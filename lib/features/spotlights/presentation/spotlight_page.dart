import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../core/config/app_data_mode.dart';
import '../../artworks/application/artwork_account_scope.dart';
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
    ref.listen(artworkAccountScopeProvider, (previous, next) {
      if (previous != next) setState(() => _category = SpotlightCategory.all);
    });
    final state = ref.watch(spotlightFeedProvider(_category));
    final controller = ref.read(spotlightFeedProvider(_category).notifier);
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final scope = ref.watch(artworkAccountScopeProvider);
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    void open(SpotlightArticle article) =>
        context.push('/spotlights/${article.id}', extra: article);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BrowseBackHeader(
              key: const ValueKey('spotlight-header'),
              title: 'Pixivision',
              homeWhenDirect: true,
              actions: [
                PopupMenuButton<SpotlightCategory>(
                  key: const ValueKey('spotlight-category'),
                  tooltip: l.spotlightCategory,
                  icon: const AppGlyphIcon(AppGlyph.sliders, size: 20),
                  initialValue: _category,
                  onSelected: (v) => setState(() => _category = v),
                  itemBuilder: (_) => [
                    for (final category in SpotlightCategory.values)
                      PopupMenuItem(
                        value: category,
                        child: Text(
                          category == SpotlightCategory.all ? l.all : l.manga,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 4),
              ],
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  final forward =
                      (n is ScrollUpdateNotification &&
                          (n.scrollDelta ?? 0) > 0) ||
                      (n is OverscrollNotification && n.overscroll > 0);
                  if (n.depth == 0 &&
                      forward &&
                      n.metrics.extentAfter < 250 &&
                      state.items.isNotEmpty &&
                      state.canAutoLoadMore) {
                    unawaited(controller.loadMore(automatic: true));
                  }
                  return false;
                },
                child: RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: ListView(
                    key: PageStorageKey(('spotlight-scroll', scope, _category)),
                    padding: EdgeInsets.zero,
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (state.isInitialLoading || state.isRefreshing)
                        const LinearProgressIndicator(),
                      if (state.initialError != null)
                        requiresArtworkLogin(state.initialError)
                            ? const ArtworkLoginMessage()
                            : PageMessage(
                                title: l.browseSpotlightFailed,
                                action: TextButton(
                                  onPressed: controller.refresh,
                                  child: Text(l.browseSpotlightRetry),
                                ),
                              ),
                      if (state.refreshError != null)
                        requiresArtworkLogin(state.refreshError)
                            ? const ArtworkLoginMessage()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(l.spotlightPageChild4),
                                    ),
                                    TextButton(
                                      onPressed: controller.refresh,
                                      child: Text(l.retry),
                                    ),
                                  ],
                                ),
                              ),
                      if (state.hasLoaded && state.items.isEmpty)
                        PageMessage(title: l.spotlightPageChild3),
                      if (state.items.isNotEmpty) ...[
                        _SpotlightHero(
                          article: state.items.first,
                          onTap: () => open(state.items.first),
                        ),
                        Padding(
                          key: const ValueKey('spotlight-section'),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 40),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                l.spotlightPast,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 19 / 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        for (final article in state.items.skip(1))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                _SpotlightArticleRow(
                                  article: article,
                                  onTap: () => open(article),
                                ),
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: colors.outlineVariant,
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (state.isLoadingMore) const LinearProgressIndicator(),
                      if (state.cursorLoopDetected)
                        TextButton(
                          onPressed: controller.refresh,
                          child: Text(l.refreshAgain),
                        )
                      else if (state.loadMoreError != null &&
                          requiresArtworkLogin(state.loadMoreError))
                        const ArtworkLoginMessage()
                      else if (state.canLoadMore || state.loadMoreError != null)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(
                            child: TextButton(
                              key: const ValueKey('spotlight-load-more'),
                              onPressed: state.isLoadingMore
                                  ? null
                                  : () => controller.loadMore(),
                              child: Text(
                                state.loadMoreError != null
                                    ? l.retryLoadMore
                                    : state.items.isEmpty
                                    ? l.continueLoading
                                    : l.loadMore,
                              ),
                            ),
                          ),
                        )
                      else if (state.hasLoaded && state.items.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l.spotlightEnd,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (demo)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l.spotlightPageChild,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _spotlightDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';

class _SpotlightHero extends StatelessWidget {
  const _SpotlightHero({required this.article, required this.onTap});
  final SpotlightArticle article;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(19) / 19;
    return Semantics(
      button: true,
      label: article.title,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          key: const ValueKey('spotlight-hero'),
          height: 180 + (scale - 1).clamp(0, double.infinity) * 100,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(uri: article.thumbnail),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x330B0C0E), Color(0xD90B0C0E)],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  constraints: const BoxConstraints(minHeight: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.l10n.spotlightLatest,
                    style: const TextStyle(
                      fontSize: 9,
                      height: 16 / 9,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 44,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        height: 28 / 19,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (article.publishedAt case final date?) ...[
                      const SizedBox(height: 8),
                      Text(
                        _spotlightDate(date),
                        style: const TextStyle(
                          fontSize: 10,
                          height: 14 / 10,
                          color: Color(0xB3FFFFFF),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightArticleRow extends StatelessWidget {
  const _SpotlightArticleRow({required this.article, required this.onTap});
  final SpotlightArticle article;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: article.title,
    onTap: onTap,
    excludeSemantics: true,
    child: InkWell(
      key: ValueKey('spotlight-article-${article.id}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  key: ValueKey('spotlight-thumb-${article.id}'),
                  width: 80,
                  height: 64,
                  child: AppImage(uri: article.thumbnail),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 17 / 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (article.publishedAt case final date?) ...[
                      const SizedBox(height: 4),
                      Text(
                        _spotlightDate(date),
                        style: TextStyle(
                          fontSize: 9,
                          height: 13 / 9,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppGlyphIcon(
                AppGlyph.chevronRight,
                size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    ),
  );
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

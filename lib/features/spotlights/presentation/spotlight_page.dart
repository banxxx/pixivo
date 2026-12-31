import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../core/config/app_data_mode.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../application/spotlight_providers.dart';
import '../domain/spotlight.dart';

export 'spotlight_detail_page.dart';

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
    final emptyFailure =
        state.initialError ?? (state.items.isEmpty ? state.refreshError : null);
    final busy =
        state.isInitialLoading || state.isRefreshing || state.isLoadingMore;
    final controller = ref.read(spotlightFeedProvider(_category).notifier);
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final scope = ref.watch(artworkAccountScopeProvider);
    final l = context.l10n, colors = BrowseSurface.colorsOf(context);
    void open(SpotlightArticle article) =>
        context.push('/spotlights/${article.id}', extra: article);
    return BrowseSurface(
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
                  icon: const AppGlyphIcon(
                    AppGlyph.slidersHorizontal,
                    size: 20,
                  ),
                  initialValue: _category,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (v) => setState(() => _category = v),
                  itemBuilder: (_) => [
                    for (final category in SpotlightCategory.values)
                      PopupMenuItem(
                        value: category,
                        child: Semantics(
                          selected: category == _category,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  category == SpotlightCategory.all
                                      ? l.all
                                      : l.manga,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: category == _category
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: category == _category
                                        ? colors.primary
                                        : colors.onSurface,
                                  ),
                                ),
                              ),
                              if (category == _category) ...[
                                const SizedBox(width: 8),
                                AppGlyphIcon(
                                  AppGlyph.check,
                                  size: 16,
                                  color: colors.primary,
                                ),
                              ],
                            ],
                          ),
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
                      if (emptyFailure != null)
                        requiresArtworkLogin(emptyFailure)
                            ? const ArtworkLoginMessage()
                            : PageMessage(
                                title: l.browseSpotlightFailed,
                                action: TextButton(
                                  onPressed: controller.refresh,
                                  child: Text(l.browseSpotlightRetry),
                                ),
                              ),
                      if (state.refreshError != null && state.items.isNotEmpty)
                        requiresArtworkLogin(state.refreshError)
                            ? const ArtworkLoginMessage(
                                placement: MessagePlacement.inline,
                              )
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
                      if (state.hasLoaded &&
                          state.items.isEmpty &&
                          !busy &&
                          emptyFailure == null &&
                          state.loadMoreError == null &&
                          !state.cursorLoopDetected)
                        PageMessage(
                          title: state.canLoadMore
                              ? l.searchLoadedEmpty
                              : l.spotlightPageChild3,
                        ),
                      if (state.items.isNotEmpty) ...[
                        _SpotlightHero(
                          article: state.items.first,
                          onTap: () => open(state.items.first),
                        ),
                        if (state.items.length > 1)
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
                                    fontWeight: FontWeight(470),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        for (final (index, article) in state.items.indexed.skip(
                          1,
                        ))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                _SpotlightArticleRow(
                                  article: article,
                                  onTap: () => open(article),
                                ),
                                if (index < state.items.length - 1)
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
                        const ArtworkLoginMessage(
                          placement: MessagePlacement.footer,
                        )
                      else if (state.canLoadMore || state.loadMoreError != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: Center(
                            child: TextButton(
                              key: const ValueKey('spotlight-load-more'),
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    state.loadMoreError != null ||
                                        state.items.isEmpty
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                textStyle: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontSize: 11),
                              ),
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
                      else if (state.hasLoaded &&
                          state.items.isNotEmpty &&
                          !busy &&
                          state.nextCursor == null)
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
    final actions = AppActionColors.of(context);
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
                    color: actions.fill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.l10n.spotlightLatest,
                    style: TextStyle(
                      fontSize: 9,
                      height: 16 / 9,
                      color: actions.onFill,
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
                        fontWeight: FontWeight(470),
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
                color: BrowseSurface.mutedIcon(context),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

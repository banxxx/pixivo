import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../../novels/presentation/novel_widgets.dart';

class ArtistNovelFeed extends ConsumerWidget {
  const ArtistNovelFeed({
    required this.query,
    required this.prefix,
    this.onRefreshProfile,
    this.total,
    this.itemBuilder,
    this.footer,
    super.key,
  });
  final NovelQuery query;
  final List<Widget> prefix;
  final Future<void> Function()? onRefreshProfile;
  final int? total;
  final Widget Function(BuildContext, Novel, Novel?)? itemBuilder;
  final Widget? footer;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(novelFeedProvider(query)),
        ctl = ref.read(novelFeedProvider(query).notifier),
        l = context.l10n;
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          ctl.refresh(),
          if (onRefreshProfile != null) onRefreshProfile!(),
        ]);
      },
      child: CustomScrollView(
        key: PageStorageKey((
          'artist-novels',
          query,
          ctl,
          ref.watch(artworkAccountScopeProvider),
        )),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ...prefix,
          if (state.isInitialLoading || state.isRefreshing)
            const SliverToBoxAdapter(child: LinearProgressIndicator()),
          if (state.initialError != null || state.refreshError != null)
            SliverToBoxAdapter(
              child: NovelError(
                state.initialError ?? state.refreshError,
                ctl.refresh,
              ),
            ),
          if (state.hasLoaded && state.items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.nextCursor != null
                      ? l.artistNoLoadedMatches
                      : l.novelBrowsePageChild7,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          SliverList.builder(
            itemCount: state.items.length,
            itemBuilder: (context, index) =>
                itemBuilder?.call(
                  context,
                  state.items[index],
                  index == 0 ? null : state.items[index - 1],
                ) ??
                ArtistNovelCard(novel: state.items[index]),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                if (state.loadMoreError != null)
                  NovelError(state.loadMoreError, () => ctl.loadMore()),
                if (state.isLoadingMore)
                  const CircularProgressIndicator()
                else if (state.canLoadMore)
                  TextButton(
                    onPressed: () => ctl.loadMore(),
                    child: Text(l.loadMore),
                  ),
                if (state.cursorLoopDetected)
                  TextButton(
                    onPressed: ctl.refresh,
                    child: Text(l.refreshAgain),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  child: Text(
                    query.kind == NovelFeedKind.artist
                        ? l.artistItemTotal(total?.toString() ?? '—')
                        : l.artistLoadedCount(state.items.length.toString()),
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (footer != null) SliverToBoxAdapter(child: footer!),
        ],
      ),
    );
  }
}

class ArtistNovelCard extends ConsumerWidget {
  const ArtistNovelCard({required this.novel, super.key});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(novelGateProvider(novel)),
        l = context.l10n,
        colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: AppSurface.frosted(
        showBorder: colors.brightness == Brightness.dark,
        cornerRadius: 16,
        child: InkWell(
          key: ValueKey('artist-novel-${novel.id}'),
          onTap: () => context.push('/novels/${Uri.encodeComponent(novel.id)}'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      key: ValueKey('artist-novel-cover-${novel.id}'),
                      width: 64,
                      height: 84,
                      child: gate == null && novel.cover != null
                          ? AppImage(uri: novel.cover, fit: BoxFit.cover)
                          : const Center(child: AppGlyphIcon(AppGlyph.book)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          gate == null ? novel.title : l.novelWidgetsTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (gate == null)
                          Wrap(
                            spacing: 6,
                            runSpacing: 3,
                            children: [
                              for (final tag in novel.tags.take(2))
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 6),
                        Text(
                          gate == null
                              ? l.artistNovelMeta(
                                  novel.textLength?.toString() ?? '—',
                                  novel.bookmarkCount?.toString() ?? '—',
                                )
                              : l.novelWidgetsSubtitle2,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.4,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppGlyphIcon(
                    AppGlyph.chevronRight,
                    size: 14,
                    color: colors.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artists/domain/artist_query.dart';
import '../../artists/presentation/artist_list_page.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/demo_social.dart';
import '../../content_control/domain/content_controls.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../../content_control/presentation/demo_social_sheet.dart';
import '../../discover/presentation/ranking_colors.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../../novels/presentation/novel_list_cover.dart';
import '../../novels/presentation/novel_browse_page.dart';
import '../../search/application/search_filters.dart';
import '../../search/presentation/search_artist_results.dart';
import '../../search/presentation/search_novel_results.dart';
import '../application/tag_providers.dart';
import '../domain/tag_actions.dart';
import 'tag_actions_sheet.dart';
import 'tag_artwork_row.dart';

class TagDetailPage extends ConsumerWidget {
  const TagDetailPage({
    required this.tag,
    this.initialNovels = false,
    super.key,
  });
  final bool initialNovels;
  final String tag;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String name;
    try {
      name = normalizeTag(tag);
    } on ArgumentError {
      final router = GoRouter.maybeOf(context);
      final canPop = router?.canPop() ?? Navigator.of(context).canPop();
      return Scaffold(
        body: SafeArea(
          child: PageMessage(
            title: context.l10n.tagInvalid,
            glyph: AppGlyph.tag,
            action: canPop
                ? TextButton(
                    key: const ValueKey('tag-back'),
                    onPressed: () =>
                        router != null ? router.pop() : Navigator.pop(context),
                    child: Text(
                      MaterialLocalizations.of(context).backButtonTooltip,
                    ),
                  )
                : router == null
                ? null
                : TextButton(
                    onPressed: () => router.go('/home'),
                    child: Text(context.l10n.contentBrowseRecommended),
                  ),
          ),
        ),
      );
    }
    final body = _TagDetailBody(
      key: ValueKey((
        name,
        initialNovels,
        ref.watch(artworkAccountScopeProvider),
      )),
      tag: name,
      initialNovels: initialNovels,
    );
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.light) return body;
    final colors = rankingColors(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        extensions: [
          ...theme.extensions.values.where((item) => item is! AppSurfaces),
          AppSurfaces.of(context).copyWith(
            panel: const Color(0xF2202630),
            panelEdge: const Color(0x14FFFFFF),
          ),
        ],
        textTheme: theme.textTheme.apply(
          bodyColor: colors.onSurface,
          displayColor: colors.onSurface,
        ),
      ),
      child: body,
    );
  }
}

enum _Resource { artworks, manga, novels, artists }

class _TagDetailBody extends ConsumerStatefulWidget {
  const _TagDetailBody({
    required this.tag,
    required this.initialNovels,
    super.key,
  });
  final bool initialNovels;
  final String tag;
  @override
  ConsumerState<_TagDetailBody> createState() => _TagDetailBodyState();
}

class _TagDetailBodyState extends ConsumerState<_TagDetailBody> {
  late _Resource _kind = widget.initialNovels
      ? _Resource.novels
      : _Resource.artworks;
  bool _list = false, _busy = false;
  Object get _owner => (
    widget.tag,
    ref.read(artworkAccountScopeProvider),
    ref.read(contentControlsRepositoryProvider),
    ref.read(tagActionsProvider),
  );
  bool _current(Object owner) => mounted && owner == _owner;
  void _message(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _more(BuildContext anchor, {required bool listMode}) async {
    if (_busy) return;
    final owner = _owner;
    final box = anchor.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    final action = await showAppBottomSheet<TagMenuAction>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: listMode ? Colors.transparent : const Color(0x52000000),
      builder: (_) => TagActionsSheet(tag: widget.tag),
    );
    if (!_current(owner) || action == null) return;
    await _run(action, origin);
  }

  Future<void> _run(TagMenuAction action, Rect origin) async {
    if (_busy) return;
    final owner = _owner, l = context.l10n;
    final actions = ref.read(tagActionsProvider);
    if (action == TagMenuAction.reloadRules) {
      ref.invalidate(contentControlsProvider);
      return;
    }
    setState(() => _busy = true);
    try {
      switch (action) {
        case TagMenuAction.report:
          await showDemoSocialSheet(context, (
            SampleAction.tagReport,
            widget.tag,
          ), '#${widget.tag}');
        case TagMenuAction.share:
          final result =
              await actions?.share(
                widget.tag,
                origin: TagShareOrigin(
                  origin.left,
                  origin.top,
                  origin.width,
                  origin.height,
                ),
              ) ??
              TagShareOutcome.unavailable;
          if (_current(owner)) {
            if (result == TagShareOutcome.shared) _message(l.tagShared);
            if (result == TagShareOutcome.unavailable) {
              _message(l.tagShareUnavailable);
            }
          }
        case TagMenuAction.copy:
          if (actions == null) throw StateError('Tag actions are unavailable.');
          await actions.copyLink(widget.tag);
          if (_current(owner)) _message(l.tagCopied);
        case TagMenuAction.open:
          final opened = await actions?.open(widget.tag) ?? false;
          if (_current(owner) && !opened) _message(l.tagOpenFailed);
        case TagMenuAction.visibility:
          final controls = ref.read(contentControlsProvider);
          if (controls.isRestoring ||
              controls.isSaving ||
              controls.restoreFailed) {
            return;
          }
          final rule = HiddenContentRule(
            kind: HiddenContentKind.tag,
            value: widget.tag,
          );
          final hidden = controls.value.rules.contains(rule);
          final confirmed = await showAppDialog<bool>(
            context: context,
            builder: (context) => TagActionScopeGuard(
              child: AlertDialog(
                key: const ValueKey('tag-visibility-confirm'),
                scrollable: true,
                title: Text(hidden ? l.tagUnhide : l.tagHide),
                content: Text(hidden ? l.tagUnhideConfirm : l.tagHideConfirm),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(l.cancel),
                  ),
                  FilledButton(
                    key: const ValueKey('tag-visibility-apply'),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(hidden ? l.tagUnhide : l.tagHide),
                  ),
                ],
              ),
            ),
          );
          if (!_current(owner) || confirmed != true) return;
          final controller = ref.read(contentControlsProvider.notifier);
          final saved = hidden
              ? await controller.removeRule(rule)
              : await controller.addRule(rule);
          if (_current(owner)) {
            _message(
              saved ? (hidden ? l.tagUnhidden : l.tagHidden) : l.tagSaveFailed,
            );
          }
        case TagMenuAction.reloadRules:
          break;
      }
    } catch (_) {
      if (_current(owner)) _message(l.tagActionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final scope = ref.watch(artworkAccountScopeProvider);
    final query = SearchFeedQuery(
      word: widget.tag,
      target: SearchTarget.exactMatchForTags,
    );
    final artworkKind = _kind == _Resource.artworks || _kind == _Resource.manga;
    final novels = _kind == _Resource.novels;
    final novelsQuery = NovelQuery(
      kind: NovelFeedKind.search,
      word: widget.tag,
      target: NovelSearchTarget.exactMatchForTags,
    );
    final novelCover = novels
        ? ref
              .watch(novelFeedProvider(novelsQuery))
              .items
              .where(
                (item) =>
                    item.cover != null &&
                    ref.watch(novelGateProvider(item)) == null,
              )
              .firstOrNull
              ?.cover
        : null;
    final source = artworkKind ? ref.watch(artworkFeedProvider(query)) : null;
    final controller = artworkKind
        ? ref.read(artworkFeedProvider(query).notifier)
        : null;
    final state = source == null
        ? null
        : projectSearchFeed(
            source,
            const SearchFilters(target: SearchTarget.exactMatchForTags),
            manga: _kind == _Resource.manga,
          );
    final preview = source?.items
        .where((a) => ref.watch(artworkContentGateProvider(a)) == null)
        .firstOrNull;
    final selectedChipColor =
        colors.brightness == Brightness.dark ||
            colors.primary == AppColors.accent
        ? colors.primary
        : colors.onPrimaryContainer;
    final intro = Column(
      children: [
        _TagHeader(
          tag: widget.tag,
          artwork: preview,
          novels: novels,
          novelCover: novelCover,
          count:
              ref.watch(demoSocialOwnerProvider) != null &&
                  source != null &&
                  source.hasLoaded &&
                  source.nextCursor == null &&
                  source.initialError == null
              ? source.items
                    .where(
                      (a) => ref.watch(artworkContentGateProvider(a)) == null,
                    )
                    .length
              : null,
          description: _kind == _Resource.artists
              ? l.tagArtistSource
              : _kind == _Resource.novels
              ? l.tagNovelSource
              : l.tagArtworkSource,
        ),
        Container(
          key: const ValueKey('tag-section'),
          width: double.infinity,
          // The tab hit areas use the eight pixels of space below the heading.
          constraints: const BoxConstraints(minHeight: 28),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            _kind == _Resource.artists
                ? l.searchMatchingArtists
                : _kind == _Resource.novels
                ? l.novelDiscoveryTagWorks
                : l.tagLatest,
            style: const TextStyle(
              fontSize: 13,
              height: 20 / 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Row(
          key: const ValueKey('tag-resource-tabs'),
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 13),
                child: Row(
                  children: [
                    for (final entry in [
                      (_Resource.artworks, l.illustrations),
                      (_Resource.manga, l.manga),
                      (_Resource.novels, l.novels),
                      (_Resource.artists, l.searchUsers),
                    ])
                      Semantics(
                        selected: _kind == entry.$1,
                        inMutuallyExclusiveGroup: true,
                        button: true,
                        child: InkWell(
                          key: ValueKey('tag-kind-${entry.$1.name}'),
                          onTap: () => setState(() => _kind = entry.$1),
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            padding: const EdgeInsets.fromLTRB(3, 16, 3, 8),
                            child: Container(
                              key: ValueKey('tag-chip-${entry.$1.name}'),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 24,
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: _kind == entry.$1
                                    ? colors.rankingSelected
                                    : colors.surfaceContainerLow,
                              ),
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 16 / 11,
                                  fontWeight: _kind == entry.$1
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: _kind == entry.$1
                                      ? selectedChipColor
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('tag-view-toggle'),
              tooltip: novels
                  ? l.novelDiscoveryTagWorks
                  : _list
                  ? l.tagGridView
                  : l.tagListView,
              style: IconButton.styleFrom(
                padding: const EdgeInsetsDirectional.only(start: 6, top: 8),
                foregroundColor: colors.rankingMuted,
              ),
              onPressed: artworkKind
                  ? () => setState(() => _list = !_list)
                  : null,
              icon: novels
                  ? const Icon(Icons.format_list_bulleted_rounded, size: 18)
                  : const AppGlyphIcon(AppGlyph.layoutGrid),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              key: const ValueKey('tag-topbar'),
              height: 52,
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('tag-back'),
                    style: IconButton.styleFrom(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      foregroundColor: colors.onSurface,
                    ),
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/discover'),
                    icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                  ),
                  const Spacer(),
                  Builder(
                    builder: (anchor) => IconButton(
                      key: const ValueKey('tag-share'),
                      tooltip: l.tagShare,
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        alignment: AlignmentDirectional.centerEnd,
                        foregroundColor: colors.onSurface,
                      ),
                      onPressed: _busy
                          ? null
                          : () {
                              final box =
                                  anchor.findRenderObject()! as RenderBox;
                              _run(
                                TagMenuAction.share,
                                box.localToGlobal(Offset.zero) & box.size,
                              );
                            },
                      icon: const AppGlyphIcon(AppGlyph.shareOutline, size: 22),
                    ),
                  ),
                  Builder(
                    builder: (anchor) => IconButton(
                      key: const ValueKey('tag-more'),
                      tooltip: l.tagMore,
                      style: IconButton.styleFrom(
                        padding: const EdgeInsetsDirectional.only(start: 2),
                        foregroundColor: colors.onSurface,
                      ),
                      onPressed: _busy
                          ? null
                          : () => _more(anchor, listMode: artworkKind && _list),
                      icon: const AppGlyphIcon(AppGlyph.more, size: 22),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
            Expanded(
              child: artworkKind
                  ? ArtworkFeedView(
                      state: state!,
                      onRefresh: controller!.refresh,
                      onLoadMore: controller.loadMore,
                      scrollKey: const ValueKey('tag-feed'),
                      scrollIdentity: (query, controller, scope, _kind, _list),
                      slivers: [
                        SliverToBoxAdapter(child: intro),
                        ArtworkFeedSliver(
                          state: state,
                          onRefresh: controller.refresh,
                          onLoadMore: controller.loadMore,
                          partialEmptyMessage: l.tagLoadedEmpty,
                          emptyWidget:
                              source!.items.isNotEmpty &&
                                  state.nextCursor == null &&
                                  state.snapshotSavedAt == null
                              ? PageMessage(
                                  title: l.searchLoadedEmpty,
                                  message: l.tagEmpty,
                                  glyph: AppGlyph.slidersHorizontal,
                                )
                              : null,
                          emptyTitle: state.snapshotSavedAt != null
                              ? l.searchLoadedEmpty
                              : l.searchNoArtworks,
                          emptyMessage: state.snapshotSavedAt != null
                              ? l.tagSnapshotEmpty
                              : l.tagEmpty,
                          artworkSliver: _list
                              ? SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  sliver: SliverList.separated(
                                    itemCount: state.items.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (_, i) =>
                                        TagArtworkRow(artwork: state.items[i]),
                                  ),
                                )
                              : ArtworkGrid(
                                  artworks: state.items,
                                  cardBuilder: (a) => _TagGridCard(artwork: a),
                                ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    )
                  : _kind == _Resource.novels
                  ? NovelFeedList(
                      query: novelsQuery,
                      moreLabelSize: 9,
                      header: intro,
                      itemBuilder: (_, novel) =>
                          SearchNovelRow.discovery(novel: novel),
                    )
                  : ArtistListView(
                      query: ArtistQuery.search(widget.tag),
                      header: intro,
                      itemBuilder: (_, item) => SearchArtistRow(preview: item),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagGridCard extends ConsumerWidget {
  const _TagGridCard({required this.artwork});
  final Artwork artwork;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(artworkContentGateProvider(artwork)) == null
      ? ArtworkCard(artwork: artwork, bottomSpacing: 0, showAiBadge: true)
      : SizedBox(
          height: 180,
          child: ArtworkContentGuard(
            artwork: artwork,
            child: const SizedBox.shrink(),
          ),
        );
}

class _TagHeader extends ConsumerWidget {
  const _TagHeader({
    required this.tag,
    required this.description,
    this.artwork,
    required this.novels,
    this.novelCover,
    this.count,
  });
  final int? count;
  final bool novels;
  final Uri? novelCover;
  final String tag, description;
  final Artwork? artwork;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(20) > 28;
    final identity = Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox.square(
            key: const ValueKey('tag-header-thumb'),
            dimension: 40,
            child: novels
                ? NovelListCover(uri: novelCover, minDecodeWidth: 120)
                : artwork == null
                ? const AppGlyphIcon(AppGlyph.tag, size: 24)
                : ArtworkImage(artwork: artwork!, compactPlaceholder: true),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '#$tag',
                key: const ValueKey('tag-name'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                novels
                    ? '${l.novels} · ${l.searchFiltersSheetSearchTargetLabel2}'
                    : count == null
                    ? l.tagStatsUnavailable
                    : '${l.samplePeriod} · ${l.historyCount(count!)}',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final demo = ref.watch(demoSocialOwnerProvider) != null;
    final target = (SampleAction.followTag, tag);
    final followed = demo && ref.watch(sampleChoiceProvider(target)) != null;
    final follow = Tooltip(
      triggerMode: demo ? null : TooltipTriggerMode.longPress,
      message: demo
          ? (followed ? l.sampleFollowed : l.tagFollow)
          : l.tagFollowUnavailable,
      child: FilledButton(
        key: ValueKey(demo ? 'tag-follow-demo' : 'tag-follow-unavailable'),
        onPressed: demo
            ? () => ref.read(demoSocialProvider.notifier).toggle(target)
            : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size(78, 28),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          shape: const StadiumBorder(),
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: colors.rankingAction,
          foregroundColor: colors.onRankingAction,
          disabledBackgroundColor: colors.surfaceContainerHighest,
          disabledForegroundColor: colors.onSurfaceVariant,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            AppGlyphIcon(followed ? AppGlyph.check : AppGlyph.plus, size: 13),
            Text(
              followed ? l.sampleFollowed : l.tagFollow,
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
    return Container(
      key: const ValueKey('tag-header'),
      constraints: BoxConstraints(minHeight: novels ? 80 : 97),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (large) ...[
            identity,
            Align(alignment: Alignment.centerRight, child: follow),
          ] else
            Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 8),
                follow,
              ],
            ),
          SizedBox(height: novels ? 4 : 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 11,
              height: 17 / 11,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

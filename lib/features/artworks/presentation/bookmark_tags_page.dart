import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/page_header.dart';
import '../application/bookmark_tags_controller.dart';
import '../application/favorites_scope.dart';
import '../application/global_tag_actions.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tag_components.dart';
import 'widgets/favorites_components.dart';
import 'widgets/global_tag_dialog.dart';

class BookmarkTagsPage extends ConsumerStatefulWidget {
  const BookmarkTagsPage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  @override
  ConsumerState<BookmarkTagsPage> createState() => _BookmarkTagsPageState();
}

class _BookmarkTagsPageState extends ConsumerState<BookmarkTagsPage> {
  late BookmarkVisibility _visibility = widget.initialVisibility;
  final _search = TextEditingController();
  String? _activeTag;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      favoritesScopeProvider,
      (_, _) => setState(() {
        _activeTag = null;
        _visibility = BookmarkVisibility.public;
        _search.clear();
      }),
    );
    final scope = ref.watch(favoritesScopeProvider),
        s = context.l10n,
        c = Theme.of(context).colorScheme;
    final userId = scope.userId;
    final actions = AppActionColors.of(context);
    void addTag() =>
        context.push('/bookmarks/tags/new?visibility=${_visibility.name}');
    final bar = AppBar(
      toolbarHeight: 52,
      titleSpacing: 0,
      leadingWidth: 48,
      leading: IconButton(
        tooltip: s.back,
        icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/bookmarks');
          }
        },
      ),
      title: Text(s.bookmarkTagsPageTitle, style: favoritesText(context, 17)),
      actions: [
        IconButton(
          key: const ValueKey('bookmark-tags-new'),
          tooltip: s.tagsAddTooltip,
          onPressed: userId == null ? null : addTag,
          icon: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: actions.soft,
              shape: BoxShape.circle,
            ),
            child: AppGlyphIcon(AppGlyph.plus, size: 18, color: actions.onSoft),
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
    if (userId == null) {
      return Scaffold(appBar: bar, body: const ArtworkLoginMessage());
    }
    final query = BookmarkTagsQuery(userId: userId, visibility: _visibility);
    final state = ref.watch(bookmarkTagsProvider(query)),
        controller = ref.read(bookmarkTagsProvider(query).notifier);
    final text = _search.text.trim().toLowerCase();
    final tags = state.items
        .where((tag) => tag.name.toLowerCase().contains(text))
        .toList();
    final count = !state.hasLoaded
        ? s.tagsCountUnknown
        : state.items.isEmpty
        ? tagVisibilityLabel(context, _visibility)
        : state.nextCursor != null || state.cursorLoopDetected
        ? s.bookmarkTagsSheetChild7('${state.items.length}')
        : s.bookmarkTagsSheetChild6('${state.items.length}');
    return Scaffold(
      appBar: bar,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            s.tagsMenuHint,
            style: favoritesText(context, 10, secondary: true),
            textAlign: TextAlign.center,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (text.isEmpty &&
                n.depth == 0 &&
                n is ScrollUpdateNotification &&
                (n.scrollDelta ?? 0) > 0 &&
                n.metrics.extentAfter < 100 &&
                state.canAutoLoadMore) {
              unawaited(controller.loadMore(automatic: true));
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              key: ValueKey(('tag-manager-scroll', scope, _visibility)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    key: const ValueKey('tag-sync-banner'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: ArtworkActionTheme(
                      child: AppSurface.frosted(
                        cornerRadius: 12,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              AppGlyphIcon(
                                AppGlyph.shieldCheck,
                                size: 18,
                                color: actions.onSoft,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ref.watch(
                                                globalTagActionsProvider(
                                                  TagCollection.artworks,
                                                ),
                                              ) ==
                                              null
                                          ? s.tagsSync
                                          : s.tagDemoScope,
                                      style: favoritesText(context, 11),
                                    ),
                                    Text(
                                      s.tagsSeparate,
                                      style: favoritesText(
                                        context,
                                        9,
                                        secondary: true,
                                      ),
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
                ),
                SliverToBoxAdapter(
                  child: TagVisibilityTabs(
                    value: _visibility,
                    onChanged: (v) => setState(() {
                      _visibility = v;
                      _search.clear();
                    }),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PendingTagCheck(
                    collection: TagCollection.artworks,
                    visibility: _visibility,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                    child: TextField(
                      key: const ValueKey('tag-manager-search'),
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: favoritesText(context, 11),
                      decoration:
                          CollectionStyle.field(
                            context,
                            s.favoritesSearchLoadedTags,
                            search: true,
                          ).copyWith(
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 36,
                            ),
                            prefixIcon: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: AppGlyphIcon(
                                AppGlyph.search,
                                size: 15,
                                color: AppColors.commentMutedIconFor(
                                  c.brightness,
                                ),
                              ),
                            ),

                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    key: const ValueKey('tag-manager-clear'),
                                    tooltip: s.clear,
                                    onPressed: () => setState(_search.clear),
                                    icon: Icon(
                                      Icons.highlight_off,
                                      size: 15,
                                      color: c.onSurfaceVariant,
                                    ),
                                  ),
                          ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    key: const ValueKey('tag-manager-summary'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            count,
                            style: favoritesText(context, 10, secondary: true),
                          ),
                        ),
                        Text(
                          s.tagsServerOrder,
                          style: favoritesText(context, 9, secondary: true),
                        ),
                      ],
                    ),
                  ),
                ),
                if (state.isInitialLoading)
                  const SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.initialError != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: s.bookmarkTagsSheetTitle3,
                      action: TextButton(
                        key: const ValueKey('tag-manager-retry'),
                        onPressed: controller.refresh,
                        child: Text(s.retry),
                      ),
                    ),
                  )
                else ...[
                  if (state.isRefreshing)
                    const SliverToBoxAdapter(child: LinearProgressIndicator()),
                  if (state.refreshError != null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        key: const ValueKey('tag-manager-retry'),
                        onPressed: controller.refresh,
                        child: Text(s.bookmarkTagsSheetTitle4),
                      ),
                    ),
                  if (tags.isEmpty &&
                      !state.isRefreshing &&
                      !state.isLoadingMore &&
                      state.refreshError == null &&
                      state.loadMoreError == null &&
                      !state.cursorLoopDetected)
                    if (state.canLoadMore)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            text.isEmpty
                                ? s.favoritesMoreTagsHint
                                : s.favoritesNoLoadedTagMatch,
                            textAlign: TextAlign.center,
                            style: favoritesText(context, 12, secondary: true),
                          ),
                        ),
                      )
                    else
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: PageMessage(
                          glyph: text.isEmpty ? AppGlyph.tag : AppGlyph.search,
                          title: text.isEmpty ? s.ntEmpty : s.ntNoMatch,
                          message: text.isEmpty
                              ? s.favoritesTagsEmptyHint
                              : s.favoritesNoLoadedTagMatch,
                          action: TextButton(
                            onPressed: text.isEmpty
                                ? addTag
                                : () => setState(_search.clear),
                            child: Text(
                              text.isEmpty ? s.ntAdd : s.ntClearSearch,
                            ),
                          ),
                        ),
                      ),
                  SliverList.list(
                    children: [
                      for (final tag in tags)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Material(
                            color: _activeTag == tag.name
                                ? CollectionStyle.raised(context)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              key: ValueKey('tag-manager-row-${tag.name}'),
                              onTap: () => context.push(
                                Uri(
                                  path: '/bookmarks/tags/view',
                                  queryParameters: {
                                    'visibility': _visibility.name,
                                    'tag': tag.name,
                                  },
                                ).toString(),
                              ),
                              onLongPress: () async {
                                setState(() => _activeTag = tag.name);
                                try {
                                  final saved = await showBookmarkTagActions(
                                    context,
                                    ref,
                                    scope,
                                    tag,
                                    _visibility,
                                  );
                                  if (mounted &&
                                      saved &&
                                      scope ==
                                          ref.read(favoritesScopeProvider)) {
                                    setState(_search.clear);
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _activeTag = null);
                                  }
                                }
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 58,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: actions.soft,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.tag,
                                          size: 18,
                                          color: actions.onSoft,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              tag.name,
                                              style: favoritesText(
                                                context,
                                                12,
                                                weight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              tag.count == null
                                                  ? tagVisibilityLabel(
                                                      context,
                                                      _visibility,
                                                    )
                                                  : s.tagsRowCount(
                                                      tag.count!,
                                                      tagVisibilityLabel(
                                                        context,
                                                        _visibility,
                                                      ),
                                                    ),
                                              style: favoritesText(
                                                context,
                                                10,
                                                secondary: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_visibility ==
                                          BookmarkVisibility.private)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                          ),
                                          child: ExcludeSemantics(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: CollectionStyle.raised(
                                                  context,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                s.privateVisibility,
                                                style: favoritesText(
                                                  context,
                                                  9,
                                                  secondary: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      AppGlyphIcon(
                                        AppGlyph.chevronRight,
                                        size: 14,
                                        color: c.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (state.isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.cursorLoopDetected &&
                      !state.isRefreshing &&
                      state.refreshError == null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: controller.refresh,
                        child: Text(s.bookmarkTagsSheetChild2),
                      ),
                    )
                  else if (state.canLoadMore)
                    SliverToBoxAdapter(
                      child: TextButton(
                        key: const ValueKey('tag-manager-more'),
                        onPressed: () => controller.loadMore(),
                        child: Text(
                          state.loadMoreError != null
                              ? s.bookmarkTagsSheetChild3
                              : s.bookmarkTagsSheetChild5,
                        ),
                      ),
                    ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

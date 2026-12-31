import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../application/artwork_feed_controller.dart';
import '../application/bookmark_tags_controller.dart';
import '../application/favorites_scope.dart';
import '../domain/bookmark_tag.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tag_components.dart';
import 'widgets/favorites_components.dart';

class BookmarkTagDetailPage extends ConsumerStatefulWidget {
  const BookmarkTagDetailPage({
    required this.tag,
    required this.visibility,
    super.key,
  });
  final String tag;
  final BookmarkVisibility visibility;
  @override
  ConsumerState<BookmarkTagDetailPage> createState() =>
      _BookmarkTagDetailPageState();
}

class _BookmarkTagDetailPageState extends ConsumerState<BookmarkTagDetailPage> {
  bool _invalidated = false;
  @override
  Widget build(BuildContext context) {
    ref.listen(
      favoritesScopeProvider,
      (_, _) => setState(() => _invalidated = true),
    );
    final scope = ref.watch(favoritesScopeProvider), s = context.l10n;
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/bookmarks/tags?visibility=${widget.visibility.name}');
      }
    }

    if (_invalidated || scope.userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(s.bookmarkTagsPageTitle),
          leading: IconButton(
            tooltip: s.back,
            onPressed: back,
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
        ),
        body: scope.userId == null
            ? const ArtworkLoginMessage()
            : PageMessage(title: s.tagsScopeChanged),
      );
    }
    final query = FeedQuery.bookmarks(
      userId: scope.userId!,
      visibility: widget.visibility,
      tag: widget.tag,
    );
    final feedProvider = bookmarkTagFeedProvider((scope, query));
    final feed = ref.watch(feedProvider),
        controller = ref.read(feedProvider.notifier);
    final tags = ref.watch(
      bookmarkTagsProvider(
        BookmarkTagsQuery(userId: scope.userId!, visibility: widget.visibility),
      ),
    );
    final matches = tags.items.where((t) => t.name == widget.tag);
    final tag = matches.isEmpty ? BookmarkTag(name: widget.tag) : matches.first;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leadingWidth: 48,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: s.back,
          onPressed: back,
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
        title: Text(
          widget.tag,
          style: favoritesText(context, 17, weight: FontWeight.w400),
        ),
        actions: [
          IconButton(
            key: const ValueKey('tag-detail-actions'),
            tooltip: s.tagsMenuHint,
            onPressed: () async {
              final saved = await showBookmarkTagActions(
                context,
                ref,
                scope,
                tag,
                widget.visibility,
              );
              if (context.mounted &&
                  saved &&
                  scope == ref.read(favoritesScopeProvider)) {
                back();
              }
            },
            icon: const AppGlyphIcon(AppGlyph.more),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ArtworkFeedView(
          state: feed,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          scrollKey: const PageStorageKey('tag-detail-scroll'),
          scrollIdentity: (scope, query),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                key: const ValueKey('tag-detail-summary'),
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tag.count != null
                            ? s.tagsRowCount(
                                tag.count!,
                                tagVisibilityLabel(context, widget.visibility),
                              )
                            : !feed.hasLoaded
                            ? tagVisibilityLabel(context, widget.visibility)
                            : s.tagsDetailLoaded(
                                feed.items.length,
                                tagVisibilityLabel(context, widget.visibility),
                              ),
                        style: favoritesText(context, 11, secondary: true),
                      ),
                    ),
                    Text(
                      s.bookmarksPageChildren,
                      style: favoritesText(context, 9, secondary: true),
                    ),
                  ],
                ),
              ),
            ),
            ArtworkFeedSliver(
              state: feed,
              onRefresh: controller.refresh,
              onLoadMore: controller.loadMore,
              emptyTitle: s.bookmarksPageEmptyTitle2,
              partialEmptyMessage: s.favoritesMoreHint,
              initialErrorTitle: s.nfFailure,
            ),
          ],
        ),
      ),
    );
  }
}

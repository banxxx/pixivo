import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artists/presentation/artist_follow_button.dart';
import '../../content_control/presentation/artwork_content_menu.dart';
import '../../downloads/presentation/artwork_download_actions.dart';
import '../../settings/application/viewing_preferences.dart';
import '../../tags/domain/tag_actions.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_feed_controller.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_bookmark_control.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_image.dart';
import 'widgets/artwork_snapshot_notice.dart';

class ArtworkDetailContent extends ConsumerWidget {
  const ArtworkDetailContent({required this.detail, super.key});
  final ArtworkDetail detail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final work = detail.artwork,
        l = context.l10n,
        colors = Theme.of(context).colorScheme;
    final first = detail.pages.where((p) => p.index == 0).firstOrNull;
    final immersive = ref.watch(immersiveArtworkProvider),
        scope = ref.watch(artworkAccountScopeProvider);
    final query = FeedQuery.related(work.id),
        related = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final padding = MediaQuery.paddingOf(context);
    void back() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    }

    void view() => context.push(
      work.kind == ArtworkKind.ugoira
          ? '/artworks/${Uri.encodeComponent(work.id)}/ugoira'
          : '/artworks/${Uri.encodeComponent(work.id)}/view?page=0',
    );
    final title = work.title.isEmpty ? l.untitledArtwork : work.title;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (immersive || colors.brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: immersive ? Colors.transparent : colors.surface,
              ),
      child: Theme(
        data: Theme.of(context).copyWith(
          snackBarTheme: Theme.of(context).snackBarTheme
              .copyWith(insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16)),
        ),
        child: Scaffold(
          body: Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  immersive ? 0 : padding.top + 48,
                  padding.right,
                  0,
                ),
                child: ArtworkFeedView(
                  state: related,
                  onRefresh: controller.refresh,
                  onLoadMore: controller.loadMore,
                  scrollKey: PageStorageKey('artwork-${work.id}'),
                  scrollIdentity: (work.id, controller, scope),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Semantics(
                        image: true,
                        button: true,
                        label: title,
                        child: GestureDetector(
                          onTap: view,
                          child: Stack(
                            children: [
                              AspectRatio(
                                key: const ValueKey('detail-main-image'),
                                aspectRatio:
                                    (first?.size ?? work.size)?.aspectRatio ??
                                    1,
                                child: ArtworkImage(
                                  artwork: work,
                                  page: first,
                                  usage: ArtworkImageUsage.detail,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              if ((work.pageCount ?? detail.pages.length) > 1)
                                Positioned(
                                  right: 14,
                                  bottom: 14,
                                  child: Container(
                                    key: const ValueKey('detail-page-badge'),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0x99000000),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const AppGlyphIcon(
                                          AppGlyph.layers,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '1 / ${work.pageCount ?? detail.pages.length}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            height: 14 / 11,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (detail.snapshotSavedAt case final time?)
                      SliverToBoxAdapter(
                        child: ArtworkSnapshotNotice(
                          savedAt: time,
                          onRefresh: () =>
                              ref.invalidate(artworkProvider(work.id)),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: _DetailInformation(detail: detail),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            Text(
                              l.artworkDetailPageChild,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 20 / 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ArtworkFeedSliver(
                      state: related,
                      onRefresh: controller.refresh,
                      onLoadMore: controller.loadMore,
                      retryLabel: l.artworkDetailPageRetryLabel,
                      initialErrorTitle: l.artworkDetailPageInitialErrorTitle,
                      emptyTitle: l.artworkDetailPageEmptyTitle,
                      fillRemaining: false,
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: MediaQuery.viewPaddingOf(context).bottom + 24,
                      ),
                    ),
                  ],
                ),
              ),
              if (immersive)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: padding.top + 80,
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x88000000), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: padding.top,
                left: padding.left,
                right: padding.right,
                child: Container(
                  key: const ValueKey('detail-topbar'),
                  height: 48,
                  color: immersive ? Colors.transparent : colors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        key: const ValueKey('detail-back'),
                        tooltip: l.back,
                        onPressed: back,
                        icon: AppGlyphIcon(
                          AppGlyph.chevronLeft,
                          size: 22,
                          color: immersive ? Colors.white : colors.onSurface,
                        ),
                      ),
                      ArtworkSaveButton(
                        detail: detail,
                        detailStyle: true,
                        overlay: immersive,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailInformation extends StatelessWidget {
  const _DetailInformation({required this.detail});
  final ArtworkDetail detail;
  @override
  Widget build(BuildContext context) {
    final w = detail.artwork,
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final size = w.size;
    final kind = switch (w.kind) {
      ArtworkKind.illustration => l.detailIllustration,
      ArtworkKind.manga => l.detailManga,
      ArtworkKind.ugoira => l.detailAnimation,
      ArtworkKind.unknown => l.detailUnknownKind,
    };
    String count(int? n) =>
        n == null ? '—' : NumberFormat.decimalPattern().format(n);
    Widget badge(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(text, style: const TextStyle(fontSize: 9, height: 13 / 9)),
    );
    Widget stat(
      String key,
      Widget icon,
      String value,
      String hint, {
      VoidCallback? tap,
    }) => Expanded(
      child: Tooltip(
        message: hint,
        child: TextButton(
          key: ValueKey(key),
          onPressed: tap,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            foregroundColor: c.onSurfaceVariant,
            disabledForegroundColor: c.onSurfaceVariant,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 11, height: 13 / 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      key: const ValueKey('detail-information'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              badge(kind, c.secondaryContainer),
              if (w.isAiGenerated) badge(l.detailAi, c.primaryContainer),
              Text(
                'ID ${w.id}',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  color: c.onSurfaceVariant,
                ),
              ),
              if (size != null)
                Text(
                  '${size.width}×${size.height}',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: c.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  w.title.isEmpty ? l.untitledArtwork : w.title,
                  key: const ValueKey('detail-title'),
                  style: const TextStyle(
                    fontSize: 20,
                    height: 29 / 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                message: l.detailTranslationUnavailable,
                child: IconButton(
                  onPressed: null,
                  icon: AppGlyphIcon(
                    AppGlyph.language,
                    size: 14,
                    color: c.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (detail.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: SelectableText(
                detail.caption,
                key: const ValueKey('detail-caption'),
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
          Wrap(
            spacing: 10,
            children: [
              for (final tag in w.tags)
                TextButton(
                  onPressed: () => context.push(tagDetailLocation(tag.name)),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 48),
                    foregroundColor: c.onSurfaceVariant,
                  ),
                  child: Text(
                    '# ${tag.name}',
                    style: const TextStyle(fontSize: 11, height: 16 / 11),
                  ),
                ),
            ],
          ),
          Row(
            key: const ValueKey('detail-author-row'),
            children: [
              Expanded(
                child: InkWell(
                  key: ValueKey('detail-artist-${w.id}'),
                  onTap: w.artist.id == null
                      ? null
                      : () => context.push(
                          '/artists/${Uri.encodeComponent(w.artist.id!)}',
                        ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        ArtistAvatar(artist: w.artist, size: 32),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            w.artist.name.isEmpty
                                ? l.unknownArtist
                                : w.artist.name,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 16 / 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ArtistFollowButton(
                artist: w.artist,
                compact: true,
                paddedTapTarget: true,
              ),
            ],
          ),
          if (w.createdAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${l.detailPublished} ${DateFormat('yyyy-MM-dd HH:mm').format(w.createdAt!.toLocal())}',
                key: const ValueKey('detail-date'),
                style: TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
          Row(
            key: const ValueKey('detail-statistics'),
            children: [
              stat(
                'detail-like',
                const AppGlyphIcon(AppGlyph.thumbsUp, size: 14),
                '—',
                l.detailLikeUnavailable,
              ),
              stat(
                'artwork-comments-${w.id}',
                const Icon(Icons.chat_bubble_outline, size: 14),
                count(w.commentCount),
                l.artworkDetailPageLabel,
                tap: () => context.push(
                  '/artworks/${Uri.encodeComponent(w.id)}/comments',
                ),
              ),
              Expanded(
                child: ArtworkBookmarkControl(artwork: w, detailStyle: true),
              ),
              stat(
                'detail-views',
                const Icon(Icons.visibility_outlined, size: 14),
                count(w.viewCount),
                l.detailViews,
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ArtworkShareButton(detail: detail),
              ArtworkContentMenu(artwork: w),
              IconButton(
                key: const ValueKey('detail-bookmark-behavior'),
                tooltip: l.detailBookmarkBehavior,
                onPressed: () => context.push('/settings/bookmark-behavior'),
                icon: const AppGlyphIcon(AppGlyph.sliders, size: 18),
              ),
              IconButton(
                tooltip: l.artworkDetailPageLabel6,
                onPressed: () => context.push('/settings'),
                icon: const AppGlyphIcon(AppGlyph.settings, size: 18),
              ),
              if (w.kind == ArtworkKind.ugoira)
                TextButton.icon(
                  key: ValueKey('artwork-play-${w.id}'),
                  onPressed: () => context.push(
                    '/artworks/${Uri.encodeComponent(w.id)}/ugoira',
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(l.artworkDetailPageLabel3),
                ),
              if (w.kind == ArtworkKind.manga ||
                  (w.pageCount ?? detail.pages.length) > 1)
                TextButton.icon(
                  key: ValueKey('artwork-read-${w.id}'),
                  onPressed: () => context.push(
                    '/artworks/${Uri.encodeComponent(w.id)}/read',
                  ),
                  icon: const AppGlyphIcon(AppGlyph.book),
                  label: Text(l.artworkDetailPageLabel4),
                ),
              if (w.series != null)
                TextButton.icon(
                  onPressed: () => context.push(
                    '/manga/series/${Uri.encodeComponent(w.series!.id)}',
                  ),
                  icon: const Icon(Icons.library_books_outlined),
                  label: Text(
                    w.series!.title.isEmpty
                        ? l.artworkDetailPageLabel5
                        : w.series!.title,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

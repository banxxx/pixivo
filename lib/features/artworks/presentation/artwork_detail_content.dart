import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../content_control/application/demo_social.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artists/presentation/artist_follow_button.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../content_control/presentation/artist_block_banner.dart';
import '../../content_control/presentation/artwork_content_menu.dart';
import '../../downloads/presentation/artwork_download_actions.dart';
import '../../settings/application/interaction_preferences_provider.dart';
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
import 'widgets/artwork_grid.dart';
import 'widgets/artwork_image.dart';
import 'widgets/artwork_snapshot_notice.dart';
import 'widgets/artwork_type_badge.dart';

class ArtworkDetailContent extends ConsumerStatefulWidget {
  const ArtworkDetailContent({required this.detail, super.key});
  final ArtworkDetail detail;

  @override
  ConsumerState<ArtworkDetailContent> createState() =>
      _ArtworkDetailContentState();
}

class _ArtworkDetailContentState extends ConsumerState<ArtworkDetailContent> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final work = detail.artwork, l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.brightness == Brightness.dark
        ? theme.colorScheme.copyWith(
            surface: AppColors.commentDarkSurface,
            onSurface: AppColors.commentDarkText,
            onSurfaceVariant: AppColors.commentDarkTextSecondary,
            outlineVariant: AppColors.commentDarkBorder,
          )
        : theme.colorScheme;
    final blocked = ref.watch(artistBlockedProvider(work.artist.id));
    final first = detail.pages.where((p) => p.index == 0).firstOrNull;
    final scope = ref.watch(artworkAccountScopeProvider);
    final ratio = (first?.size ?? work.size)?.aspectRatio ?? 1.0;
    final multiple = (work.pageCount ?? detail.pages.length) > 1;
    final immersive = ref.watch(immersiveArtworkProvider);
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
    return Theme(
      data: theme.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        snackBarTheme: theme.snackBarTheme.copyWith(
          insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      ),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, bounds) {
            final imageHeight = (bounds.maxWidth - padding.horizontal) / ratio;
            final badgeSpace = multiple
                ? 14 + 12 + MediaQuery.textScalerOf(context).scale(11) * 15 / 11
                : 0;
            // The image stays at y=0 even when a panorama is shorter than
            // the toolbar. Reserve a separate strip below it for the counter.
            final minimumHeight = padding.top + 48 + badgeSpace;
            final shortImage = immersive && imageHeight <= minimumHeight;
            final overlayLimit = shortImage ? 1.0 : imageHeight - minimumHeight;
            return Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    immersive ? 0 : padding.top + 44,
                    padding.right,
                    0,
                  ),
                  child: ArtworkFeedView(
                    scrollController: _scroll,
                    state: related,
                    onRefresh: controller.refresh,
                    onLoadMore: controller.loadMore,
                    scrollKey: PageStorageKey('artwork-${work.id}'),
                    scrollIdentity: (work.id, controller, scope),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Stack(
                          children: [
                            Semantics(
                              image: true,
                              button: true,
                              label: title,
                              child: GestureDetector(
                                onTap: view,
                                child: Stack(
                                  children: [
                                    if (shortImage)
                                      SizedBox(height: minimumHeight),
                                    AspectRatio(
                                      key: const ValueKey('detail-main-image'),
                                      aspectRatio: ratio,
                                      child: ArtworkImage(
                                        artwork: work,
                                        page: first,
                                        usage: ArtworkImageUsage.detail,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    if (multiple)
                                      Positioned(
                                        right: 14,
                                        bottom: 14,
                                        child: Container(
                                          key: const ValueKey(
                                            'detail-page-badge',
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 6,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 52,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xB8151A22),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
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
                                                  height: 15 / 11,
                                                  fontWeight: FontWeight.w700,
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
                            if (blocked)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  (immersive ? padding.top + 44 : 0) + 8,
                                  16,
                                  8,
                                ),
                                child: ArtistBlockBanner(
                                  artist: work.artist,
                                  work: true,
                                ),
                              ),
                          ],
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
                        child: _DetailInformation(
                          detail: detail,
                          blocked: blocked,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(height: 1, color: colors.outlineVariant),
                              const SizedBox(height: 12),
                              Text(
                                l.artworkDetailPageChild,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 14,
                                  height: 20 / 14,
                                  fontWeight: FontWeight.w600,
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
                        artworkSliver: ArtworkGrid(
                          artworks: related.items,
                          cardBuilder: (artwork) => ArtworkCard(
                            artwork: artwork,
                            presentation: ArtworkCardPresentation.related,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: MediaQuery.viewPaddingOf(context).bottom + 24,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ListenableBuilder(
                    listenable: _scroll,
                    builder: (context, _) {
                      final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                      final overlay = immersive && offset < overlayLimit;
                      return AnnotatedRegion<SystemUiOverlayStyle>(
                        value:
                            (overlay || colors.brightness == Brightness.dark
                                    ? SystemUiOverlayStyle.light
                                    : SystemUiOverlayStyle.dark)
                                .copyWith(
                                  statusBarColor: overlay
                                      ? Colors.transparent
                                      : colors.surface,
                                ),
                        child: Stack(
                          children: [
                            if (overlay)
                              SizedBox(
                                height: padding.top + 80,
                                width: double.infinity,
                                child: const IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0x99000000),
                                          Color(0x77000000),
                                          Colors.transparent,
                                        ],
                                        stops: [0, .65, 1],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            IgnorePointer(
                              ignoring: overlay,
                              child: ColoredBox(
                                color: overlay
                                    ? Colors.transparent
                                    : colors.surface,
                                child: Padding(
                                  padding: EdgeInsets.only(top: padding.top),
                                  child: const SizedBox(
                                    key: ValueKey('detail-topbar'),
                                    width: double.infinity,
                                    height: 44,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                padding.left,
                                padding.top,
                                padding.right,
                                0,
                              ),
                              child: SizedBox(
                                height: 48,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconButton(
                                        key: const ValueKey('detail-back'),
                                        tooltip: l.back,
                                        onPressed: back,
                                        icon: AppGlyphIcon(
                                          AppGlyph.chevronLeft,
                                          size: 22,
                                          color: overlay
                                              ? Colors.white
                                              : colors.onSurface,
                                        ),
                                      ),
                                      ArtworkSaveButton(
                                        detail: detail,
                                        detailStyle: true,
                                        overlay: overlay,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailInformation extends ConsumerWidget {
  const _DetailInformation({required this.detail, required this.blocked});
  final bool blocked;
  final ArtworkDetail detail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = detail.artwork,
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final sample = blocked || ref.watch(demoSocialOwnerProvider) == null
        ? null
        : ref.watch(sampleArtworkInfoProvider(w.id));
    final like = (SampleAction.like, w.id),
        translation = (SampleAction.translation, w.id);
    final liked =
        sample != null && ref.watch(sampleChoiceProvider(like)) != null;
    final translated =
        sample != null && ref.watch(sampleChoiceProvider(translation)) != null;
    final size = w.size;
    final kind = switch (w.kind) {
      ArtworkKind.illustration => l.detailIllustration,
      ArtworkKind.manga => l.detailManga,
      ArtworkKind.ugoira => l.detailAnimation,
      ArtworkKind.unknown => l.detailUnknownKind,
    };
    String count(int? n) =>
        n == null ? '—' : NumberFormat.decimalPattern().format(n);
    Widget stat(
      String key,
      Widget icon,
      String value,
      String hint, {
      VoidCallback? tap,
    }) => Tooltip(
      message: hint,
      child: TextButton(
        key: ValueKey(key),
        onPressed: tap,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: EdgeInsets.zero,
          alignment: Alignment.centerLeft,
          foregroundColor: c.onSurfaceVariant,
          disabledForegroundColor: c.onSurfaceVariant,
        ).withoutPressOverlay(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 11,
                  height: 16 / 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      key: const ValueKey('detail-information'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ArtworkTypeBadge(label: kind),
                    if (w.isAiGenerated)
                      ArtworkTypeBadge(label: l.detailAi, generated: true),
                    Text(
                      'ID ${w.id}',
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (size != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .45,
                  ),
                  child: Text(
                    '${size.width}×${size.height}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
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
                  style: TextStyle(
                    color: c.onSurface,
                    fontSize: 20,
                    height: 29 / 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (sample != null && detail.caption.isNotEmpty)
                IconButton(
                  key: const ValueKey('detail-translate-demo'),
                  tooltip: translated ? l.sampleOriginal : l.sampleTranslate,
                  onPressed: () =>
                      ref.read(demoSocialProvider.notifier).toggle(translation),
                  icon: AppGlyphIcon(
                    AppGlyph.language,
                    size: 16,
                    color: translated ? c.primary : c.onSurfaceVariant,
                  ),
                )
              else
                Tooltip(
                  message: l.detailTranslationUnavailable,
                  triggerMode: TooltipTriggerMode.longPress,
                  child: Semantics(
                    enabled: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 7, 2, 7),
                      child: AppGlyphIcon(
                        AppGlyph.language,
                        size: 14,
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (detail.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SelectableText(
                translated ? sample.translated : detail.caption,
                key: const ValueKey('detail-caption'),
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
          _ArtworkByline(detail: detail),
          LayoutBuilder(
            builder: (context, constraints) {
              final statItems = <Widget>[
                stat(
                  'detail-like',
                  AppGlyphIcon(
                    AppGlyph.thumbsUp,
                    size: 14,
                    color: liked ? c.primary : c.onSurfaceVariant,
                  ),
                  sample == null ? '—' : count(sample.likes + (liked ? 1 : 0)),
                  sample == null
                      ? l.detailLikeUnavailable
                      : liked
                      ? l.sampleUnlike
                      : l.sampleLike,
                  tap: sample == null
                      ? null
                      : () {
                          final wasLiked =
                              ref.read(sampleChoiceProvider(like)) != null;
                          ref.read(demoSocialProvider.notifier).toggle(like);
                          if (!wasLiked &&
                              ref.read(sampleChoiceProvider(like)) != null) {
                            notifyLikeAdded(ref);
                          }
                        },
                ),
                stat(
                  'artwork-comments-${w.id}',
                  const AppGlyphIcon(AppGlyph.messageSquare, size: 14),
                  count(w.commentCount),
                  blocked ? l.blockDemoReason : l.artworkDetailPageLabel,
                  tap: blocked
                      ? null
                      : () => context.push(
                          '/artworks/${Uri.encodeComponent(w.id)}/comments',
                        ),
                ),
                ArtworkBookmarkControl(artwork: w, detailStyle: true),
                stat(
                  'detail-views',
                  const Icon(Icons.visibility_outlined, size: 14),
                  count(w.viewCount),
                  l.detailViews,
                ),
              ];
              final largeStats =
                  MediaQuery.textScalerOf(context).scale(11) > 12.5 ||
                  constraints.maxWidth < 350;
              if (largeStats) {
                return Wrap(
                  key: const ValueKey('detail-statistics'),
                  children: [
                    for (final item in statItems)
                      SizedBox(width: constraints.maxWidth / 2, child: item),
                  ],
                );
              }
              return Row(
                key: const ValueKey('detail-statistics'),
                spacing: 12,
                children: [for (final item in statItems) Expanded(child: item)],
              );
            },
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
    );
  }
}

/// Keep the share control mounted across rotations while its sheet is open.
class _ArtworkByline extends StatelessWidget {
  const _ArtworkByline({required this.detail});

  final ArtworkDetail detail;

  @override
  Widget build(BuildContext context) {
    final w = detail.artwork,
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final date = w.createdAt == null
        ? null
        : Text(
            '${l.detailPublished} ${DateFormat('yyyy-MM-dd HH:mm').format(w.createdAt!.toLocal())}',
            key: const ValueKey('detail-date'),
            style: TextStyle(
              fontSize: 10,
              height: 1.4,
              color: c.onSurfaceVariant,
            ),
          );
    final tags = Wrap(
      spacing: 10,
      children: [
        for (final tag in w.tags)
          TextButton(
            onPressed: () => context.push(tagDetailLocation(tag.name)),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              minimumSize: const Size(48, 48),
              foregroundColor: c.onSurfaceVariant,
            ).withoutPressOverlay(),
            child: Text(
              '# ${tag.name}',
              style: const TextStyle(
                fontSize: 11,
                height: 16 / 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
    final workActions = <Widget>[
      ArtworkShareButton(detail: detail),
      if (w.kind == ArtworkKind.ugoira)
        IconButton(
          key: ValueKey('artwork-play-${w.id}'),
          tooltip: l.artworkDetailPageLabel3,
          onPressed: () =>
              context.push('/artworks/${Uri.encodeComponent(w.id)}/ugoira'),
          icon: const Icon(Icons.play_arrow, size: 19),
        ),
      if (w.kind == ArtworkKind.manga ||
          (w.pageCount ?? detail.pages.length) > 1)
        IconButton(
          key: ValueKey('artwork-read-${w.id}'),
          tooltip: l.artworkDetailPageLabel4,
          onPressed: () =>
              context.push('/artworks/${Uri.encodeComponent(w.id)}/read'),
          icon: const AppGlyphIcon(AppGlyph.book, size: 17),
        ),
    ];
    final actions = Wrap(
      key: const ValueKey('detail-publication-actions'),
      children: [
        IconButton(
          key: const ValueKey('detail-bookmark-behavior'),
          tooltip: l.detailBookmarkBehavior,
          onPressed: () => context.push('/settings/bookmark-behavior'),
          icon: const AppGlyphIcon(AppGlyph.sliders, size: 17),
        ),
        IconButton(
          tooltip: l.artworkDetailPageLabel6,
          onPressed: () => context.push('/settings'),
          icon: const AppGlyphIcon(AppGlyph.settings, size: 17),
        ),
        ArtworkContentMenu(artwork: w),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Room for the avatar and author, three actions and the follow pill.
        final inline =
            constraints.maxWidth >= 144 + 3 * 48 + 68 &&
            MediaQuery.textScalerOf(context).scale(12) <= 12;
        final author = InkWell(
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
                    w.artist.name.isEmpty ? l.unknownArtist : w.artist.name,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: c.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: c.onSurfaceVariant,
              iconSize: 17,
            ).withoutPressOverlay(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (w.tags.isNotEmpty) tags,
                  Wrap(children: workActions),
                ],
              ),
              if (inline)
                Row(
                  key: const ValueKey('detail-author-row'),
                  children: [
                    Expanded(child: author),
                    actions,
                    ArtistFollowButton(
                      artist: w.artist,
                      compact: true,
                      detailStyle: true,
                      paddedTapTarget: true,
                    ),
                  ],
                )
              else ...[
                SizedBox(
                  key: const ValueKey('detail-author-row'),
                  width: double.infinity,
                  child: author,
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ArtistFollowButton(
                      artist: w.artist,
                      compact: true,
                      detailStyle: true,
                      paddedTapTarget: true,
                    ),
                    actions,
                  ],
                ),
                ?date,
              ],
              if (inline && date != null) date,
            ],
          ),
        );
      },
    );
  }
}

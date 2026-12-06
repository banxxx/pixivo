import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import 'widgets/artwork_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../settings/application/viewing_preferences.dart';
import '../../history/application/history_controller.dart';
import '../../downloads/presentation/artwork_download_actions.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../../content_control/presentation/artwork_content_menu.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_feed_controller.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_bookmark_control.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/artwork_snapshot_notice.dart';

class ArtworkDetailPage extends ConsumerStatefulWidget {
  const ArtworkDetailPage({required this.artworkId, super.key});

  final String artworkId;

  @override
  ConsumerState<ArtworkDetailPage> createState() => _ArtworkDetailPageState();
}

class _ArtworkDetailPageState extends ConsumerState<ArtworkDetailPage> {
  (ArtworkAccountScope, String)? _recordedVisit;

  void _recordDisplayedArtwork(ArtworkDetail detail) {
    final scope = ref.read(artworkAccountScopeProvider);
    final visit = (scope, detail.artwork.id);
    if (ModalRoute.of(context)?.isCurrent == false || _recordedVisit == visit) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent == false ||
          _recordedVisit == visit ||
          scope != ref.read(artworkAccountScopeProvider) ||
          widget.artworkId != detail.artwork.id) {
        return;
      }
      _recordedVisit = visit;
      unawaited(
        ref
            .read(historyControllerProvider.notifier)
            .recordArtwork(detail.artwork),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final artworkId = widget.artworkId;
    final artwork = ref.watch(artworkProvider(artworkId));
    return artwork.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(context.l10n.artworkDetailPageTitle)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) {
        if (requiresArtworkLogin(error)) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.artworkDetailPageTitle)),
            body: const ArtworkLoginMessage(),
          );
        }
        if (error is AppFailure && error.kind == AppFailureKind.notFound) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.artworkDetailPageTitle)),
            body: PageMessage(
              title: context.l10n.artworkDetailPageTitle2,
              action: TextButton(
                onPressed: () => context.go('/home'),
                child: Text(context.l10n.routerChild),
              ),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(context.l10n.artworkDetailPageTitle)),
          body: PageMessage(
            title: context.l10n.artworkDetailPageTitle3,
            action: TextButton(
              onPressed: () => ref.invalidate(artworkProvider(artworkId)),
              child: Text(context.l10n.retry),
            ),
          ),
        );
      },
      data: (item) {
        if (ref.watch(artworkContentGateProvider(item.artwork)) != null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.artworkDetailPageTitle)),
            body: ArtworkContentGuard(
              artwork: item.artwork,
              child: const SizedBox.shrink(),
            ),
          );
        }
        _recordDisplayedArtwork(item);
        return _ArtworkContent(detail: item);
      },
    );
  }
}

class _ArtworkContent extends ConsumerWidget {
  const _ArtworkContent({required this.detail});

  final ArtworkDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = detail.artwork;
    final firstPage = detail.pages.where((page) => page.index == 0).firstOrNull;
    final title = artwork.title.isEmpty
        ? context.l10n.untitledArtwork
        : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? context.l10n.unknownArtist
        : artwork.artist.name;
    final immersive = ref.watch(immersiveArtworkProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final relatedQuery = FeedQuery.related(artwork.id);
    final related = ref.watch(artworkFeedProvider(relatedQuery));
    final relatedController = ref.read(
      artworkFeedProvider(relatedQuery).notifier,
    );
    final topInset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: immersive || Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              top: !immersive,
              bottom: false,
              child: ArtworkFeedView(
                state: related,
                onRefresh: relatedController.refresh,
                onLoadMore: relatedController.loadMore,
                scrollKey: PageStorageKey('artwork-${artwork.id}'),
                scrollIdentity: (artwork.id, relatedController, scope),
                slivers: [
                  SliverToBoxAdapter(
                    child: Semantics(
                      image: true,
                      button: true,
                      label: title,
                      child: GestureDetector(
                        onTap: () => context.push(
                          artwork.kind == ArtworkKind.ugoira
                              ? '/artworks/${Uri.encodeComponent(artwork.id)}/ugoira'
                              : '/artworks/${Uri.encodeComponent(artwork.id)}/view?page=0',
                        ),
                        child: AspectRatio(
                          aspectRatio:
                              (firstPage?.size ?? artwork.size)?.aspectRatio ??
                              1.0,
                          child: ArtworkImage(
                            artwork: artwork,
                            page: firstPage,
                            usage: ArtworkImageUsage.detail,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (detail.snapshotSavedAt case final savedAt?)
                    SliverToBoxAdapter(
                      child: ArtworkSnapshotNotice(
                        savedAt: savedAt,
                        onRefresh: () =>
                            ref.invalidate(artworkProvider(artwork.id)),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            key: ValueKey('detail-artist-${artwork.id}'),
                            onTap:
                                artwork.artist.id == null ||
                                    artwork.artist.id!.trim().isEmpty
                                ? null
                                : () => context.push(
                                    '/artists/${Uri.encodeComponent(artwork.artist.id!)}',
                                  ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  ArtistAvatar(
                                    artist: artwork.artist,
                                    size: 36,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      artistName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                  if (artwork.artist.id != null &&
                                      artwork.artist.id!.trim().isNotEmpty)
                                    const Icon(Icons.chevron_right, size: 20),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            children: [
                              for (final tag in artwork.tags)
                                TextButton(
                                  onPressed: () => context.push(
                                    Uri(
                                      path: '/search',
                                      queryParameters: {
                                        'word': tag.name,
                                        'target':
                                            SearchTarget.exactMatchForTags.name,
                                      },
                                    ).toString(),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  child: Text('#${tag.name}'),
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ArtworkBookmarkControl(
                                artwork: artwork,
                                compact: false,
                              ),
                              ArtworkShareButton(detail: detail),
                              OutlinedButton.icon(
                                key: ValueKey('artwork-comments-${artwork.id}'),
                                onPressed: () => context.push(
                                  '/artworks/${Uri.encodeComponent(artwork.id)}/comments',
                                ),
                                icon: const Icon(Icons.chat_bubble_outline),
                                label: Text(
                                  artwork.commentCount == null
                                      ? context.l10n.artworkDetailPageLabel
                                      : context.l10n.artworkDetailPageLabel2(
                                          (artwork.commentCount).toString(),
                                        ),
                                ),
                              ),
                              ArtworkContentMenu(artwork: artwork),
                              if (artwork.kind == ArtworkKind.ugoira)
                                FilledButton.icon(
                                  key: ValueKey('artwork-play-${artwork.id}'),
                                  onPressed: () => context.push(
                                    '/artworks/${Uri.encodeComponent(artwork.id)}/ugoira',
                                  ),
                                  icon: const Icon(Icons.play_arrow),
                                  label: Text(
                                    context.l10n.artworkDetailPageLabel3,
                                  ),
                                ),
                              if (artwork.kind == ArtworkKind.manga ||
                                  (artwork.pageCount ?? detail.pages.length) >
                                      1)
                                FilledButton.icon(
                                  key: ValueKey('artwork-read-${artwork.id}'),
                                  onPressed: () => context.push(
                                    '/artworks/${Uri.encodeComponent(artwork.id)}/read',
                                  ),
                                  icon: const Icon(Icons.menu_book_outlined),
                                  label: Text(
                                    context.l10n.artworkDetailPageLabel4,
                                  ),
                                ),
                              if (artwork.series != null)
                                OutlinedButton.icon(
                                  onPressed: () => context.push(
                                    '/manga/series/${Uri.encodeComponent(artwork.series!.id)}',
                                  ),
                                  icon: const Icon(
                                    Icons.library_books_outlined,
                                  ),
                                  label: Text(
                                    artwork.series!.title.isEmpty
                                        ? context.l10n.artworkDetailPageLabel5
                                        : artwork.series!.title,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: Divider()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        context.l10n.artworkDetailPageChild,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  ArtworkFeedSliver(
                    state: related,
                    onRefresh: relatedController.refresh,
                    onLoadMore: relatedController.loadMore,
                    retryLabel: context.l10n.artworkDetailPageRetryLabel,
                    initialErrorTitle:
                        context.l10n.artworkDetailPageInitialErrorTitle,
                    emptyTitle: context.l10n.artworkDetailPageEmptyTitle,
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
                height: topInset + 72,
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
              top: topInset,
              left: MediaQuery.paddingOf(context).left + 8,
              right: MediaQuery.paddingOf(context).right + 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PictureButton(
                    label: context.l10n.back,
                    icon: Icons.arrow_back,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ArtworkSaveButton(detail: detail, overlay: true),
                      const SizedBox(width: 4),
                      _PictureButton(
                        label: context.l10n.artworkDetailPageLabel6,
                        icon: Icons.tune,
                        onPressed: () => context.push('/settings'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PictureButton extends StatelessWidget {
  const _PictureButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x88000000),
        foregroundColor: Colors.white,
      ),
      icon: Icon(icon, size: 21),
    );
  }
}

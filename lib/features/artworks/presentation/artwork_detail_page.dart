import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/errors/app_failure.dart';
import 'widgets/artwork_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../settings/application/viewing_preferences.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_feed_controller.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork_detail.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_bookmark_control.dart';
import 'widgets/artwork_login_message.dart';

class ArtworkDetailPage extends ConsumerWidget {
  const ArtworkDetailPage({required this.artworkId, super.key});

  final String artworkId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref.watch(artworkProvider(artworkId));
    return artwork.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('作品详情')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) {
        if (requiresArtworkLogin(error)) {
          return Scaffold(
            appBar: AppBar(title: const Text('作品详情')),
            body: const ArtworkLoginMessage(),
          );
        }
        if (error is AppFailure && error.kind == AppFailureKind.notFound) {
          return Scaffold(
            appBar: AppBar(title: const Text('作品详情')),
            body: PageMessage(
              title: '找不到这件作品',
              action: TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('返回推荐'),
              ),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('作品详情')),
          body: PageMessage(
            title: '作品加载失败',
            action: TextButton(
              onPressed: () => ref.invalidate(artworkProvider(artworkId)),
              child: const Text('重试'),
            ),
          ),
        );
      },
      data: (item) => _ArtworkContent(detail: item),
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
    final title = artwork.title.isEmpty ? '未命名作品' : artwork.title;
    final artistName = artwork.artist.name.isEmpty
        ? '未知作者'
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
      value: immersive ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
                          '/artworks/${Uri.encodeComponent(artwork.id)}/view?page=0',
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
                          Text(
                            artistName,
                            style: Theme.of(context).textTheme.titleSmall,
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
                                    foregroundColor: AppColors.accent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  child: Text('#${tag.name}'),
                                ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ArtworkBookmarkControl(
                              artwork: artwork,
                              compact: false,
                            ),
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
                        '推荐作品',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  ArtworkFeedSliver(
                    state: related,
                    onRefresh: relatedController.refresh,
                    onLoadMore: relatedController.loadMore,
                    retryLabel: '重新加载推荐作品',
                    initialErrorTitle: '推荐作品加载失败',
                    emptyTitle: '暂时没有推荐作品',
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
                    label: '返回',
                    icon: Icons.arrow_back,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  _PictureButton(
                    label: '看图设置',
                    icon: Icons.tune,
                    onPressed: () => context.push('/settings'),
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

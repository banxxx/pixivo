import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../../spotlights/application/spotlight_providers.dart';
import '../../spotlights/domain/spotlight.dart';

class DiscoverySpotlightBanner extends ConsumerStatefulWidget {
  const DiscoverySpotlightBanner({super.key});
  @override
  ConsumerState<DiscoverySpotlightBanner> createState() =>
      _DiscoverySpotlightBannerState();
}

class _DiscoverySpotlightBannerState
    extends ConsumerState<DiscoverySpotlightBanner> {
  int _index = 0;
  Object? _pageIdentity;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(spotlightFeedProvider(SpotlightCategory.all));
    final controller = ref.read(
      spotlightFeedProvider(SpotlightCategory.all).notifier,
    );
    final articles = state.items.take(5).toList(growable: false);
    final identity = (controller, articles.map((a) => a.id).join(','));
    if (_pageIdentity != identity) {
      _index = 0;
      _pageIdentity = identity;
    }
    final height =
        180.0 * (MediaQuery.textScalerOf(context).scale(18) / 18).clamp(1, 2);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          if (state.isRefreshing) const LinearProgressIndicator(),
          SizedBox(
            key: const ValueKey('discover-feature'),
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: state.isInitialLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.initialError != null
                  ? requiresArtworkLogin(state.initialError)
                        ? const SingleChildScrollView(
                            key: PageStorageKey('feature-login'),
                            child: ArtworkLoginMessage(),
                          )
                        : SingleChildScrollView(
                            key: const PageStorageKey('feature-error'),
                            child: PageMessage(
                              title: context.l10n.browseSpotlightFailed,
                              action: TextButton(
                                onPressed: controller.refresh,
                                child: Text(context.l10n.browseSpotlightRetry),
                              ),
                            ),
                          )
                  : articles.isEmpty
                  ? SingleChildScrollView(
                      key: const PageStorageKey('feature-empty'),
                      child: PageMessage(
                        title: context.l10n.spotlightPageChild3,
                        action: TextButton(
                          onPressed: () => context.push('/spotlights'),
                          child: Text(context.l10n.discoverPageLabel),
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        PageView.builder(
                          key: PageStorageKey((
                            controller,
                            articles.map((a) => a.id).join(','),
                          )),
                          itemCount: articles.length,
                          onPageChanged: (value) =>
                              setState(() => _index = value),
                          itemBuilder: (context, index) {
                            final article = articles[index];
                            return Semantics(
                              button: true,
                              label: article.title,
                              excludeSemantics: true,
                              onTap: () => context.push(
                                '/spotlights/${Uri.encodeComponent(article.id)}',
                                extra: article,
                              ),
                              child: InkWell(
                                onTap: () => context.push(
                                  '/spotlights/${Uri.encodeComponent(article.id)}',
                                  extra: article,
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    AppImage(uri: article.thumbnail),
                                    const DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Color(0xD9000000),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            article.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              height: 26 / 18,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                          if (article.category.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              article.category,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xCCFFFFFF),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Positioned(
                          right: 14,
                          top: 14,
                          child: TextButton(
                            onPressed: () => context.push('/spotlights'),
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFFF4D4F),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(36, 22),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              context.l10n.discoverPageLabel,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        if (articles.length > 1)
                          Align(
                            alignment: const Alignment(-0.098, 0.777),
                            child: IgnorePointer(
                              child: Row(
                                key: const ValueKey('discover-feature-dots'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < articles.length; i++)
                                    Container(
                                      margin: const EdgeInsets.only(left: 4),
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color:
                                            i ==
                                                _index.clamp(
                                                  0,
                                                  articles.length - 1,
                                                )
                                            ? Colors.white
                                            : const Color(0x66FFFFFF),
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
          if (state.refreshError != null)
            TextButton(
              onPressed: controller.refresh,
              child: Text(context.l10n.spotlightPageChild4),
            ),
        ],
      ),
    );
  }
}

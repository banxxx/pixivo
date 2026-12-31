import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_loading.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../../spotlights/application/spotlight_providers.dart';
import '../../spotlights/domain/spotlight.dart';

class DiscoverySpotlightBanner extends ConsumerWidget {
  const DiscoverySpotlightBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(spotlightFeedProvider(SpotlightCategory.all));
    final controller = ref.read(
      spotlightFeedProvider(SpotlightCategory.all).notifier,
    );
    final articles = state.items.take(5).toList(growable: false);
    final failure = state.initialError ?? state.refreshError;
    final l = context.l10n;
    final height =
        180.0 * (MediaQuery.textScalerOf(context).scale(18) / 18).clamp(1, 2);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          if (state.isRefreshing && articles.isNotEmpty)
            const AppListStatusNotice(AppListStatus.refreshing),
          SizedBox(
            key: const ValueKey('discover-feature'),
            width: double.infinity,
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: articles.isEmpty
                  ? ColoredBox(
                      color: CollectionStyle.panel(context),
                      child: Center(
                        child: state.isInitialLoading || state.isRefreshing
                            ? AppSkeleton(
                                label: l.browseTagsLoading,
                                child: const AppInlineProgress(size: 24),
                              )
                            : SingleChildScrollView(
                                primary: false,
                                child: requiresArtworkLogin(failure)
                                    ? ArtworkLoginMessage(
                                        signedOutTitle: l.failureSignIn,
                                        placement: MessagePlacement.section,
                                      )
                                    : PageMessage(
                                        placement: MessagePlacement.section,
                                        glyph: failure == null
                                            ? AppGlyph.sparklesOutline
                                            : AppGlyph.circleAlert,
                                        title: failure == null
                                            ? l.spotlightPageChild3
                                            : l.browseSpotlightFailed,
                                        action: TextButton(
                                          onPressed: failure == null
                                              ? () =>
                                                    context.push('/spotlights')
                                              : controller.refresh,
                                          child: Text(
                                            failure == null
                                                ? l.discoverPageLabel
                                                : l.browseSpotlightRetry,
                                          ),
                                        ),
                                      ),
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
                          itemBuilder: (context, index) {
                            final article = articles[index];
                            final metadata = [
                              if (article.category.trim().isNotEmpty)
                                article.category.trim(),
                              if (article.publishedAt case final date?)
                                MaterialLocalizations.of(context)
                                    .formatTimeOfDay(
                                      TimeOfDay.fromDateTime(date.toLocal()),
                                      alwaysUse24HourFormat: true,
                                    ),
                            ].join(' · ');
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
                                          if (metadata.isNotEmpty ||
                                              articles.length > 1) ...[
                                            const SizedBox(height: 6),
                                            _SpotlightMeta(
                                              text: metadata,
                                              count: articles.length,
                                              index: index,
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
                          right: 0,
                          top: 0,
                          child: TextButton(
                            onPressed: () => context.push('/spotlights'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.fromLTRB(0, 14, 14, 12),
                              minimumSize: const Size(48, 48),
                            ),
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 22,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFFBD3042)
                                    : const Color(0xFFFF4D4F),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              child: Text(
                                context.l10n.discoverPageLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 14 / 10,
                                  fontWeight: FontWeight(480),
                                  letterSpacing: 0,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (articles.isNotEmpty && state.refreshError != null)
            if (requiresArtworkLogin(state.refreshError))
              ArtworkLoginMessage(
                signedOutTitle: l.failureSignIn,
                placement: MessagePlacement.inline,
              )
            else
              TextButton(
                onPressed: controller.refresh,
                child: Text(l.spotlightPageChild4),
              ),
        ],
      ),
    );
  }
}

class _SpotlightMeta extends StatelessWidget {
  const _SpotlightMeta({
    required this.text,
    required this.count,
    required this.index,
  });
  final String text;
  final int count, index;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 11,
        height: 16 / 11,
        color: Color(0xCCFFFFFF),
      ),
    );
    if (count == 1) return label;
    // The five-dot track keeps its center when the feed has fewer stories.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 16),
      child: Row(
        children: [
          if (text.isNotEmpty) ...[
            Flexible(
              child: SizedBox(
                width: MediaQuery.textScalerOf(context).scale(11) * 121 / 11,
                child: label,
              ),
            ),
            const SizedBox(width: 8),
          ],
          SizedBox(
            key: const ValueKey('discover-feature-dots'),
            width: 41,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == index
                          ? Colors.white
                          : const Color(0x66FFFFFF),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

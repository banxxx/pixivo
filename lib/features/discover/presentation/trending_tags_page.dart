import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../../shared/widgets/page_header.dart';
import '../../tags/domain/tag_actions.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/domain/app_preferences.dart';
import '../application/discovery_providers.dart';
import '../domain/trending_tag.dart';

String trendingTagLocation(String name) => tagDetailLocation(name);

Future<void> refreshTrendingTags(WidgetRef ref) async {
  ref.invalidate(trendingTagsProvider);
  try {
    await ref.read(trendingTagsProvider.future);
  } catch (_) {
    // The page and compact strip render their own failure states.
  }
}

class TrendingTagsPage extends ConsumerWidget {
  const TrendingTagsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(trendingTagsProvider);
    final items = tags.isReloading ? null : tags.value;
    final hasTags = items != null && items.isNotEmpty;
    return BrowseSurface(
      body: SafeArea(
        child: Column(
          children: [
            BrowseBackHeader(title: context.l10n.discoverPageTitle),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => refreshTrendingTags(ref),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    BrowseRefreshRow(
                      key: const ValueKey('trending-intro'),
                      height: 40,
                      description: context.l10n.browseTagsSource,
                      busy: tags.isLoading,
                      onRefresh: () => refreshTrendingTags(ref),
                    ),
                    if (tags.isLoading) const LinearProgressIndicator(),
                    if (tags.hasError && !tags.isLoading)
                      hasTags
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(context.l10n.browseTagsRefreshFailed),
                            )
                          : requiresArtworkLogin(tags.error)
                          ? const ArtworkLoginMessage()
                          : PageMessage(
                              title: context.l10n.discoverPageTitle3,
                              action: TextButton(
                                onPressed: () => refreshTrendingTags(ref),
                                child: Text(context.l10n.discoverPageChild),
                              ),
                            ),
                    if (!hasTags && !tags.hasError && !tags.isLoading)
                      PageMessage(
                        title: context.l10n.discoverPageTitle2,
                        glyph: AppGlyph.tag,
                      ),
                    if (hasTags) ...[
                      for (var i = 0; i < items.length; i++) ...[
                        TrendingTagRow(tag: items[i], index: i),
                        if (i < items.length - 1)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            child: Divider(height: 1, thickness: 1),
                          ),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8.5,
                        ),
                        child: Text(
                          context.l10n.browseTagCount(items.length),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            height: 13 / 9,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TrendingTagRow extends ConsumerWidget {
  const TrendingTagRow({required this.tag, required this.index, super.key});
  final TrendingTag tag;
  final int index;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final original = ref.watch(
      appPreferencesProvider.select(
        (s) => s.value.contentLanguage == ContentLanguage.original,
      ),
    );
    final colors = Theme.of(context).colorScheme;
    final rank = '${index + 1}'.padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        key: ValueKey('trending-tag-${tag.name}'),
        onTap: () => context.push(trendingTagLocation(tag.name)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Text(
                  rank,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    height: 19 / 16,
                    fontWeight: FontWeight.w700,
                    color: index < 3 ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${tag.name}',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 19 / 13,
                          fontWeight: FontWeight(470),
                        ),
                      ),
                      if (!original &&
                          tag.translatedName != null &&
                          tag.translatedName != tag.name) ...[
                        const SizedBox(height: 2),
                        Text(
                          tag.translatedName!,
                          style: TextStyle(
                            fontSize: 9,
                            height: 13 / 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (tag.artwork case final artwork?) ...[
                  const SizedBox(width: 10),
                  SizedBox.square(
                    dimension: 34,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ArtworkImage(
                        artwork: artwork,
                        compactPlaceholder: true,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                AppGlyphIcon(
                  AppGlyph.chevronRight,
                  size: 14,
                  color: BrowseSurface.mutedIcon(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

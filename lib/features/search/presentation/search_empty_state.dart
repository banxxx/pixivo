import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../discover/application/discovery_providers.dart';

class SearchEmptyState extends ConsumerWidget {
  const SearchEmptyState({
    required this.title,
    required this.onEditWord,
    this.onReset,
    this.onFilter,
    this.onClearWord,
    this.body,
    this.onTag,
    this.partial = false,
    this.snapshot = false,
    super.key,
  });
  final String title;
  final String? body;
  final VoidCallback onEditWord;
  final VoidCallback? onReset;
  final VoidCallback? onFilter, onClearWord;
  final ValueChanged<String>? onTag;
  final bool partial;
  final bool snapshot;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final tags = onTag == null ? null : ref.watch(trendingTagsProvider);
    return Padding(
      key: const ValueKey('search-empty'),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const ValueKey('search-empty-icon'),
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppGlyphIcon(
                  AppGlyph.search,
                  size: 28,
                  color: colors.onSurfaceVariant,
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: AppGlyphIcon(
                      AppGlyph.close,
                      size: 10,
                      color: colors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            partial ? l.searchLoadedEmpty : title,
            key: const ValueKey('search-empty-title'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              height: 23 / 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            snapshot
                ? l.searchSnapshotEmptyHint
                : partial
                ? l.searchLoadedEmptyHint
                : body ?? l.searchEmptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              height: 1.6,
              color: colors.onSurfaceVariant,
            ),
          ),
          if (tags != null)
            tags.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(),
              ),
              error: (_, _) => TextButton(
                key: const ValueKey('search-empty-tags-retry'),
                onPressed: () => ref.invalidate(trendingTagsProvider),
                child: Text(
                  l.searchRetrySuggestions,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        const SizedBox(height: 12),
                        Text(
                          l.searchTryTags,
                          style: TextStyle(
                            fontSize: 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          children: [
                            for (final tag in items.take(4))
                              InkWell(
                                key: ValueKey('search-empty-tag-${tag.name}'),
                                onTap: () => onTag!(tag.name),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                    minWidth: 48,
                                  ),
                                  child: Center(
                                    widthFactor: 1,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.sizeOf(context).width -
                                            64,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        '#${tag.name}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(
                          l.searchSuggestionSource,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          if (onFilter != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(
                key: const ValueKey('nd-empty-filter'),
                onPressed: onFilter,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, 48),
                ),
                child: Text(l.searchPageTooltip2),
              ),
            ),
          if (onClearWord != null)
            TextButton(
              key: const ValueKey('nd-empty-clear'),
              onPressed: onClearWord,
              child: Text(l.novelDiscoveryClearWord),
            ),
          if (onReset != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: 160,
                child: OutlinedButton.icon(
                  key: const ValueKey('search-empty-reset'),
                  onPressed: onReset,
                  icon: const AppGlyphIcon(AppGlyph.close, size: 12),
                  label: Text(
                    l.searchClearFilters,
                    style: const TextStyle(fontSize: 10),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(160, 48),
                    foregroundColor: colors.onSurfaceVariant,
                    side: BorderSide(color: colors.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ).withoutPressOverlay(),
                ),
              ),
            ),
          TextButton(
            key: const ValueKey('search-empty-edit'),
            onPressed: onEditWord,
            child: Text(
              l.searchBackToInput,
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

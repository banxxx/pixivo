import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../discover/application/discovery_providers.dart';
import '../../../shared/widgets/page_header.dart';
import 'search_failure.dart';
import 'search_style.dart';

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
    final showSource = tags?.asData?.value.isNotEmpty == true;
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final source = Text(
      l.searchSuggestionSource,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 9,
        height: 13 / 9,
        color: colors.onSurfaceVariant,
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          key: const ValueKey('search-empty'),
          padding: EdgeInsets.fromLTRB(32, onFilter == null ? 26 : 20, 32, 26),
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
                      color: searchMuted(colors),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.brightness == Brightness.dark
                              ? colors.errorContainer
                              : const Color(0xFFFFF1F0),
                          shape: BoxShape.circle,
                        ),
                        child: AppGlyphIcon(
                          AppGlyph.close,
                          size: 11,
                          color: colors.brightness == Brightness.dark
                              ? colors.error
                              : const Color(0xFFFF4D4F),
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
                  skipLoadingOnRefresh: false,
                  error: (e, _) => SearchFailure(
                    error: e,
                    placement: MessagePlacement.footer,
                    title: l.searchFailedTags,
                    retryKey: const ValueKey('search-empty-tags-retry'),
                    retryLabel: l.searchRetrySuggestions,
                    onRetry: () => ref.invalidate(trendingTagsProvider),
                  ),
                  data: (items) => items.isEmpty
                      ? const SizedBox.shrink()
                      : Column(
                          children: [
                            const SizedBox(height: 9),
                            Text(
                              l.searchTryTags,
                              style: TextStyle(
                                fontSize: 9,
                                height: 13 / 9,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 1,
                              children: [
                                for (final tag in items.take(4))
                                  InkWell(
                                    key: ValueKey(
                                      'search-empty-tag-${tag.name}',
                                    ),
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
                                                MediaQuery.sizeOf(context)
                                                    .width -
                                                64,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                colors.surfaceContainerHighest,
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
                                              height: 13 / 9,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                ),
              if (onFilter != null)
                Padding(
                  padding: EdgeInsets.only(top: showSource ? 0 : 12),
                  child: TextButton.icon(
                    key: const ValueKey('nd-empty-filter'),
                    onPressed: onFilter,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(160, 48),
                      backgroundColor: colors.surfaceContainerLow,
                      foregroundColor: colors.onSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const AppGlyphIcon(AppGlyph.close, size: 14),
                    label: Text(
                      l.searchAdjustFilters,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (onClearWord != null)
                TextButton(
                  key: const ValueKey('nd-empty-clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primary,
                    textStyle: Theme.of(context).textTheme.labelSmall!
                        .copyWith(fontSize: 9, height: 13 / 9),
                  ),
                  onPressed: onClearWord,
                  child: Text(
                    l.novelDiscoveryClearWord,
                    style: TextStyle(
                      fontSize: 9,
                      height: 13 / 9,
                      color: colors.primary,
                      fontFamily: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.fontFamily,
                    ),
                  ),
                ),
              if (onReset != null)
                Padding(
                  padding: EdgeInsets.only(
                    top: showSource && !largeText ? 0 : 12,
                  ),
                  child: SizedBox(
                    width: 160,
                    child: OutlinedButton.icon(
                      key: const ValueKey('search-empty-reset'),
                      onPressed: onReset,
                      icon: const AppGlyphIcon(AppGlyph.close, size: 13),
                      label: Text(
                        l.searchClearFilters,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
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
              if (onClearWord == null || partial || onReset != null)
                TextButton(
                  key: const ValueKey('search-empty-edit'),
                  onPressed: onEditWord,
                  child: Text(
                    l.searchBackToInput,
                    style: TextStyle(
                      fontSize: 9,
                      height: 13 / 9,
                      fontWeight: FontWeight.w400,
                      color: colors.primary,
                    ),
                  ),
                ),
              if (showSource && largeText) source,
            ],
          ),
        ),
        if (showSource && !largeText)
          Positioned(left: 16, right: 16, bottom: 1, child: source),
      ],
    );
  }
}

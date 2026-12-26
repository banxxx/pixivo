import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_chip_label.dart';
import '../../../shared/widgets/app_filter_sheet.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import 'search_filters_sheet.dart';

typedef NovelSearchChoice = ({
  NovelSearchTarget target,
  SearchFilterOrder order,
});

class SearchNovelFiltersSheet extends ConsumerStatefulWidget {
  const SearchNovelFiltersSheet({
    required this.choice,
    required this.scope,
    super.key,
  });
  final NovelSearchChoice choice;
  final Object scope;
  @override
  ConsumerState<SearchNovelFiltersSheet> createState() =>
      _SearchNovelFiltersSheetState();
}

class _SearchNovelFiltersSheetState
    extends ConsumerState<SearchNovelFiltersSheet> {
  late NovelSearchChoice _draft = widget.choice;
  @override
  Widget build(BuildContext context) {
    final scope = (
      ref.watch(artworkAccountScopeProvider),
      ref.watch(currentUserIdProvider),
      ref.watch(novelRepositoryProvider),
    );
    if (scope != widget.scope) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      });
      return const SizedBox.shrink();
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final demo = ref.watch(demoInteractionsProvider);
    final l = context.l10n;
    return AppFilterSheet(
      elevatedFrost: true,
      closeSurface: dark ? null : Theme.of(context).colorScheme.surface,
      titleWeight: FontWeight.w500,
      applyLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
      id: 'nd-filter',
      sheetKey: const ValueKey('search-novel-target-sheet'),
      title: l.novelDiscoveryFilterTitle,
      contentHeight: MediaQuery.textScalerOf(context).scale(14) > 21
          ? 486
          : 360,
      emphasizeCancel: true,
      onReset: () => setState(
        () => _draft = (
          target: NovelSearchTarget.partialMatchForTags,
          order: SearchFilterOrder.latest,
        ),
      ),
      onApply: () {
        final current = (
          ref.read(artworkAccountScopeProvider),
          ref.read(currentUserIdProvider),
          ref.read(novelRepositoryProvider),
        );
        if (current == widget.scope) Navigator.pop(context, _draft);
      },
      applyLabel: l.novelDiscoveryApply,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.novelDiscoveryMatch,
            style: const TextStyle(
              fontSize: 12,
              height: 14 / 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Wrap(
            runSpacing: 4,
            children: [
              for (final target in NovelSearchTarget.values)
                AppFilterOption(
                  trailingGap: 6,
                  selectedWeight: FontWeight.w500,
                  selectedBorder: dark ? const Color(0xFF6E91CC) : null,
                  buttonKey: ValueKey('search-novel-target-${target.name}'),
                  selected: _draft.target == target,
                  label: switch (target) {
                    NovelSearchTarget.partialMatchForTags =>
                      l.searchFiltersSheetSearchTargetLabel,
                    NovelSearchTarget.exactMatchForTags =>
                      l.searchFiltersSheetSearchTargetLabel2,
                    NovelSearchTarget.text => l.novelBrowsePageChild3,
                    NovelSearchTarget.keyword => l.novelBrowsePageChild4,
                  },
                  onTap: () => setState(
                    () => _draft = (target: target, order: _draft.order),
                  ),
                ),
            ],
          ),

          Text(
            l.novelDiscoverySort,
            style: const TextStyle(
              fontSize: 12,
              height: 14 / 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Wrap(
            runSpacing: 4,
            children: [
              for (final order in const [
                SearchFilterOrder.combined,
                SearchFilterOrder.latest,
                SearchFilterOrder.oldest,
              ])
                AppFilterOption(
                  trailingGap: 6,
                  selectedWeight: FontWeight.w500,
                  selectedBorder: dark ? const Color(0xFF6E91CC) : null,
                  buttonKey: ValueKey(
                    order == SearchFilterOrder.combined
                        ? 'nd-filter-combined'
                        : 'nd-filter-oldest-${order == SearchFilterOrder.oldest}',
                  ),
                  selected: _draft.order == order,
                  label: order.label,
                  onTap: order.sample != null && !demo
                      ? null
                      : () => setState(
                          () => _draft = (target: _draft.target, order: order),
                        ),
                ),
            ],
          ),

          Text(
            demo ? l.searchDemoOrderNote : l.novelDiscoveryFilterHint,
            style: TextStyle(
              fontSize: 10,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

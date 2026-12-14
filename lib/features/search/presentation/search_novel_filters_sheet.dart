import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';

typedef NovelSearchChoice = ({NovelSearchTarget target, bool oldest});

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
    final l = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    return AppFrostedModalSurface(
      sheet: true,
      child: SizedBox(
        key: const ValueKey('search-novel-target-sheet'),
        height: math.min(
          large ? 520 : 394,
          MediaQuery.sizeOf(context).height * .85,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6EAF0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.novelDiscoveryFilterTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('nd-filter-reset'),
                    onPressed: () => setState(
                      () => _draft = (
                        target: NovelSearchTarget.partialMatchForTags,
                        oldest: false,
                      ),
                    ),
                    child: Text(
                      l.novelDiscoveryReset,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('nd-filter-close'),
                    tooltip: l.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.novelDiscoveryMatch,
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final target in NovelSearchTarget.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                key: ValueKey(
                                  'search-novel-target-${target.name}',
                                ),
                                selected: _draft.target == target,
                                label: Text(switch (target) {
                                  NovelSearchTarget.partialMatchForTags =>
                                    l.novelBrowsePageChild,
                                  NovelSearchTarget.exactMatchForTags =>
                                    l.novelBrowsePageChild2,
                                  NovelSearchTarget.text =>
                                    l.novelBrowsePageChild3,
                                  NovelSearchTarget.keyword =>
                                    l.novelBrowsePageChild4,
                                }, style: const TextStyle(fontSize: 11)),
                                onSelected: (_) => setState(
                                  () => _draft = (
                                    target: target,
                                    oldest: _draft.oldest,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.novelDiscoverySort,
                      style: const TextStyle(fontSize: 12),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final old in [false, true])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                key: ValueKey('nd-filter-oldest-$old'),
                                selected: _draft.oldest == old,
                                label: Text(
                                  old
                                      ? l.novelDiscoveryOldest
                                      : l.novelDiscoveryNewest,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                onSelected: (_) => setState(
                                  () => _draft = (
                                    target: _draft.target,
                                    oldest: old,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ref.watch(demoInteractionsProvider)
                          ? l.sampleFilterOrderHint
                          : l.novelDiscoveryFilterHint,
                      style: TextStyle(
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                math.max(12, MediaQuery.paddingOf(context).bottom),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: OutlinedButton(
                      key: const ValueKey('nd-filter-cancel'),
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(92, 48),
                      ),
                      child: Text(
                        l.cancel,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('nd-filter-apply'),
                      onPressed: () {
                        final current = (
                          ref.read(artworkAccountScopeProvider),
                          ref.read(currentUserIdProvider),
                          ref.read(novelRepositoryProvider),
                        );
                        if (current == widget.scope) {
                          Navigator.pop(context, _draft);
                        }
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(
                        l.novelDiscoveryApply,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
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

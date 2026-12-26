import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../application/demo_search_order.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_providers.dart';
import '../../auth/application/auth_providers.dart';
import 'search_filters_sheet.dart';
import 'search_style.dart';

class SearchResultMeta extends StatelessWidget {
  const SearchResultMeta({required this.label, this.action, super.key});
  final String label;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('search-result-meta'),
    constraints: const BoxConstraints(minHeight: 38),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 16 / 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (action != null)
          Align(
            heightFactor: MediaQuery.textScalerOf(context).scale(11) <= 16
                ? 38 / 48
                : 1,
            child: action,
          ),
      ],
    ),
  );
}

class SearchSortButton extends ConsumerWidget {
  const SearchSortButton({
    required this.value,
    required this.onChanged,
    this.novel = false,
    this.query,
    super.key,
  });
  final Object? query;
  final SearchSort value;
  final ValueChanged<SearchSort> onChanged;
  final bool novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = query != null && ref.watch(demoInteractionsProvider);
    final order = sample ? ref.watch(demoSearchOrderProvider(query!)) : null;
    return TextButton(
      key: const ValueKey('search-sort'),
      style: TextButton.styleFrom(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
        foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ).withoutPressOverlay(),
      onPressed: () async {
        FocusScope.of(context).unfocus();
        final box = context.findRenderObject()! as RenderBox;
        final anchor = box.localToGlobal(Offset.zero) & box.size;
        final scope = ref.read(artworkAccountScopeProvider);
        final user = novel ? ref.read(currentUserIdProvider) : null;
        final Object repo = novel
            ? ref.read(novelRepositoryProvider)
            : ref.read(artworkRepositoryProvider);
        final result = await showGeneralDialog<Object>(
          context: context,
          barrierDismissible: true,
          barrierLabel: MaterialLocalizations.of(context)
              .modalBarrierDismissLabel,
          barrierColor: const Color(0x3D000000),
          transitionDuration: Duration.zero,
          pageBuilder: (context, _, _) => CustomSingleChildLayout(
            delegate: _SortPosition(
              anchor,
              MediaQuery.paddingOf(context),
              MediaQuery.textScalerOf(context).scale(146),
              topOverlap: 5,
            ),
            child: Theme(
              data: searchTheme(context),
              child: _SortMenu(
                value: order ?? value,
                novel: novel,
                sample: sample,
              ),
            ),
          ),
        );
        if (!context.mounted ||
            result == null ||
            scope != ref.read(artworkAccountScopeProvider) ||
            novel && user != ref.read(currentUserIdProvider) ||
            !identical(
              repo,
              novel
                  ? ref.read(novelRepositoryProvider)
                  : ref.read(artworkRepositoryProvider),
            )) {
          return;
        }
        if (sample) {
          ref
              .read(demoSearchOrderProvider(query!).notifier)
              .select(result is DemoSearchOrder ? result : null);
        }
        if (result is SearchSort) {
          onChanged(result);
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            switch (order) {
              DemoSearchOrder.popular => context.l10n.searchSortPopular,
              DemoSearchOrder.combined => context.l10n.searchSortCombined,
              null => searchSortLabel(value),
            },
            style: const TextStyle(
              fontSize: 10,
              height: 1.4,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(width: 4),
          const AppGlyphIcon(AppGlyph.chevronDown, size: 11),
        ],
      ),
    );
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu({
    required this.value,
    required this.novel,
    required this.sample,
  });
  final Object value;
  final bool sample;
  final bool novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    });
    ref.listen(artworkAccountScopeProvider, (_, _) => close());
    if (novel) {
      ref.listen(currentUserIdProvider, (_, _) => close());
      ref.listen(novelRepositoryProvider, (_, _) => close());
    } else {
      ref.listen(artworkRepositoryProvider, (_, _) => close());
    }
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final compact = MediaQuery.textScalerOf(context).scale(12) <= 14;
    Widget option(String label, Object? sort, String key) {
      final selected = sort == value;
      final enabled = sort != null;
      return Semantics(
        enabled: enabled,
        selected: selected,
        child: InkWell(
          key: ValueKey(key),
          onTap: enabled ? () => Navigator.pop(context, sort) : null,
          child: Container(
            constraints: BoxConstraints(minHeight: compact ? 38 : 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 6,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                    color: selected
                        ? colors.primary
                        : enabled
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                  ),
                ),
                if (selected)
                  AppGlyphIcon(AppGlyph.check, size: 14, color: colors.primary)
                else if (!enabled)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l.searchSortUnavailable,
                        style: TextStyle(
                          fontSize: 9,
                          height: 13 / 9,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return AppFrostedModalSurface(
      key: const ValueKey('search-sort-menu'),
      elevatedFrost: true,
      borderRadius: BorderRadius.circular(16),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(
              l.searchSortCombined,
              sample ? DemoSearchOrder.combined : null,
              'search-sort-combined',
            ),
            option(
              l.searchSortLatest,
              SearchSort.dateDescending,
              'search-sort-latest',
            ),
            option(
              l.searchSortOldest,
              SearchSort.dateAscending,
              'search-sort-oldest',
            ),
            option(
              l.searchSortPopular,
              sample ? DemoSearchOrder.popular : null,
              'search-sort-popular',
            ),
          ],
        ),
      ),
    );
  }
}

class _SortPosition extends SingleChildLayoutDelegate {
  const _SortPosition(
    this.anchor,
    this.padding,
    this.width, {
    required this.topOverlap,
  });
  final Rect anchor;
  final EdgeInsets padding;
  final double width;
  final double topOverlap;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final available = math.max(
      0.0,
      constraints.maxWidth - padding.horizontal - 32,
    );
    final menuWidth = math.min(width, available);
    return BoxConstraints(
      maxWidth: menuWidth,
      minWidth: menuWidth,
      maxHeight: math.max(0, constraints.maxHeight - padding.vertical - 16),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchor.right - childSize.width).clamp(
      padding.left + 16,
      math.max(
        padding.left + 16,
        size.width - padding.right - childSize.width - 16,
      ),
    ),
    (anchor.bottom + 2 - topOverlap).clamp(
      padding.top + 8,
      math.max(
        padding.top + 8,
        size.height - padding.bottom - childSize.height - 8,
      ),
    ),
  );
  @override
  bool shouldRelayout(_SortPosition oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      width != oldDelegate.width ||
      topOverlap != oldDelegate.topOverlap;
}

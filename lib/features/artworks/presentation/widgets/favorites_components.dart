import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/theme/app_press.dart';
import '../../../../shared/theme/collection_style.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../application/favorites_scope.dart';
import '../../domain/bookmark_visibility.dart';

TextStyle favoritesText(
  BuildContext context,
  double size, {
  bool secondary = false,
  FontWeight weight = FontWeight.w400,
}) => Theme.of(context).textTheme.bodySmall!.copyWith(
  fontSize: size,
  height: 1.4,
  fontWeight: weight,
  color: secondary
      ? (CollectionStyle.dark(context)
            ? AppColors.commentDarkTextSecondary
            : Theme.of(context).colorScheme.onSurfaceVariant)
      : Theme.of(context).colorScheme.onSurface,
);

class FavoritesScopeGuard extends ConsumerWidget {
  const FavoritesScopeGuard({
    required this.scope,
    required this.child,
    super.key,
  });
  final FavoritesScope scope;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(favoritesScopeProvider);
    if (current != scope) {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
    }
    return IgnorePointer(ignoring: current != scope, child: child);
  }
}

class TagVisibilityTabs extends StatelessWidget {
  const TagVisibilityTabs({
    required this.value,
    required this.onChanged,
    this.keyPrefix = 'tag',
    super.key,
  });
  final BookmarkVisibility value;
  final ValueChanged<BookmarkVisibility>? onChanged;
  final String keyPrefix;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: MediaQuery.textScalerOf(context).scale(13) > 20 ? 12 : 0,
          children: [
            for (final v in BookmarkVisibility.values)
              Semantics(
                selected: value == v,
                child: TextButton(
                  key: ValueKey('$keyPrefix-visibility-${v.name}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    alignment: AlignmentDirectional.centerStart,
                    padding: EdgeInsets.zero,
                    foregroundColor: value == v
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                  ).withoutPressOverlay(),
                  onPressed: onChanged == null ? null : () => onChanged!(v),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (v == BookmarkVisibility.private) ...[
                            const AppGlyphIcon(AppGlyph.lockOutline, size: 12),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            v == BookmarkVisibility.public
                                ? s.publicVisibility
                                : s.privateVisibility,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: value == v
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 18,
                        height: 2,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1),
                          color: value == v
                              ? AppActionColors.of(context).onSoft
                              : Colors.transparent,
                        ),
                      ),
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

class FavoritesFilters extends StatelessWidget {
  const FavoritesFilters({
    required this.visibility,
    required this.tag,
    required this.onVisibility,
    required this.onTag,
    super.key,
  });
  final BookmarkVisibility visibility;
  final String? tag;
  final ValueChanged<BookmarkVisibility>? onVisibility;
  final VoidCallback? onTag;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, c = Theme.of(context).colorScheme;
    return Column(
      children: [
        TagVisibilityTabs(
          key: const ValueKey('favorites-visibility-tabs'),
          keyPrefix: 'bookmarks',
          value: visibility,
          onChanged: onVisibility,
        ),
        Padding(
          key: const ValueKey('favorites-filter-row'),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Tooltip(
                    triggerMode: TooltipTriggerMode.longPress,
                    message: tag ?? s.bookmarkTagsSheetTitle2,
                    child: TextButton(
                      key: const ValueKey('bookmark-tags-filter'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(94, 48),
                        alignment: AlignmentDirectional.centerStart,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: onTag,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 30),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: CollectionStyle.panel(context),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sell_outlined,
                              size: 12,
                              color: c.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                tag ?? s.bookmarkTagsSheetTitle2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: favoritesText(
                                  context,
                                  10,
                                  secondary: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            AppGlyphIcon(
                              AppGlyph.chevronDown,
                              size: 11,
                              color: c.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                s.bookmarksPageChildren,
                style: favoritesText(context, 9, secondary: true),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

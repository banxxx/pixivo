import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_press.dart';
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
      ? Theme.of(context).colorScheme.onSurfaceVariant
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
        Container(
          key: const ValueKey('favorites-visibility-tabs'),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 12,
            children: [
              for (final v in BookmarkVisibility.values)
                Semantics(
                  selected: visibility == v,
                  child: TextButton(
                    key: ValueKey('bookmarks-visibility-${v.name}'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      foregroundColor: visibility == v
                          ? c.onSurface
                          : c.onSurfaceVariant,
                    ).withoutPressOverlay(),
                    onPressed: onVisibility == null
                        ? null
                        : () => onVisibility!(v),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (v == BookmarkVisibility.private) ...[
                              const AppGlyphIcon(AppGlyph.lock, size: 12),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              v == BookmarkVisibility.public
                                  ? s.publicVisibility
                                  : s.privateVisibility,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: visibility == v
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 18,
                          height: 2,
                          color: visibility == v
                              ? c.primary
                              : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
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
                          color: c.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppGlyphIcon(
                              AppGlyph.tag,
                              size: 12,
                              color: c.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                tag ?? s.bookmarkTagsSheetTitle2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: favoritesText(context, 10),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.keyboard_arrow_down, size: 12),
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

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/widgets/app_chip_label.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../domain/bookmark_visibility.dart';

/// The public/private choice can be unset while the bookmark is being read.
class BookmarkVisibilitySelector extends StatelessWidget {
  const BookmarkVisibilitySelector({
    required this.selected,
    required this.onChanged,
    this.dimmed = false,
    super.key,
  });
  final BookmarkVisibility? selected;
  final ValueChanged<BookmarkVisibility>? onChanged;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final l = context.l10n;
    Widget visibility(BookmarkVisibility value) => Expanded(
      child: Semantics(
        selected: selected == value,
        inMutuallyExclusiveGroup: true,
        child: TextButton(
          key: ValueKey('bookmark-visibility-${value.name}'),
          onPressed: onChanged == null ? null : () => onChanged!(value),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: EdgeInsetsDirectional.only(
              start: value == BookmarkVisibility.public ? 3 : 1.5,
              end: value == BookmarkVisibility.public ? 1.5 : 3,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: selected == value
                  ? (dimmed ? c.primary.withValues(alpha: .5) : c.primary)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppGlyphIcon(
                  value == BookmarkVisibility.public
                      ? AppGlyph.globe
                      : AppGlyph.lock,
                  size: 14,
                  color: selected == value ? c.onPrimary : c.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value == BookmarkVisibility.public
                        ? l.publicVisibility
                        : l.privateVisibility,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      fontWeight: selected == value
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: selected == value
                          ? c.onPrimary
                          : c.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          top: 5,
          bottom: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        Row(
          children: [
            visibility(BookmarkVisibility.public),
            visibility(BookmarkVisibility.private),
          ],
        ),
      ],
    );
  }
}

class BookmarkTagSuggestion extends StatelessWidget {
  const BookmarkTagSuggestion({
    required this.tag,
    required this.onPressed,
    super.key,
  });
  final String tag;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ActionChip(
      label: AppChipLabel(
        horizontalPadding: 9,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppGlyphIcon(
              AppGlyph.plus,
              size: 9,
              color: c.brightness == Brightness.light
                  ? const Color(0xFFA7ADB7)
                  : c.onSurfaceVariant,
            ),
            const SizedBox(width: 3),
            Flexible(child: Text(tag)),
          ],
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      labelStyle: TextStyle(
        fontFamily: 'Noto Sans SC',
        fontSize: 10,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: onPressed == null
            ? c.onSurface.withValues(alpha: .38)
            : c.onSurfaceVariant,
      ),
      onPressed: onPressed,
    );
  }
}

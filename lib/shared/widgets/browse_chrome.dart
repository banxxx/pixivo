import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'app_glyph.dart';

/// Compact browsing chrome; content grows with the system text size.
class BrowseBackHeader extends StatelessWidget {
  const BrowseBackHeader({
    required this.title,
    this.actions = const [],
    this.homeWhenDirect = false,
    super.key,
  });
  final String title;
  final List<Widget> actions;
  final bool homeWhenDirect;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          height: 52,
          child: IconButton(
            tooltip: homeWhenDirect && !context.canPop()
                ? context.l10n.settingsSectionsChild
                : MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(homeWhenDirect ? '/home' : '/discover'),
            padding: const EdgeInsets.only(left: 16, right: 10),
            icon: AppGlyphIcon(
              homeWhenDirect && !context.canPop()
                  ? AppGlyph.home
                  : AppGlyph.chevronLeft,
              size: 22,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  height: 25 / 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        ...actions,
      ],
    ),
  );
}

class BrowseRefreshRow extends StatelessWidget {
  const BrowseRefreshRow({
    required this.description,
    required this.onRefresh,
    this.busy = false,
    this.height = 44,
    super.key,
  });
  final String description;
  final VoidCallback onRefresh;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                fontSize: 11,
                height: 16 / 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: busy ? null : onRefresh,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size(49, height),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppGlyphIcon(AppGlyph.refresh, size: 12),
                const SizedBox(width: 4),
                Text(
                  context.l10n.browseRefresh,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: FontWeight.w500,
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

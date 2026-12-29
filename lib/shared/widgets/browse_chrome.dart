import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../app/theme/app_theme.dart';
import 'app_glyph.dart';

/// Browse pages share a neutral palette without changing the outer shell,
/// other routes, or the user's chosen accent.
class BrowseSurface extends StatelessWidget {
  const BrowseSurface({required this.body, super.key}) : embedded = false;
  const BrowseSurface.embedded({required Widget child, super.key})
    : embedded = true,
      body = child;

  final Widget body;
  final bool embedded;

  static ColorScheme colorsOf(BuildContext context) {
    final base = Theme.of(context).colorScheme;
    if (base.brightness == Brightness.light) return base;
    final actions = AppActionColors.of(context);
    return base.copyWith(
      surface: AppColors.darkBackground,
      onSurface: AppColors.commentDarkText,
      onSurfaceVariant: AppColors.commentDarkTextSecondary,
      outline: AppColors.commentDarkTextMuted,
      outlineVariant: AppColors.commentDarkBorder,
      surfaceContainerHighest: AppColors.commentDarkRaisedSurface,
      primary: actions == AppActionColors.dark
          ? AppColors.darkAccent
          : base.primary,
      primaryContainer: actions.soft,
    );
  }

  static Color mutedIcon(BuildContext context) =>
      AppColors.commentMutedIconFor(Theme.of(context).brightness);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = colorsOf(context);
    final page = embedded
        ? Material(
            color: colors.surface,
            child: SafeArea(bottom: false, child: body),
          )
        : Scaffold(body: body);
    if (theme.brightness == Brightness.light) return page;
    return Theme(
      data: theme.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        dividerColor: colors.outlineVariant,
        iconTheme: theme.iconTheme.copyWith(color: colors.onSurface),
        textTheme: theme.textTheme.apply(
          bodyColor: colors.onSurface,
          displayColor: colors.onSurface,
        ),
      ),
      child: page,
    );
  }
}

/// Compact browsing chrome; content grows with the system text size.
class BrowseBackHeader extends StatelessWidget {
  const BrowseBackHeader({
    required this.title,
    this.actions = const [],
    this.homeWhenDirect = false,
    this.height = 52,
    super.key,
  });
  final String title;
  final List<Widget> actions;
  final bool homeWhenDirect;
  final double height;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          height: height,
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
                  fontWeight: FontWeight(480),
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
                    fontWeight: FontWeight(440),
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

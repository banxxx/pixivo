import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/theme/app_layout.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'settings_sections.dart';

export '../../../shared/theme/settings_theme.dart';

/// The O-series uses a navigation strip above the large in-content heading.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    this.overview = false,
    this.actions,
    super.key,
  });
  final String title, subtitle;
  final List<Widget> children;
  final bool overview;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!overview || theme.brightness != Brightness.dark) {
      return _buildPage(context);
    }
    final action = AppActionColors.of(context);
    final palette = AppIconPalette.of(context);
    // O1 uses the navigation glass and its own icon tiles. Other settings
    // screens retain the palettes of their individual controls.
    final local = theme.copyWith(
      scaffoldBackgroundColor: AppColors.darkBackground,
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.commentDarkText,
        iconTheme: theme.iconTheme.copyWith(color: AppColors.commentDarkText),
      ),
      colorScheme: theme.colorScheme.copyWith(
        outline: AppColors.commentDarkTextMuted,
      ),
      textTheme: theme.textTheme.copyWith(
        headlineMedium: theme.textTheme.headlineMedium!.copyWith(
          color: AppColors.commentDarkText,
        ),
        bodyMedium: theme.textTheme.bodyMedium!.copyWith(
          color: AppColors.commentDarkText,
        ),
        bodySmall: theme.textTheme.bodySmall!.copyWith(
          color: AppColors.commentDarkTextSecondary,
        ),
      ),
      extensions: [
        ...theme.extensions.values,
        AppSurfaces.of(context).copyWith(
          panel: AppSurfaces.darkGlass,
          panelEdge: const Color(0x1FFFFFFF),
        ),
        palette.withDarkNavigationTiles(
          accent: action.onSoft,
          accentBackground: action.soft,
        ),
      ],
    );
    return Theme(
      data: local,
      child: Builder(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leadingWidth: overview ? 54 : null,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
              )
            : null,
        actions: actions ?? const [BrowseHomeAction()],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: overview ? 4 : 24),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppLayout.of(context).panelInset,
                0,
                AppLayout.of(context).panelInset,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.textTheme.headlineMedium!.copyWith(
                        fontWeight: const FontWeight(460),
                        height: overview ? 41 / 28 : 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: 13,
                      height: overview ? 19 / 13 : 1.5,
                    ),
                  ),
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

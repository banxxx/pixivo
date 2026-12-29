import 'package:material_ui/material_ui.dart';

import '../../shared/theme/app_layout.dart';
import '../../shared/theme/app_icon_palette.dart';
import '../../shared/theme/app_motion.dart';
import '../../shared/theme/app_press.dart';
import '../../shared/theme/app_surfaces.dart';

abstract final class AppColors {
  static const background = Color(0xFFFFFFFF);
  static const ink = Color(0xFF17181A);
  static const secondary = Color(0xFF656D78);
  static const muted = Color(0xFFA7ADB7);
  static const line = Color(0xFFE6EAF0);
  static const accent = Color(0xFF2F6BFF);
  static const accentSoft = Color(0xFFEAF0FF);
  static const illustration = Color(0xFFF6C453);
  static const commentInputDarkBackground = Color(0xFF171C24);
  static const commentInputDarkEdge = Color(0xFF71829C);
  static const darkBackground = Color(0xFF101318);
  static const commentDarkBackground = darkBackground;
  static const commentDarkSurface = Color(0xFF1D222B);
  static const commentDarkRaisedSurface = Color(0xFF2B323E);
  static const commentDarkText = Color(0xFFEDF1F7);
  static const commentDarkTextSecondary = Color(0xFFAEB8C8);
  static const commentDarkTextMuted = Color(0xFF7F8A9D);
  static const commentDarkBorder = Color(0xFF394352);
  static const darkAccent = Color(0xFF89ACFF);
  static const darkAccentSoft = Color(0xFF23365A);
  static const commentDarkAccent = darkAccent;
  static const commentDarkAccentSoft = darkAccentSoft;
  static const commentMutedIcon = Color(0xFFA7ADB7);

  static Color commentMutedIconFor(Brightness brightness) =>
      brightness == Brightness.dark ? commentDarkTextMuted : commentMutedIcon;
}

/// Reviewed foreground pairs for compact actions and metadata badges.
/// Custom accent themes keep both foregrounds from the generated scheme.
class AppActionColors extends ThemeExtension<AppActionColors> {
  const AppActionColors(this.fill, this.onFill, this.soft, this.onSoft);

  final Color fill, onFill, soft, onSoft;

  static const light = AppActionColors(
    AppColors.accent,
    Colors.white,
    AppColors.accentSoft,
    AppColors.accent,
  );
  static const dark = AppActionColors(
    Color(0xFF2F68F5),
    Colors.white,
    AppColors.darkAccentSoft,
    AppColors.darkAccent,
  );

  factory AppActionColors.fromScheme(ColorScheme colors) => AppActionColors(
    colors.primary,
    colors.onPrimary,
    colors.primaryContainer,
    colors.onPrimaryContainer,
  );

  static AppActionColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppActionColors>() ??
        AppActionColors.fromScheme(theme.colorScheme);
  }

  @override
  AppActionColors copyWith({
    Color? fill,
    Color? onFill,
    Color? soft,
    Color? onSoft,
  }) => AppActionColors(
    fill ?? this.fill,
    onFill ?? this.onFill,
    soft ?? this.soft,
    onSoft ?? this.onSoft,
  );

  @override
  AppActionColors lerp(AppActionColors? other, double t) {
    if (other == null) return this;
    return AppActionColors(
      Color.lerp(fill, other.fill, t)!,
      Color.lerp(onFill, other.onFill, t)!,
      Color.lerp(soft, other.soft, t)!,
      Color.lerp(onSoft, other.onSoft, t)!,
    );
  }
}

abstract final class AppTheme {
  static ThemeData get light => build(brightness: Brightness.light);
  static ThemeData get dark => build(brightness: Brightness.dark);

  /// Both brightnesses share typography and controls. Callers may supply
  /// reviewed variants without branching inside individual pages.
  static ThemeData build({
    required Brightness brightness,
    Color? accent,
    String? fontFamily,
    AppLayout layout = const AppLayout(),
    AppMotion motion = const AppMotion(),
    AppSurfaces? surfaces,
  }) {
    var colors = ColorScheme.fromSeed(
      seedColor: accent ?? AppColors.accent,
      brightness: brightness,
    );
    if (brightness == Brightness.light) {
      colors = colors.copyWith(
        surface: AppColors.background,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.secondary,
        outline: AppColors.secondary,
        outlineVariant: AppColors.line,
        surfaceContainerLow: const Color(0xFFF6F7F9),
        surfaceContainerHighest: const Color(0xFFEDF0F5),
        error: const Color(0xFFB3261E),
      );
      if (accent == null) {
        // Custom seeds keep generated foregrounds rather than forcing white
        // text over an arbitrary user color. Retain the reviewed default.
        colors = colors.copyWith(
          primary: AppColors.accent,
          onPrimary: Colors.white,
          primaryContainer: AppColors.accentSoft,
          onPrimaryContainer: const Color(0xFF2458D3),
        );
      }
    }
    final surfaceRoles = surfaces ?? AppSurfaces.fromScheme(colors);
    final pressOverlay = appPressOverlay();
    final buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(48, layout.controlHeight)),
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: layout.pageInset,
          vertical: layout.gap,
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(layout.buttonRadius),
        ),
      ),
      overlayColor: pressOverlay,
      animationDuration: motion.feedback,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: fontFamily ?? 'Noto Sans SC',
      fontFamilyFallback: const ['Noto Sans JP', 'Inter'],
      scaffoldBackgroundColor: colors.surface,
      canvasColor: colors.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: const Color(0xFF1F2430),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: const TextStyle(
          fontFamily: 'Noto Sans SC',
          fontFamilyFallback: ['Noto Sans JP', 'Inter'],
          fontSize: 12,
          height: 20 / 12,
          color: Colors.white,
        ),
        actionTextColor: const Color(0xFF7FA6FF),
      ),
      extensions: [
        layout,
        motion,
        surfaceRoles,
        AppIconPalette.fromScheme(colors),
        if (accent != null)
          AppActionColors.fromScheme(colors)
        else
          brightness == Brightness.dark
              ? AppActionColors.dark
              : AppActionColors.light,
      ],
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
          tapTargetSize: MaterialTapTargetSize.padded,
          overlayColor: pressOverlay,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: buttonStyle),
      filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: buttonStyle),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHighest,
        linearMinHeight: 4,
        borderRadius: BorderRadius.circular(2),
        stopIndicatorColor: Colors.transparent,
        stopIndicatorRadius: 0,
        trackGap: 0,
        circularTrackColor: colors.surfaceContainerHighest,
        strokeWidth: 2,
        strokeCap: StrokeCap.round,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceRoles.modal,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(layout.modalRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceRoles.modal,
        modalBackgroundColor: surfaceRoles.modal,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(layout.modalRadius),
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      checkboxTheme: CheckboxThemeData(overlayColor: pressOverlay),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(overlayColor: pressOverlay),
      ),
      chipTheme: const ChipThemeData(pressElevation: 0),
      tooltipTheme: const TooltipThemeData(
        triggerMode: TooltipTriggerMode.manual,
      ),
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
    );
    TextStyle type(
      TextStyle? original,
      double size,
      double height, {
      FontWeight? weight,
      bool secondary = false,
    }) => (original ?? const TextStyle()).copyWith(
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: 0,
      color: secondary ? colors.onSurfaceVariant : colors.onSurface,
    );
    final text = base.textTheme;
    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: type(
          text.headlineMedium,
          28,
          1.25,
          weight: FontWeight.w700,
        ),
        headlineSmall: type(
          text.headlineSmall,
          24,
          1.3,
          weight: FontWeight.w700,
        ),
        titleLarge: type(text.titleLarge, 20, 1.35, weight: FontWeight.w700),
        titleMedium: type(text.titleMedium, 17, 1.4, weight: FontWeight.w600),
        titleSmall: type(text.titleSmall, 14, 1.4, weight: FontWeight.w600),
        bodyLarge: type(text.bodyLarge, 16, 1.5),
        bodyMedium: type(text.bodyMedium, 14, 1.5),
        bodySmall: type(text.bodySmall, 12, 1.4, secondary: true),
        labelLarge: type(text.labelLarge, 14, 1.4, weight: FontWeight.w600),
        labelMedium: type(
          text.labelMedium,
          12,
          1.3,
          weight: FontWeight.w500,
          secondary: true,
        ),
        labelSmall: type(text.labelSmall, 11, 1.3, secondary: true),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: layout.pageInset,
        iconTheme: IconThemeData(size: 22, color: colors.onSurface),
        titleTextStyle: type(
          text.titleLarge,
          20,
          1.35,
          weight: FontWeight.w600,
        ),
      ),
      iconTheme: IconThemeData(size: 22, color: colors.onSurface),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.onSurfaceVariant,
        textColor: colors.onSurface,
        contentPadding: EdgeInsets.symmetric(horizontal: layout.pageInset),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _PreferenceTransition(),
          TargetPlatform.iOS: _PreferenceTransition(),
          TargetPlatform.windows: _PreferenceTransition(),
        },
      ),
    );
  }
}

class _PreferenceTransition extends PageTransitionsBuilder {
  const _PreferenceTransition();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final builder = switch (Theme.of(context).platform) {
      TargetPlatform.iOS =>
        const PageTransitionsTheme().builders[TargetPlatform.iOS]!,
      TargetPlatform.android => const PredictiveBackPageTransitionsBuilder(),
      _ => const FadeForwardsPageTransitionsBuilder(),
    };
    final reduce = MediaQuery.disableAnimationsOf(context);
    return builder.buildTransitions(
      route,
      context,
      reduce ? kAlwaysCompleteAnimation : animation,
      reduce ? kAlwaysDismissedAnimation : secondaryAnimation,
      child,
    );
  }
}

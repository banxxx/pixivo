import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_switch.dart';

export '../../../shared/theme/app_icon_palette.dart' show AppIconTone;
export '../../../shared/widgets/app_glyph.dart' show AppGlyph;

class SettingsIcon extends StatelessWidget {
  const SettingsIcon({this.glyph, this.icon, required this.tone, super.key});
  final AppGlyph? glyph;
  final IconData? icon;
  final AppIconTone tone;
  @override
  Widget build(BuildContext context) {
    final colors = AppIconPalette.of(context).tones[tone]!;
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: glyph != null
            ? AppGlyphIcon(glyph!, color: colors.foreground)
            : Icon(icon, color: colors.foreground, size: 18),
      ),
    );
  }
}

/// Minimum row height follows the design; long labels may expand naturally.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.control,
    this.onTap,
    this.canRequestFocus = true,
    this.excludeTapSemantics = false,
    this.overview = false,
    this.verticalPadding = 10,
    super.key,
  });
  final String title;
  final String? subtitle;
  final Widget? leading, trailing;

  /// A larger inline control moves below the label on small screens.
  final Widget? control;
  final VoidCallback? onTap;
  final bool canRequestFocus, excludeTapSemantics;
  final bool overview;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            control != null &&
            (constraints.maxWidth < 340 ||
                MediaQuery.textScalerOf(context).scale(15) > 18);
        final labels = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 15,
                height: overview ? 22 / 15 : null,
                fontWeight: overview ? const FontWeight(440) : FontWeight.w500,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: theme.textTheme.bodySmall),
            ],
          ],
        );
        return InkWell(
          onTap: onTap,
          canRequestFocus: canRequestFocus,
          excludeFromSemantics: excludeTapSemantics,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: overview ? 60 : 64),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: verticalPadding,
              ),
              child: Column(
                mainAxisAlignment: overview
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (leading != null) ...[
                        leading!,
                        const SizedBox(width: 12),
                      ],
                      Expanded(child: labels),
                      if (trailing != null) ...[
                        const SizedBox(width: 12),
                        trailing!,
                      ],
                      if (control != null && !stacked) ...[
                        const SizedBox(width: 12),
                        SizedBox(width: 174, child: control!),
                      ],
                    ],
                  ),
                  if (stacked) ...[const SizedBox(height: 8), control!],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.leading,
    this.verticalPadding = 10,
    this.inactiveBorder,
    this.overview = false,
    super.key,
  });
  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool value;
  final double verticalPadding;
  final Color? inactiveBorder;
  final bool overview;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: SettingsRow(
      title: title,
      subtitle: subtitle,
      leading: leading,
      overview: overview,
      verticalPadding: verticalPadding,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      canRequestFocus: false,
      excludeTapSemantics: true,
      trailing: AppSwitch(
        value: value,
        onChanged: onChanged,
        inactiveBorder: inactiveBorder,
      ),
    ),
  );
}

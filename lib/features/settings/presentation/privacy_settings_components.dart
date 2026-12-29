import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/app_glyph.dart' show AppGlyphIcon;
import 'settings_row.dart';

class PrivacySettingsGroup extends StatelessWidget {
  const PrivacySettingsGroup({
    required this.title,
    required this.children,
    super.key,
  });
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            height: 19 / 13,
            letterSpacing: .4,
            fontWeight: FontWeight.w400,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      const SizedBox(height: 12),
      AppSurface.frosted(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: children),
        ),
      ),
    ],
  );
}

class PrivacySettingsRow extends StatelessWidget {
  const PrivacySettingsRow({
    required this.title,
    this.subtitle,
    required this.glyph,
    required this.tone,
    this.value,
    this.onChanged,
    this.onTap,
    this.chevron = false,
    this.paused = false,
    this.trailing,
    super.key,
  });
  final String title;
  final String? subtitle;
  final AppGlyph glyph;
  final AppIconTone tone;
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onTap;
  final bool chevron, paused;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final toggle = value != null;
    return MergeSemantics(
      child: InkWell(
        canRequestFocus: !toggle,
        excludeFromSemantics: toggle,
        onTap: toggle
            ? onChanged == null
                  ? null
                  : () => onChanged!(!value!)
            : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Opacity(
                  opacity: paused ? .45 : 1,
                  child: SettingsIcon(glyph: glyph, tone: tone),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 22 / 15,
                          fontWeight: FontWeight.w400,
                          color: paused
                              ? colors.brightness == Brightness.light
                                    ? const Color(0xFFA7ADB7)
                                    : colors.outline
                              : colors.onSurface,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  trailing!,
                ] else if (toggle) ...[
                  const SizedBox(width: 10),
                  // Keep the 44px track aligned with the design's right edge;
                  // its 48px hit area reaches into the panel's safe padding.
                  Transform.translate(
                    offset: const Offset(2, 0),
                    child: AppSwitch(
                      value: value!,
                      inactiveBorder: colors.brightness == Brightness.dark
                          ? colors.outline
                          : null,
                      onChanged: onChanged,
                      disabledOpacity: paused ? .65 : null,
                      mutedWhenDisabled: paused,
                    ),
                  ),
                ] else if (chevron) ...[
                  const SizedBox(width: 12),
                  AppGlyphIcon(
                    AppGlyph.chevronRight,
                    size: 16,
                    color: colors.brightness == Brightness.light
                        ? const Color(0xFFA7ADB7)
                        : colors.outline,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

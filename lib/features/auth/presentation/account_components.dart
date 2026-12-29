import '../../../shared/widgets/app_frosted_modal_surface.dart';

import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../settings/presentation/settings_row.dart';

class AccountSection extends StatelessWidget {
  const AccountSection({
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
      const SizedBox(height: 12),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 20),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      AppSurface.frosted(
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 1),
              children[i],
            ],
          ],
        ),
      ),
    ],
  );
}

class AccountRow extends StatelessWidget {
  const AccountRow({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.tone,
    this.onTap,
    this.value,
    this.trailing,
    this.danger = false,
    this.semanticLabel,
    super.key,
  });
  final String title, subtitle;
  final String? value, semanticLabel;
  final AppGlyph glyph;
  final AppIconTone tone;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxWidth < 290 ||
                    MediaQuery.textScalerOf(context).scale(15) > 20;
                return Row(
                  children: [
                    SettingsIcon(glyph: glyph, tone: tone),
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
                              color: danger
                                  ? accountDanger(context)
                                  : colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            compact && value != null
                                ? '$subtitle · $value'
                                : subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              height: 17 / 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (value != null && !compact) ...[
                      Text(
                        value!,
                        style: TextStyle(
                          fontSize: 13,
                          height: 19 / 13,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    trailing ??
                        AppGlyphIcon(
                          AppGlyph.chevronRight,
                          size: 18,
                          color: colors.brightness == Brightness.dark
                              ? colors.outline
                              : colors.outline.withValues(alpha: .55),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

Color accountDanger(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFFF4D4F)
    : Theme.of(context).colorScheme.error;

typedef AccountModalSurface = AppFrostedModalSurface;

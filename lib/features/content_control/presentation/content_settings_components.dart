import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../settings/presentation/settings_row.dart';
import '../application/content_control_providers.dart';

class ContentSettingsGroup extends StatelessWidget {
  const ContentSettingsGroup({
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 20),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              letterSpacing: .4,
              fontWeight: FontWeight.w400,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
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

class ContentSettingsRow extends StatelessWidget {
  const ContentSettingsRow({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.tone,
    this.hint,
    this.official = false,
    this.value,
    this.onChanged,
    this.onTap,
    this.summary,
    super.key,
  });
  final String title, subtitle;
  final String? hint, summary;
  final AppGlyph glyph;
  final AppIconTone tone;
  final bool official;
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final toggle = value != null;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        context.l10n.contentOfficial,
        style: TextStyle(
          fontSize: 10,
          height: 1.4,
          color: colors.brightness == Brightness.dark
              ? colors.onPrimaryContainer
              : colors.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        hint: hint,
        child: InkWell(
          canRequestFocus: !toggle,
          excludeFromSemantics: toggle,
          onTap: toggle
              ? onChanged == null
                    ? null
                    : () => onChanged!(!value!)
              : onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(15) > 18;
              final labels = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      fontWeight: FontWeight.w400,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (official && stacked) ...[
                    const SizedBox(height: 4),
                    badge,
                  ],
                  if (summary != null && stacked) ...[
                    const SizedBox(height: 4),
                    Text(
                      summary!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 19 / 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              );
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      SettingsIcon(glyph: glyph, tone: tone),
                      const SizedBox(width: 12),
                      Expanded(child: labels),
                      if (official && !stacked) ...[
                        const SizedBox(width: 12),
                        badge,
                      ],
                      if (summary != null && !stacked) ...[
                        const SizedBox(width: 12),
                        Text(
                          summary!,
                          style: TextStyle(
                            fontSize: 13,
                            height: 19 / 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(width: 12),
                      if (toggle)
                        SizedBox(
                          width: 44,
                          height: 48,
                          child: OverflowBox(
                            minWidth: 48,
                            maxWidth: 48,
                            child: AppSwitch(
                              value: value!,
                              inactiveBorder:
                                  colors.brightness == Brightness.dark
                                  ? colors.outline
                                  : null,
                              disabledOpacity: .55,
                              onChanged: onChanged,
                            ),
                          ),
                        )
                      else
                        AppGlyphIcon(
                          AppGlyph.chevronRight,
                          size: 18,
                          color: colors.brightness == Brightness.light
                              ? const Color(0xFFA7ADB7)
                              : colors.outline,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class LocalContentStatus extends ConsumerWidget {
  const LocalContentStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(contentControlsProvider);
    final strings = context.l10n;
    return Column(
      children: [
        if (local.isRestoring || local.isSaving)
          LinearProgressIndicator(
            semanticsLabel: strings.contentPreferencesPageSemanticsLabel2,
          ),
        if (local.failure != null)
          ListTile(
            title: Text(
              local.restoreFailed
                  ? strings.contentPreferencesPageTitle11
                  : strings.contentPreferencesPageTitle12,
            ),
            subtitle: Text(strings.contentPreferencesPageSubtitle10),
            trailing: local.restoreFailed
                ? TextButton(
                    onPressed: () => ref.invalidate(contentControlsProvider),
                    child: Text(strings.reload),
                  )
                : null,
          ),
      ],
    );
  }
}

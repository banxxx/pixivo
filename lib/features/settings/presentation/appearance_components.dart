import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import 'settings_row.dart';

/// O18 controls keep separate semantics and reflow for narrow/large text.
class AppearanceControlRow extends StatelessWidget {
  const AppearanceControlRow({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.tone,
    required this.control,
    this.width = 174,
    this.onLabelTap,
    super.key,
  });
  final String title, subtitle;
  final AppGlyph glyph;
  final AppIconTone tone;
  final Widget control;
  final double width;
  final VoidCallback? onLabelTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 340 ||
          MediaQuery.textScalerOf(context).scale(15) > 18;
      final labels = Row(
        children: [
          SettingsIcon(glyph: glyph, tone: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 15, height: 22 / 15),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
      final labelTarget = onLabelTap == null
          ? labels
          : InkWell(
              onTap: onLabelTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: labels,
              ),
            );
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [labelTarget, const SizedBox(height: 8), control],
                )
              : Row(
                  children: [
                    Expanded(child: labelTarget),
                    const SizedBox(width: 8),
                    SizedBox(width: width, child: control),
                  ],
                ),
        ),
      );
    },
  );
}

class AppearanceGroup extends StatelessWidget {
  const AppearanceGroup({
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
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 20),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              height: 19 / 13,
              letterSpacing: .4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      AppSurface.frosted(child: Column(children: children)),
    ],
  );
}

/// Shared O19/O20 shell. The whole sheet scrolls when space is constrained.
class AppearanceSheetFrame extends StatelessWidget {
  const AppearanceSheetFrame({
    required this.title,
    required this.children,
    required this.footer,
    this.busy = false,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final Widget footer;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    return PopScope(
      canPop: !busy,
      child: AppFrostedModalSurface(
        sheet: true,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 24,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 24,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.close,
                        onPressed: busy ? null : () => Navigator.pop(context),
                        padding: const EdgeInsets.all(6),
                        icon: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: light
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xADFFFFFF),
                                      Color(0x61F8FAFD),
                                    ],
                                    begin: Alignment(-.57, -.82),
                                    end: Alignment(.57, .82),
                                  )
                                : null,
                            border: Border.all(
                              color: light
                                  ? const Color(0xE6FFFFFF)
                                  : colors.outlineVariant,
                              width: .75,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x17232D41),
                                offset: Offset(0, 2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: AppGlyphIcon(
                            AppGlyph.close,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.paddingOf(context).bottom < 12
                      ? 12
                      : MediaQuery.paddingOf(context).bottom,
                ),
                child: SizedBox(width: double.infinity, child: footer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppearanceChoice extends StatelessWidget {
  const AppearanceChoice({
    required this.label,
    required this.selected,
    this.onTap,
    this.unavailable = false,
    super.key,
  });
  final String label;
  final bool selected, unavailable;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: .1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        height: 19 / 13,
                        color: unavailable
                            ? colors.onSurfaceVariant
                            : selected
                            ? colors.primary
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  if (unavailable) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        context.l10n.appearanceLanguageUnavailable,
                        style: TextStyle(
                          fontSize: 11,
                          height: 16 / 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  if (selected) ...[
                    const SizedBox(width: 8),
                    ExcludeSemantics(
                      child: AppGlyphIcon(
                        AppGlyph.check,
                        size: 17,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

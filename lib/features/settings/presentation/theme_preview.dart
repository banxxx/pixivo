import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_layout.dart';
import '../../../shared/widgets/app_surface.dart';

/// A decorative illustration of the two themes; selection stays in the control.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        AppLayout.of(context).panelInset,
        8,
        AppLayout.of(context).panelInset,
        0,
      ),
      child: AppSurface.frosted(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.themePreviewLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _PreviewTile(
                      dark: false,
                      label: context.l10n.lightAppearance,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PreviewTile(
                      dark: true,
                      label: context.l10n.darkAppearance,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({required this.dark, required this.label});
  final bool dark;
  final String label;
  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final ink = dark ? const Color(0xFFE6EAF0) : const Color(0xFF17181A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF17181A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ink.withValues(alpha: .04)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall!
                      .copyWith(color: ink),
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 4),
          FractionallySizedBox(
            widthFactor: .5,
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: ink.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 8,
            width: 54,
            decoration: BoxDecoration(
              color: dark ? accent : accent.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

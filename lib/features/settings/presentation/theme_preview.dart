import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_layout.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_surface_shadow.dart';

/// A decorative illustration of the two themes; selection stays in the control.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        AppLayout.of(context).panelInset,
        0,
        AppLayout.of(context).panelInset,
        0,
      ),
      child: AppSurface.frosted(
        key: const ValueKey('appearance-preview'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 16,
                child: Text(
                  context.l10n.themePreviewLabel,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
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
      key: ValueKey(
        dark ? 'appearance-preview-dark' : 'appearance-preview-light',
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF17181A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      foregroundDecoration: dark
          ? null
          : AppSurfaceShadow(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppSurfaces.darkRaisedShadow
                  : const Color(0x0C29313D),
              dy: 2,
              blur: 6,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 14,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(fontSize: 10, height: 14 / 10, color: ink),
                  ),
                ),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF555A63) : const Color(0xFFE4E6EA),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 64,
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF3C4048) : const Color(0xFFEDF0F5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 10,
            width: 54,
            decoration: BoxDecoration(
              color: dark ? accent : const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

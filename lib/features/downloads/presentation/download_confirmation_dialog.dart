import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'download_management_components.dart';

/// Content may grow for real titles, large text and keyboard/small viewports.
class DownloadConfirmationDialog extends StatelessWidget {
  const DownloadConfirmationDialog({
    required this.title,
    required this.message,
    required this.icon,
    required this.actions,
    this.note,
    this.summary,
    this.danger = false,
    this.minHeight = 290,
    super.key,
  });
  final String title, message;
  final String? note, summary;
  final AppGlyph icon;
  final bool danger;
  final double minHeight;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = danger ? downloadDangerColor(context) : colors.primary;
    final large =
        MediaQuery.textScalerOf(context).scale(11) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: AppFrostedModalSurface(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: .08),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppGlyphIcon(icon, size: 24, color: tint),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: downloadText(context, 20, weight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: downloadText(context, 11, secondary: true),
                    ),
                    if (summary != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        summary!,
                        textAlign: TextAlign.center,
                        style: downloadText(context, 9, secondary: true),
                      ),
                    ],
                    if (note != null) ...[
                      const SizedBox(height: 10),
                      DownloadInsetPanel(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            note!,
                            textAlign: TextAlign.center,
                            style: downloadText(context, 9, secondary: true),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (large)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < actions.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            actions[i],
                          ],
                        ],
                      )
                    else
                      Row(
                        children: [
                          for (var i = 0; i < actions.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(child: actions[i]),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DownloadDialogAction extends StatelessWidget {
  const DownloadDialogAction({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary, danger;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: primary
            ? (danger ? downloadDangerColor(context) : colors.primary)
            : colors.surfaceContainerLow,
        foregroundColor: primary ? colors.onPrimary : colors.onSurface,
        textStyle: downloadText(context, 11),
      ).withoutPressOverlay(),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

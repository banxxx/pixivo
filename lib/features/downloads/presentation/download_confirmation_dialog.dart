import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'download_style.dart';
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
    this.missing = false,
    this.danger = false,
    this.minHeight = 290,
    super.key,
  });
  final String title, message;
  final String? note, summary;
  final AppGlyph icon;
  final bool danger, missing;
  final double minHeight;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = AppActionColors.of(context);
    final tint = danger ? DownloadStyle.warning(context) : palette.onSoft;
    final large =
        MediaQuery.textScalerOf(context).scale(11) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    // Match the screen center even when the cutout and gesture insets differ.
    // Dialog routes already wrapped in SafeArea report zero remaining padding.
    final insets = MediaQuery.paddingOf(context);
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: 20 + math.max(insets.left, insets.right),
        vertical: 24 + math.max(insets.top, insets.bottom),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: ArtworkActionTheme(
          child: AppFrostedModalSurface(
            elevatedFrost: true,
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
                          color: danger
                              ? DownloadStyle.warningSurface(context)
                              : palette.soft,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: missing
                              ? DownloadSymbolIcon(
                                  DownloadSymbol.missing,
                                  size: 22,
                                  color: tint,
                                )
                              : AppGlyphIcon(icon, size: 22, color: tint),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: downloadText(context, 20),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: downloadText(context, 11, secondary: true),
                      ),
                      if (summary != null) ...[
                        const SizedBox(height: 10),
                        DownloadInsetPanel(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Text(
                              summary!,
                              textAlign: TextAlign.center,
                              style: downloadText(context, 9, secondary: true),
                            ),
                          ),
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
    final palette = AppActionColors.of(context);
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: primary
            ? (danger ? DownloadStyle.danger(context) : palette.fill)
            : DownloadStyle.panel(context),
        foregroundColor: primary
            ? (danger ? Colors.white : palette.onFill)
            : colors.onSurface,
        textStyle: downloadText(context, 11),
      ).withoutPressOverlay(),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

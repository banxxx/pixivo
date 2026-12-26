import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../theme/app_press.dart';
import 'app_button.dart';
import 'app_frosted_modal_surface.dart';
import 'app_glyph.dart';
import 'app_sheet_close_button.dart';

/// A filter draft owns its state. This surface only manages placement and insets.
class AppFilterSheet extends StatelessWidget {
  const AppFilterSheet({
    required this.id,
    required this.title,
    required this.contentHeight,
    required this.onReset,
    required this.onApply,
    required this.applyLabel,
    required this.child,
    this.sheetKey,
    this.applyIcon,
    this.titleWeight = FontWeight.w600,
    this.applyLabelStyle,
    this.closeSurface,
    this.elevatedFrost = false,
    this.emphasizeCancel = false,
    super.key,
  });

  final String id, title;
  final Key? sheetKey;

  /// Preferred height excluding the device's bottom safe area.
  final double contentHeight;
  final VoidCallback onReset;
  final VoidCallback? onApply;
  final String applyLabel;
  final AppGlyph? applyIcon;
  final FontWeight titleWeight;
  final TextStyle? applyLabelStyle;
  final Color? closeSurface;
  final bool elevatedFrost;
  final Widget child;
  final bool emphasizeCancel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.paddingOf(context);
    final scale = MediaQuery.textScalerOf(context);
    final available =
        MediaQuery.sizeOf(context).height - padding.vertical - keyboard;
    final height = math.min(contentHeight, math.max(0.0, available));
    void close() {
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    }

    final header = Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 24,
              height: 35 / 24,
              fontWeight: titleWeight,
            ),
          ),
        ),
        TextButton(
          key: ValueKey('$id-reset'),
          onPressed: onReset,
          style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(end: 5),
            minimumSize: const Size(48, 48),
            foregroundColor: colors.onSurfaceVariant,
            textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(
              fontSize: 12,
              height: 17 / 12,
              fontWeight: FontWeight.w400,
            ),
          ).withoutPressOverlay(),
          child: Text(l.latestReset),
        ),
        AppSheetCloseButton(
          surface: closeSurface,
          elevatedFrost: elevatedFrost,
          buttonKey: ValueKey('$id-close'),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: close,
        ),
      ],
    );
    final actions = Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: TextButton(
              key: ValueKey('$id-cancel'),
              onPressed: close,
              style: emphasizeCancel
                  ? appSheetStrongSecondaryStyle(context)
                  : appSheetButtonStyle(context, secondary: true),
              child: Text(l.cancel),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: ValueKey('$id-apply'),
              style: appSheetButtonStyle(context),
              onPressed: onApply,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (applyIcon case final icon?) ...[
                    AppGlyphIcon(icon, size: 14),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      applyLabel,
                      textAlign: TextAlign.center,
                      style: applyLabelStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    // Reserve one field and the action row first. For an unusually tall
    // keyboard, allow the entire form to scroll instead of clipping either.
    final scrollActions = height < 48 + math.max(52, scale.scale(17) + 24);
    final scrollHeader = scrollActions || height < 128 + scale.scale(35) * 2;
    return AppFrostedModalSurface(
      sheet: true,
      elevatedFrost: elevatedFrost,
      child: SizedBox(
        key: sheetKey ?? ValueKey('$id-sheet'),
        height: height + padding.bottom + keyboard,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, keyboard + padding.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (keyboard == 0 && !scrollHeader)
                SizedBox(
                  height: 22,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              if (!scrollHeader) header,
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey('$id-body'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (scrollHeader) header,
                      const SizedBox(height: 12),
                      child,
                      if (scrollActions) actions,
                    ],
                  ),
                ),
              ),
              if (!scrollActions) actions,
            ],
          ),
        ),
      ),
    );
  }
}

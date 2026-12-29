import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';

class HistoryConfirmation extends StatelessWidget {
  const HistoryConfirmation({
    required this.browsing,
    this.fromSettings = false,
    super.key,
  });
  final bool fromSettings;
  final bool browsing;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final danger = CollectionStyle.danger(context);
    final safe = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: math.max(safe.left, safe.right),
        vertical: math.max(safe.top, safe.bottom),
      ),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        constraints: const BoxConstraints(maxWidth: 340),
        child: AppFrostedModalSurface(
          elevatedFrost: true,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 320),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 42,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: CollectionStyle.warningSurface(context),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: AppGlyphIcon(
                        fromSettings ? AppGlyph.trash : AppGlyph.trashOutline,
                        size: 23,
                        color: CollectionStyle.warning(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      namesRoute: true,
                      header: true,
                      child: Text(
                        browsing
                            ? strings.privacyClearBrowsingTitle
                            : strings.privacyClearSearchTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 29 / 20,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      browsing
                          ? strings.privacyClearBrowsingBody
                          : strings.privacyClearSearchBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 21 / 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Builder(
                      builder: (context) {
                        Widget button(bool confirm) => FilledButton(
                          key: confirm
                              ? const ValueKey('history-confirm-action')
                              : null,
                          onPressed: () => Navigator.pop(context, confirm),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            backgroundColor: confirm
                                ? danger
                                : CollectionStyle.panel(context),
                            foregroundColor: confirm
                                ? Colors.white
                                : colors.onSurface,
                            textStyle: const TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ).withoutPressOverlay(),
                          child: Text(confirm ? strings.clear : strings.cancel),
                        );
                        return MediaQuery.textScalerOf(context).scale(14) > 21
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  button(false),
                                  const SizedBox(height: 12),
                                  button(true),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(child: button(false)),
                                  const SizedBox(width: 12),
                                  Expanded(child: button(true)),
                                ],
                              );
                      },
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

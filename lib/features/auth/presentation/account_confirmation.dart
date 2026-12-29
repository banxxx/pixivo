import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'account_components.dart';

class AccountConfirmation extends StatefulWidget {
  const AccountConfirmation({required this.clearAll, super.key});
  final bool clearAll;

  @override
  State<AccountConfirmation> createState() => _ConfirmationState();
}

class _ConfirmationState extends State<AccountConfirmation> {
  bool _clearImages = false;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final clear = widget.clearAll;
    final title = clear
        ? strings.accountClearTitle
        : strings.accountLogoutTitle;
    final body = clear
        ? strings.accountClearDescription
        : strings.accountLogoutDescription;
    final safe = MediaQuery.viewPaddingOf(context);
    return Padding(
      // Keep the dialog centered on the screen with unequal system bars,
      // while leaving room for either inset when the content needs to scroll.
      padding: EdgeInsets.symmetric(
        horizontal: math.max(safe.left, safe.right),
        vertical: math.max(safe.top, safe.bottom),
      ),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        constraints: const BoxConstraints(maxWidth: 340),
        child: AccountModalSurface(
          elevatedFrost: true,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: clear ? 320 : 300),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: clear ? 20 : 24,
                  vertical: clear ? 22 : 24,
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
                        color: colors.brightness == Brightness.light
                            ? const Color(0xFFFDECEC)
                            : colors.errorContainer,
                        borderRadius: BorderRadius.circular(clear ? 14 : 16),
                      ),
                      child: AppGlyphIcon(
                        clear ? AppGlyph.trashOutline : AppGlyph.logout,
                        size: clear ? 22 : 23,
                        color: accountDanger(context),
                      ),
                    ),
                    SizedBox(height: clear ? 12 : 16),
                    Semantics(
                      namesRoute: true,
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          height: 29 / 20,
                          fontWeight: clear ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: clear ? 12 : 16),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (clear) ...[
                      InkWell(
                        onTap: () =>
                            setState(() => _clearImages = !_clearImages),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                key: const ValueKey('account-clear-images'),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                activeColor: AppActionColors.of(context).fill,
                                checkColor: AppActionColors.of(context).onFill,
                                value: _clearImages,
                                onChanged: (value) => setState(
                                  () => _clearImages = value ?? false,
                                ),
                                semanticLabel: strings.accountClearImages,
                              ),
                              Flexible(
                                child: Text(
                                  strings.accountClearImages,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 17 / 12,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final compact =
                            MediaQuery.textScalerOf(context).scale(14) > 21;
                        Widget button({required bool confirm}) => FilledButton(
                          key: confirm
                              ? const ValueKey('account-confirm-action')
                              : null,
                          onPressed: () => Navigator.pop(
                            context,
                            confirm
                                ? AccountConfirmationResult(
                                    clearImages: _clearImages,
                                  )
                                : null,
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            backgroundColor: confirm
                                ? (colors.brightness == Brightness.dark
                                      ? const Color(0xFFBD3042)
                                      : accountDanger(context))
                                : colors.brightness == Brightness.light
                                ? clear
                                      ? const Color(0xCCFFFFFF)
                                      : const Color(0xFFF1F3F6)
                                : colors.surfaceContainerHighest,
                            foregroundColor: confirm
                                ? Colors.white
                                : colors.onSurface,
                            textStyle: TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: clear
                                  ? FontWeight.w400
                                  : confirm
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ).withoutPressOverlay(),
                          child: Text(
                            confirm
                                ? clear
                                      ? strings.accountClearConfirm
                                      : strings.accountPageChild3
                                : strings.cancel,
                          ),
                        );
                        return compact
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  button(confirm: false),
                                  const SizedBox(height: 12),
                                  button(confirm: true),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(child: button(confirm: false)),
                                  SizedBox(width: clear ? 10 : 12),
                                  Expanded(child: button(confirm: true)),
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

final class AccountConfirmationResult {
  const AccountConfirmationResult({required this.clearImages});
  final bool clearImages;
}

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../domain/comment.dart';
import 'comment_sheet.dart';

class NovelCommentConfirmation extends StatelessWidget {
  const NovelCommentConfirmation({
    required this.query,
    required this.keyPrefix,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onConfirm,
    this.icon,
    this.saving = false,
    this.failed = false,
    super.key,
  });
  final CommentQuery query;
  final String title, message, confirmLabel, keyPrefix;
  final Widget? icon;
  final bool saving, failed;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final danger = colors.brightness == Brightness.light
        ? const Color(0xFFFF4D4F)
        : colors.error;
    final dangerSurface = colors.brightness == Brightness.light
        ? const Color(0xFFFDECEC)
        : colors.errorContainer;
    final buttonStyle = commentButtonStyle(context).copyWith(
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Noto Sans SC',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return CommentScopeGuard(
      query: query,
      child: PopScope(
        canPop: !saving,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          constraints: const BoxConstraints(maxWidth: 340),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 25,
            vertical: 24,
          ),
          child: AppFrostedModalSurface(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                key: ValueKey('$keyPrefix-dialog'),
                constraints: const BoxConstraints(minHeight: 300),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        key: ValueKey('$keyPrefix-icon'),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: dangerSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child:
                              icon ??
                              Icon(
                                Icons.warning_amber_rounded,
                                size: 23,
                                color: danger,
                              ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        key: ValueKey('$keyPrefix-title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          message,
                          key: ValueKey('$keyPrefix-body'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 21 / 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (failed) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l.commentRuleFailed,
                            key: ValueKey('$keyPrefix-error'),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: colors.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final cancel = TextButton(
                            key: ValueKey('$keyPrefix-cancel'),
                            onPressed: saving
                                ? null
                                : () => Navigator.pop(context, false),
                            style: buttonStyle.copyWith(
                              backgroundColor: WidgetStatePropertyAll(
                                colors.brightness == Brightness.light
                                    ? const Color(0xfff6f7f9)
                                    : colors.surfaceContainerLow,
                              ),
                              foregroundColor: WidgetStatePropertyAll(
                                colors.onSurface,
                              ),
                            ),
                            child: Text(l.cancel),
                          );
                          final confirm = FilledButton(
                            key: ValueKey('$keyPrefix-confirm'),
                            onPressed: onConfirm,
                            style: buttonStyle.copyWith(
                              backgroundColor: WidgetStatePropertyAll(danger),
                            ),
                            child: Text(confirmLabel),
                          );
                          if ((bounds.maxWidth - 12) / 2 <
                              16 +
                                  MediaQuery.textScalerOf(context).scale(14) *
                                      confirmLabel.runes.length) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                cancel,
                                const SizedBox(height: 12),
                                confirm,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: cancel),
                              const SizedBox(width: 12),
                              Expanded(child: confirm),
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
      ),
    );
  }
}

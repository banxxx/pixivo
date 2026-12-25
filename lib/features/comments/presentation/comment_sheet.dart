import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/comment_providers.dart';
import '../application/comment_view_providers.dart';
import '../domain/comment.dart';

/// Sheets and their pending actions belong to the account and repositories
/// that opened them, even if the underlying page gets replaced.
class CommentScopeGuard extends ConsumerWidget {
  const CommentScopeGuard({required this.child, this.query, super.key});
  final Widget child;
  final CommentQuery? query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
    }

    ref.listen(artworkAccountScopeProvider, (_, _) => close());
    ref.listen(currentUserIdProvider, (_, _) => close());
    ref.listen(commentRepositoryProvider, (_, _) => close());
    ref.listen(commentActionsProvider, (_, _) => close());
    ref.listen(contentControlsRepositoryProvider, (_, _) => close());
    if (query != null) {
      ref.listen(commentActionScopeProvider(query!.root), (_, _) => close());
      if (!ref.watch(commentWriteAccessProvider(query!))) {
        close();
        return const SizedBox.shrink();
      }
    }
    return child;
  }
}

class CommentSheet extends StatelessWidget {
  const CommentSheet({
    required this.child,
    required this.sheetKey,
    this.footer,
    this.query,
    super.key,
  });
  final Widget child;
  final Widget? footer;
  final String sheetKey;
  final CommentQuery? query;
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottom = keyboard > 0
        ? 14.0
        : math.max(14.0, MediaQuery.viewPaddingOf(context).bottom);
    return CommentScopeGuard(
      query: query,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: AppFrostedModalSurface(
          key: ValueKey(sheetKey),
          sheet: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 22,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      child,
                      if (footer != null)
                        Padding(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, bottom),
                          child: footer,
                        )
                      else
                        SizedBox(height: bottom),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommentSheetHeader extends StatelessWidget {
  const CommentSheetHeader({
    required this.title,
    required this.onClose,
    this.subtitle,
    this.trailing,
    super.key,
  });
  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: subtitle == null ? 48 : 56),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  height: 35 / 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
        AppSheetCloseButton(tooltip: context.l10n.close, onPressed: onClose),
      ],
    ),
  );
}

class CommentSheetFooter extends StatelessWidget {
  const CommentSheetFooter({
    required this.label,
    required this.onSubmit,
    required this.onCancel,
    this.sendIcon = false,
    this.submitKey,
    this.cancelKey,
    this.cancelLabel,
    super.key,
  });
  final String label;
  final VoidCallback? onSubmit;
  final VoidCallback? onCancel;
  final bool sendIcon;
  final Key? submitKey;
  final Key? cancelKey;
  final String? cancelLabel;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width:
            cancelLabel != null &&
                MediaQuery.textScalerOf(context).scale(12) > 18
            ? 120
            : 92,
        child: TextButton(
          key: cancelKey,
          onPressed: onCancel,
          style: commentButtonStyle(context, secondary: true),
          child: Text(
            cancelLabel ?? context.l10n.cancel,
            textAlign: TextAlign.center,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: FilledButton(
          key: submitKey,
          onPressed: onSubmit,
          style: commentButtonStyle(context),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (sendIcon) ...[
                const Icon(Icons.send_outlined, size: 14),
                const SizedBox(width: 6),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    ],
  );
}

ButtonStyle commentButtonStyle(
  BuildContext context, {
  bool secondary = false,
}) => TextButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  textStyle: TextStyle(
    fontWeight: secondary ? FontWeight.w400 : FontWeight.w600,
    fontFamily: 'Noto Sans SC',
    fontSize: 12,
    height: 17 / 12,
  ),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  backgroundColor: secondary
      ? Theme.of(context).colorScheme.surfaceContainerLow
      : null,
  foregroundColor: secondary
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : Theme.of(context).colorScheme.onPrimary,
  disabledBackgroundColor: secondary
      ? null
      : Theme.of(context).colorScheme.primary.withValues(alpha: .55),
  disabledForegroundColor: secondary
      ? null
      : Theme.of(context).colorScheme.onPrimary.withValues(alpha: .65),
).withoutPressOverlay();

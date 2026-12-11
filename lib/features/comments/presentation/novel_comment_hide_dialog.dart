import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../application/comment_view_providers.dart';
import '../domain/comment.dart';
import 'comment_sheet.dart';

/// A local author rule is saved only after explicit confirmation. A failed
/// write leaves the same confirmation open and the existing comments visible.
class NovelCommentHideDialog extends ConsumerStatefulWidget {
  const NovelCommentHideDialog({
    required this.query,
    required this.rule,
    super.key,
  });
  final CommentQuery query;
  final HiddenContentRule rule;
  @override
  ConsumerState<NovelCommentHideDialog> createState() =>
      _NovelCommentHideDialogState();
}

class _NovelCommentHideDialogState
    extends ConsumerState<NovelCommentHideDialog> {
  late final Object _owner;
  bool _saving = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _owner = ref.read(commentActionScopeProvider(widget.query.root));
  }

  bool get _current =>
      mounted &&
      _owner == ref.read(commentActionScopeProvider(widget.query.root)) &&
      ref.read(commentWriteAccessProvider(widget.query));

  Future<void> _save() async {
    if (_saving || !_current) return;
    final state = ref.read(contentControlsProvider);
    if (state.isRestoring || state.restoreFailed || state.isSaving) return;
    if (state.value.rules.contains(widget.rule)) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    final saved = await ref
        .read(contentControlsProvider.notifier)
        .addRule(widget.rule);
    if (!mounted || !_current) return;
    if (saved) {
      final route = ModalRoute.of(context);
      if (route?.isActive == true) Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final danger = colors.brightness == Brightness.light
        ? const Color(0xFFFF4D4F)
        : colors.error;
    final dangerSurface = colors.brightness == Brightness.light
        ? const Color(0xFFFDECEC)
        : colors.errorContainer;
    final controls = ref.watch(contentControlsProvider);
    final enabled =
        !_saving &&
        !controls.isSaving &&
        !controls.isRestoring &&
        !controls.restoreFailed;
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
      query: widget.query,
      child: PopScope(
        canPop: !_saving,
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
                key: const ValueKey('nc-hide-dialog'),
                constraints: const BoxConstraints(minHeight: 300),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        key: const ValueKey('nc-hide-icon'),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: dangerSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 23,
                          color: danger,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.naHideTitle(
                          widget.rule.label.isEmpty
                              ? l.commentsPageBuild
                              : widget.rule.label,
                        ),
                        key: const ValueKey('nc-hide-title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.naHideBody,
                        key: const ValueKey('nc-hide-body'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (_failed) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            l.commentRuleFailed,
                            key: const ValueKey('nc-hide-error'),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: colors.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              key: const ValueKey('nc-hide-cancel'),
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.pop(context, false),
                              style: buttonStyle.copyWith(
                                backgroundColor: WidgetStatePropertyAll(
                                  colors.surfaceContainerLow,
                                ),
                                foregroundColor: WidgetStatePropertyAll(
                                  colors.onSurface,
                                ),
                              ),
                              child: Text(l.cancel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              key: const ValueKey('nc-hide-confirm'),
                              onPressed: enabled ? _save : null,
                              style: buttonStyle.copyWith(
                                backgroundColor: WidgetStatePropertyAll(danger),
                              ),
                              child: Text(
                                _saving ? l.naSaving : l.naHideConfirm,
                              ),
                            ),
                          ),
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

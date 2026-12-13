import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../application/comment_view_providers.dart';
import '../domain/comment.dart';
import 'novel_comment_confirmation.dart';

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
    final l = context.l10n;
    final controls = ref.watch(contentControlsProvider);
    final enabled =
        !_saving &&
        !controls.isSaving &&
        !controls.isRestoring &&
        !controls.restoreFailed;
    return NovelCommentConfirmation(
      query: widget.query,
      keyPrefix: 'nc-hide',
      title: l.naHideTitle(
        widget.rule.label.isEmpty ? l.commentsPageBuild : widget.rule.label,
      ),
      message: l.naHideBody,
      saving: _saving,
      failed: _failed,
      confirmLabel: _saving ? l.naSaving : l.naHideConfirm,
      onConfirm: enabled ? _save : null,
    );
  }
}

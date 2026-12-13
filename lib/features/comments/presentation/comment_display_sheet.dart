import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_switch.dart';
import '../domain/comment_display.dart';
import '../domain/comment.dart';
import 'comment_sheet.dart';

class CommentDisplaySheet extends StatefulWidget {
  const CommentDisplaySheet({
    required this.initial,
    this.query,
    this.demo = false,
    super.key,
  });
  final CommentDisplay initial;
  final bool demo;
  final CommentQuery? query;
  @override
  State<CommentDisplaySheet> createState() => _CommentDisplaySheetState();
}

class _CommentDisplaySheetState extends State<CommentDisplaySheet> {
  late CommentDisplay _draft = widget.initial;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget row(
      String key,
      String title,
      String hint,
      bool value,
      ValueChanged<bool>? change,
    ) => Container(
      key: ValueKey(key),
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, height: 19 / 13),
                ),
                const SizedBox(height: 3),
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AppSwitch(value: value, onChanged: change, semanticLabel: title),
        ],
      ),
    );
    return CommentSheet(
      query: widget.query,
      sheetKey: 'comment-display-sheet',
      footer: CommentSheetFooter(
        label: l.commentDisplayApply,
        onSubmit: () => Navigator.pop(context, _draft),
        onCancel: () => Navigator.pop(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CommentSheetHeader(
            title: l.commentDisplayTitle,
            onClose: () => Navigator.pop(context),
            trailing: TextButton(
              onPressed: () => setState(() => _draft = const CommentDisplay()),
              child: Text(
                l.commentDisplayReset,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                row(
                  'comment-only-replies',
                  l.commentOnlyReplies,
                  l.commentOnlyRepliesHint,
                  _draft.onlyReplies,
                  (v) =>
                      setState(() => _draft = _draft.copyWith(onlyReplies: v)),
                ),
                const SizedBox(height: 8),
                row(
                  'comment-expand-replies',
                  l.commentExpandReplies,
                  l.commentExpandRepliesHint,
                  _draft.expandReplies,
                  (v) => setState(
                    () => _draft = _draft.copyWith(expandReplies: v),
                  ),
                ),
                const SizedBox(height: 8),
                row(
                  'comment-auto-translate',
                  l.commentTranslate,
                  widget.demo
                      ? l.ncDemoManualOnly
                      : l.commentTranslateUnavailable,
                  false,
                  null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

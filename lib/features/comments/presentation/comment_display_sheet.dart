import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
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
    final theme = commentSheetTheme(context);
    final dark = theme.brightness == Brightness.dark;
    final colors = theme.colorScheme;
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
                  style: TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    color: colors.onSurface,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hint,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          AppSwitch(
            value: value,
            onChanged: change,
            semanticLabel: title,
            trackPadding: const EdgeInsetsDirectional.only(
              start: 4,
              top: 2,
              bottom: 2,
            ),
            inactiveBorder: dark ? AppColors.commentDarkTextMuted : null,
          ),
        ],
      ),
    );
    return Theme(
      data: theme,
      child: CommentSheet(
        minBottomPadding: 34,
        query: widget.query,
        sheetKey: 'comment-display-sheet',
        footer: CommentSheetFooter(
          labelStyle: const TextStyle(
            fontSize: 13,
            height: 19 / 13,
            fontWeight: FontWeight(425),
          ),
          label: l.commentDisplayApply,
          onSubmit: () => Navigator.pop(context, _draft),
          onCancel: () => Navigator.pop(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommentSheetHeader(
              title: l.commentDisplayTitle,
              titleStyle: TextStyle(
                fontWeight: const FontWeight(425),
                color: colors.onSurface,
              ),
              onClose: () => Navigator.pop(context),
              trailing: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurfaceVariant,
                  textStyle: const TextStyle(
                    fontFamily: 'Noto Sans SC',
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                onPressed: () =>
                    setState(() => _draft = widget.initial.defaults),
                child: Text(
                  l.commentDisplayReset,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  row(
                    'comment-only-replies',
                    l.commentOnlyReplies,
                    l.commentOnlyRepliesHint,
                    _draft.onlyReplies,
                    (v) => setState(
                      () => _draft = _draft.copyWith(onlyReplies: v),
                    ),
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
                    _draft.autoTranslate != null
                        ? l.commentTranslateLocal
                        : widget.demo
                        ? l.ncDemoManualOnly
                        : l.commentTranslateUnavailable,
                    _draft.autoTranslate ?? false,
                    _draft.autoTranslate == null
                        ? null
                        : (v) => setState(
                            () => _draft = _draft.copyWith(autoTranslate: v),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import 'demo_inline_picker.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../novels/application/novel_providers.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';
import 'comment_labels.dart';
import 'comment_sheet.dart';
import 'demo_comment_recovery.dart';
import 'novel_comment_expressions.dart';

/// One route owns the editor, picker and discard confirmation. The native
/// keyboard is dismissed before showing confirmation; no stacked scrim.
class NovelCommentComposer extends ConsumerStatefulWidget {
  const NovelCommentComposer({
    required this.query,
    this.replyName,
    this.autofocus = false,
    super.key,
  });
  final CommentQuery query;
  final String? replyName;
  final bool autofocus;
  @override
  ConsumerState<NovelCommentComposer> createState() =>
      _NovelCommentComposerState();
}

class _NovelCommentComposerState extends ConsumerState<NovelCommentComposer> {
  late CommentQuery _query;
  late final TextEditingController _text;
  final _focus = FocusNode();
  bool _picker = false, _stamps = false, _discard = false, _unknown = false;
  bool _closed = false;
  bool _accessClosing = false;
  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _text = TextEditingController(
      text: ref.read(commentSubmissionProvider(_query).notifier).textDraft,
    );
    _stamps = ref.read(commentSubmissionProvider(_query)).draft.stampId != null;
    _picker = _stamps;
    _focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _exit([bool sent = false]) {
    if (_closed) return;
    _closed = true;
    _focus.unfocus();
    final route = ModalRoute.of(context);
    if (route?.isActive != true) return;
    final navigator = Navigator.of(context);
    if (route!.isCurrent) {
      navigator.pop(sent);
    } else {
      navigator.removeRoute(route);
    }
  }

  void _requestClose() {
    _focus.unfocus();
    final s = ref.read(commentSubmissionProvider(_query));
    if (!s.canEdit || (_text.text.trim().isEmpty && !s.draft.isValid)) {
      _exit();
    } else {
      setState(() => _discard = true);
    }
  }

  void _lostAccess() {
    if (_accessClosing) return;
    _accessClosing = true;
    _focus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _exit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final p = commentSubmissionProvider(_query);
    final s = ref.watch(p), controller = ref.read(p.notifier);
    final allowed = ref.watch(commentWriteAccessProvider(_query));
    if (!allowed) _lostAccess();
    ref.listen(commentWriteAccessProvider(_query), (_, next) {
      if (!next) _lostAccess();
    });
    ref.listen(novelRepositoryProvider, (_, _) => _lostAccess());
    ref.listen(p, (before, next) {
      if (next.phase == CommentSubmissionPhase.sent &&
          before?.phase != CommentSubmissionPhase.sent) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _exit(true);
        });
      }
    });
    final reply = _query.parentId != null;
    final canEdit = s.canEdit && allowed;
    final inline = _picker && !_stamps && ref.watch(demoInteractionsProvider);
    Widget content;
    if (_discard) {
      content = Center(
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
                key: const ValueKey('nc-discard-dialog'),
                constraints: const BoxConstraints(minHeight: 300),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: colors.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.ncDiscardTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, height: 1.45),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.ncDiscardBody,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              key: const ValueKey('nc-keep-editing'),
                              style: commentButtonStyle(
                                context,
                                secondary: true,
                              ),
                              onPressed: () => setState(() => _discard = false),
                              child: Text(l.cancel),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              key: const ValueKey('nc-discard-confirm'),
                              style: commentButtonStyle(context).copyWith(
                                backgroundColor: WidgetStatePropertyAll(
                                  colors.error,
                                ),
                              ),
                              onPressed: canEdit
                                  ? () {
                                      controller.discardDraft();
                                      _exit();
                                    }
                                  : null,
                              child: Text(l.ncDiscard),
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
      );
    } else {
      content = Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          bottom: false,
          child: CommentSheet(
            sheetKey: 'nc-composer',
            query: _query,
            footer: CommentSheetFooter(
              submitKey: const ValueKey('comment-submit'),
              sendIcon: true,
              label: s.isBusy
                  ? l.ncSending
                  : s.phase == CommentSubmissionPhase.failed
                  ? l.ncRetrySend
                  : _stamps || s.draft.stampId != null
                  ? l.ncSendStamp
                  : reply
                  ? l.commentsPageChild15
                  : l.commentsPageChild14,
              cancelKey: _picker ? const ValueKey('nc-return-input') : null,
              cancelLabel: _picker ? l.ncReturnInput : null,
              onCancel: !_picker
                  ? _requestClose
                  : !canEdit
                  ? null
                  : () {
                      controller.useTextDraft();
                      setState(() => _picker = _stamps = false);
                      _focus.requestFocus();
                    },
              onSubmit:
                  canEdit &&
                      s.draft.isValid &&
                      (!_stamps || s.draft.stampId != null)
                  ? () {
                      controller.submit();
                    }
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CommentSheetHeader(
                  trailing: DemoCommentRecovery(query: _query, text: _text),
                  title: _picker
                      ? l.ncSelectExpression
                      : reply
                      ? l.commentReplyTitle
                      : l.commentNewTitle,
                  subtitle: _picker ? l.ncExpressionHint : l.commentPublicHint,
                  onClose: _requestClose,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (reply)
                        Padding(
                          padding: EdgeInsets.zero,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              key: const ValueKey('comment-reply-target'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: colors.primaryContainer,
                                textStyle: const TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'Noto Sans SC',
                                ),
                              ),
                              onPressed: !canEdit
                                  ? null
                                  : () {
                                      _focus.unfocus();
                                      setState(() {
                                        _query = _query.root;
                                        _text.text = ref
                                            .read(
                                              commentSubmissionProvider(_query)
                                                  .notifier,
                                            )
                                            .textDraft;
                                        _stamps =
                                            ref
                                                .read(
                                                  commentSubmissionProvider(
                                                    _query,
                                                  ),
                                                )
                                                .draft
                                                .stampId !=
                                            null;
                                        _picker = _stamps;
                                        _unknown = false;
                                      });
                                    },
                              icon: const Icon(Icons.close, size: 13),
                              label: Text(
                                l.commentReplyTarget(
                                  widget.replyName ?? l.commentsPageBuild,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_picker && _stamps)
                        NovelCommentStampPreview(
                          query: _query,
                          hasText: _text.text.isNotEmpty,
                        )
                      else
                        Container(
                          key: const ValueKey('comment-input-box'),
                          constraints: const BoxConstraints(minHeight: 86),
                          decoration: BoxDecoration(
                            color:
                                Theme.of(context).brightness == Brightness.light
                                ? const Color(0xFFF4F6F8)
                                : colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: _focus.hasFocus && canEdit && !_picker
                                ? Border.all(
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.light
                                        ? const Color(0xFFD5DDE7)
                                        : colors.outlineVariant,
                                  )
                                : null,
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: inline
                                    ? const EdgeInsets.fromLTRB(12, 10, 48, 10)
                                    : const EdgeInsets.fromLTRB(12, 10, 12, 48),
                                child: Semantics(
                                  label: reply
                                      ? l.commentsPageHintText2
                                      : l.commentsPageHintText,
                                  child: TextField(
                                    key: const ValueKey('comment-input'),
                                    controller: _text,
                                    focusNode: _focus,
                                    autofocus: widget.autofocus && !_picker,
                                    readOnly: !canEdit || _picker,
                                    showCursor: canEdit && !_picker,
                                    minLines: 2,
                                    maxLines: 5,
                                    keyboardType: TextInputType.multiline,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 20 / 12,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      fillColor: Colors.transparent,
                                    ),
                                    onChanged: (v) {
                                      if (canEdit) {
                                        controller.setDraft(
                                          CommentDraft(text: v),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: SizedBox.square(
                                  dimension: 48,
                                  child: IconButton(
                                    key: const ValueKey('nc-expression-picker'),
                                    tooltip: l.ncExpressions,
                                    onPressed: !canEdit
                                        ? null
                                        : () {
                                            _focus.unfocus();
                                            _text.clearComposing();
                                            setState(() => _picker = !_picker);
                                            if (!_picker) {
                                              controller.useTextDraft();
                                              _focus.requestFocus();
                                            }
                                          },
                                    icon: Icon(
                                      Icons.emoji_emotions_outlined,
                                      size: 18,
                                      color: _picker
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_picker) ...[
                        SizedBox(height: inline ? 6 : 10),
                        NovelCommentExpressionTabs(
                          compact: inline,
                          stamps: _stamps,
                          onChanged: !canEdit
                              ? null
                              : (stamp) {
                                  if (!stamp) controller.useTextDraft();
                                  setState(() => _stamps = stamp);
                                },
                        ),
                        SizedBox(height: inline ? 6 : 10),
                        if (inline)
                          DemoInlinePicker(
                            text: _text,
                            onDraft: canEdit ? controller.setDraft : null,
                          )
                        else if (!_stamps)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              l.ncEmojiUnavailable,
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          NovelCommentStampPicker(
                            query: _query,
                            enabled: canEdit,
                          ),
                      ],
                      if (s.isBusy)
                        Semantics(
                          liveRegion: true,
                          child: Text(l.commentsPageChildren4),
                        )
                      else if (s.isUncertain) ...[
                        Text(l.commentsPageChildren2),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: controller.checkOutcome,
                              child: Text(l.commentsPageChild11),
                            ),
                            TextButton(
                              onPressed: () {
                                _focus.unfocus();
                                setState(() => _unknown = true);
                              },
                              child: Text(l.commentsPageChild12),
                            ),
                          ],
                        ),
                        if (_unknown) ...[
                          Text(l.commentsPageContent),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: () =>
                                    setState(() => _unknown = false),
                                child: Text(l.cancel),
                              ),
                              TextButton(
                                onPressed: () {
                                  controller.acknowledgeUnknownOutcome();
                                  setState(() => _unknown = false);
                                },
                                child: Text(l.commentsPageChild9),
                              ),
                            ],
                          ),
                        ],
                      ] else if (s.failure != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${l.ncFailed}\n${commentFailureLabel(s.failure)}',
                            style: TextStyle(fontSize: 11, color: colors.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return CommentScopeGuard(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _requestClose();
        },
        child: Material(
          type: MaterialType.transparency,
          child: allowed ? content : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

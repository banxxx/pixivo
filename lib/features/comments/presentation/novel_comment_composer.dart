import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import 'demo_inline_picker.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'novel_comment_confirmation.dart';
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
    final dark = colors.brightness == Brightness.dark;
    final accent = AppActionColors.of(context).onSoft;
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
      content = NovelCommentConfirmation(
        query: _query,
        keyPrefix: 'nc-discard',
        title: l.ncDiscardTitle,
        message: l.ncDiscardBody,
        confirmLabel: l.ncDiscard,
        cancelKey: const ValueKey('nc-keep-editing'),
        onCancel: () => setState(() => _discard = false),
        onConfirm: canEdit
            ? () {
                controller.discardDraft();
                _exit();
              }
            : null,
      );
    } else {
      content = Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          bottom: false,
          child: CommentSheet(
            sheetKey: 'nc-composer',
            minBottomPadding: 34,
            query: _query,
            footer: CommentSheetFooter(
              submitKey: const ValueKey('comment-submit'),
              sendIcon: true,
              labelStyle: const TextStyle(fontWeight: FontWeight.w500),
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
                  bottomOverlap: reply ? 2 : 0,
                  titleStyle: TextStyle(
                    fontWeight: const FontWeight(425),
                    color: colors.onSurface,
                  ),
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
                  padding: EdgeInsets.fromLTRB(16, reply ? 0 : 8, 16, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (reply)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            key: const ValueKey('comment-reply-target'),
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
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 28),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              backgroundColor: colors.primaryContainer,
                              foregroundColor: accent,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Noto Sans SC',
                                fontSize: 11,
                                height: 16 / 11,
                                fontWeight: FontWeight(425),
                              ),
                            ).withoutPressOverlay(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 5,
                              children: [
                                const AppGlyphIcon(
                                  AppGlyph.commentReply,
                                  size: 11,
                                ),
                                Flexible(
                                  child: Text(
                                    l.commentReplyTarget(
                                      widget.replyName ?? l.commentsPageBuild,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Tooltip(
                                  message: l.commentRemoveReply,
                                  child: const AppGlyphIcon(
                                    AppGlyph.close,
                                    size: 10,
                                  ),
                                ),
                              ],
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
                            color: dark
                                ? AppColors.commentInputDarkBackground
                                : const Color(0xFFF4F6F8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          // Keep EditableText mounted while focus or submission changes.
                          foregroundDecoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: _focus.hasFocus && canEdit && !_picker
                                ? Border.all(
                                    color: dark
                                        ? AppColors.commentInputDarkEdge
                                        : const Color(0xFFD5DDE7),
                                  )
                                : null,
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  48,
                                  10,
                                ),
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
                                    cursorColor: accent,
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
                                    icon: AppGlyphIcon(
                                      AppGlyph.commentSmile,
                                      size: 18,
                                      color: !canEdit
                                          ? colors.onSurfaceVariant.withValues(
                                              alpha: .5,
                                            )
                                          : _picker
                                          ? accent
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
                          compact: true,
                          novel: true,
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
                            novel: true,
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
                          label: l.commentsPageChildren4,
                          child: const SizedBox.shrink(),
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
                          child: Semantics(
                            liveRegion: true,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: AppGlyphIcon(
                                    AppGlyph.infoOutline,
                                    size: 11,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${l.ncFailed} ${commentFailureLabel(s.failure)}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      height: 1.5,
                                      color: dark
                                          ? const Color(0xFFFF8490)
                                          : colors.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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

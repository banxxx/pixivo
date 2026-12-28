import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../core/config/demo_interactions.dart';
import 'demo_inline_picker.dart';
import 'novel_comment_expressions.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';
import 'comment_labels.dart';
import 'comment_sheet.dart';
import 'demo_comment_recovery.dart';

class CommentComposerSheet extends ConsumerStatefulWidget {
  const CommentComposerSheet({
    required this.query,
    this.replyName,
    this.autofocus = false,
    super.key,
  });
  final CommentQuery query;
  final String? replyName;
  final bool autofocus;
  @override
  ConsumerState<CommentComposerSheet> createState() =>
      _CommentComposerSheetState();
}

class _CommentComposerSheetState extends ConsumerState<CommentComposerSheet> {
  late CommentQuery _query;
  late final TextEditingController _text;
  late final Object _owner;
  final _focus = FocusNode();
  bool _stampTab = false;
  bool _emptyAttempt = false;
  bool _stampsOpen = false, _confirmUnknown = false;
  Object get _identity => (
    ref.read(artworkAccountScopeProvider),
    ref.read(commentRepositoryProvider),
    ref.read(currentUserIdProvider),
  );
  bool get _current => mounted && _owner == _identity;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _owner = _identity;
    _focus.addListener(_updateReplyBorder);
    _text = TextEditingController(
      text: ref.read(commentSubmissionProvider(_query).notifier).textDraft,
    );
    _stampTab =
        ref.read(commentSubmissionProvider(_query)).draft.stampId != null;
  }

  void _updateReplyBorder() {
    if (mounted && _query.parentId != null) setState(() {});
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _selectStamp(CommentStamp stamp) {
    if (!_current) return;
    final controller = ref.read(commentSubmissionProvider(_query).notifier);
    if (!ref.read(commentSubmissionProvider(_query)).canEdit) return;
    _focus.unfocus();
    controller.selectStamp(stamp.id);
    // The stamp has a separate submission draft. Keep the text and its
    // selection in the detached field, without an active IME composing range.
    _text.clearComposing();
    setState(() {
      _stampsOpen = false;
      _emptyAttempt = false;
    });
  }

  void _removeReply() {
    if (!_current || !ref.read(commentSubmissionProvider(_query)).canEdit) {
      return;
    }
    _focus.unfocus();
    setState(() {
      _query = _query.root;
      _text.text = ref
          .read(commentSubmissionProvider(_query).notifier)
          .textDraft;
      _stampTab =
          ref.read(commentSubmissionProvider(_query)).draft.stampId != null;
      _stampsOpen = false;
      _confirmUnknown = false;
      _emptyAttempt = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final demo = ref.watch(demoInteractionsProvider);
    final provider = commentSubmissionProvider(_query);
    final state = ref.watch(provider), controller = ref.read(provider.notifier);
    ref.listen(provider, (previous, next) {
      if (next.phase == CommentSubmissionPhase.sent &&
          previous?.phase != next.phase) {
        if (_text.text != next.draft.text) _text.text = next.draft.text;
      }
    });
    void close() {
      _focus.unfocus();
      Navigator.pop(context);
    }

    final reply = _query.parentId != null;
    final dark = colors.brightness == Brightness.dark;
    final hasDraft = state.draft.text.isNotEmpty || state.draft.stampId != null;
    final inputLabel = reply ? l.commentsPageHintText2 : l.commentsPageHintText;
    return CommentSheet(
      query: _query,
      sheetKey: 'comment-composer-sheet',
      minBottomPadding: reply ? 34 : 14,
      footer: CommentSheetFooter(
        labelStyle: const TextStyle(fontWeight: FontWeight(425)),
        submitKey: const ValueKey('comment-submit'),
        label: state.draft.stampId != null
            ? l.ncSendStamp
            : reply
            ? l.commentsPageChild15
            : l.commentsPageChild14,
        sendIcon: true,
        onCancel: close,
        onSubmit: state.canEdit
            ? () {
                if (!_current) return;
                if (!state.draft.isValid) {
                  setState(() {
                    _emptyAttempt = true;
                    _stampsOpen = false;
                  });
                  _focus.requestFocus();
                  return;
                }
                _focus.unfocus();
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
            // Suspending a draft clears it while the recovery dialog is open.
            // Keep that dialog's owner mounted until its decision arrives.
            trailing: Visibility(
              visible: hasDraft,
              maintainState: true,
              child: TextButtonTheme(
                data: dark
                    ? TextButtonThemeData(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.commentDarkAccent,
                        ),
                      )
                    : TextButtonTheme.of(context),
                child: DemoCommentRecovery(query: _query, text: _text),
              ),
            ),
            titleStyle: TextStyle(
              fontWeight: const FontWeight(425),
              color: colors.onSurface,
            ),
            title: reply ? l.commentReplyTitle : l.commentNewTitle,
            subtitle: l.commentPublicHint,
            onClose: close,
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
                      onPressed: state.canEdit ? _removeReply : null,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 28),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        backgroundColor: dark
                            ? AppColors.commentDarkAccentSoft
                            : AppColors.accentSoft,
                        foregroundColor: dark
                            ? AppColors.commentDarkAccent
                            : AppColors.accent,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 9),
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
                          const AppGlyphIcon(AppGlyph.commentReply, size: 11),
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
                            child: const AppGlyphIcon(AppGlyph.close, size: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (state.isUncertain) ...[
                  Text(l.commentsPageChildren2),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () {
                          if (_current) controller.checkOutcome();
                        },
                        child: Text(l.commentsPageChild11),
                      ),
                      TextButton(
                        onPressed: () {
                          _focus.unfocus();
                          setState(() => _confirmUnknown = true);
                        },
                        child: Text(l.commentsPageChild12),
                      ),
                    ],
                  ),
                  if (_confirmUnknown) ...[
                    Text(
                      l.commentsPageTitle3,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(l.commentsPageContent),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () =>
                              setState(() => _confirmUnknown = false),
                          child: Text(l.cancel),
                        ),
                        TextButton(
                          onPressed: () {
                            if (!_current) return;
                            controller.acknowledgeUnknownOutcome();
                            setState(() => _confirmUnknown = false);
                          },
                          child: Text(l.commentsPageChild9),
                        ),
                      ],
                    ),
                  ],
                ] else if (state.failure != null)
                  Text(
                    commentFailureLabel(state.failure),
                    style: TextStyle(color: colors.error),
                  )
                else if (state.phase == CommentSubmissionPhase.sent)
                  Text(l.commentsPageChildren3)
                else if (state.isBusy)
                  Semantics(
                    liveRegion: true,
                    child: Text(l.commentsPageChildren4),
                  ),
                Container(
                  key: const ValueKey('comment-input-box'),
                  constraints: const BoxConstraints(minHeight: 86),
                  decoration: BoxDecoration(
                    color: dark
                        ? AppColors.commentInputDarkBackground
                        : const Color(0xFFF4F6F8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  // Keep the foreground layer mounted. Adding it on focus
                  // remounts EditableText and disconnects the open keyboard.
                  foregroundDecoration: BoxDecoration(
                    border: reply && !_focus.hasFocus
                        ? null
                        : Border.all(
                            color: dark
                                ? AppColors.commentInputDarkEdge
                                : const Color(0xFFD5DDE7),
                          ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    alignment: Alignment.topLeft,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 48, 10),
                        child: state.draft.stampId != null
                            ? Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l.commentsPageTitle5(
                                        state.draft.stampId!,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: state.canEdit
                                        ? () {
                                            if (_current) {
                                              controller.useTextDraft();
                                              setState(() => _stampTab = false);
                                            }
                                          }
                                        : null,
                                    child: Text(l.commentsPageChild13),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Semantics(
                                    label: inputLabel,
                                    child: TextField(
                                      key: const ValueKey('comment-input'),
                                      controller: _text,
                                      focusNode: _focus,
                                      autofocus: widget.autofocus,
                                      enabled: state.canEdit,
                                      minLines: 2,
                                      maxLines: 5,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        height: 16 / 11,
                                      ),
                                      keyboardType: TextInputType.multiline,
                                      textInputAction: TextInputAction.newline,
                                      decoration: InputDecoration(
                                        hint: ExcludeSemantics(
                                          child: Text(
                                            inputLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              height: 16 / 11,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        disabledBorder: InputBorder.none,
                                        fillColor: Colors.transparent,
                                      ),
                                      onChanged: (text) {
                                        if (_current) {
                                          if (_emptyAttempt) {
                                            setState(
                                              () => _emptyAttempt = false,
                                            );
                                          }
                                          controller.setDraft(
                                            CommentDraft(text: text),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  if (_emptyAttempt && !state.draft.isValid)
                                    Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        reply
                                            ? l.commentEmptyReplyError
                                            : l.commentEmptyError,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: colors.error,
                                        ),
                                      ),
                                    )
                                  else if (hasDraft) ...[
                                    const SizedBox(height: 20),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            demo
                                                ? l.ncExpressionHint
                                                : l.commentInputHint,
                                            style: TextStyle(
                                              fontSize: 9,
                                              height: 13 / 9,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            l.commentCharacterCount(
                                              state
                                                  .draft
                                                  .text
                                                  .characters
                                                  .length,
                                            ),
                                            style: TextStyle(
                                              fontSize: 9,
                                              height: 13 / 9,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: IconButton(
                          key: const ValueKey('comment-stamp-picker'),
                          isSelected: _stampsOpen,
                          tooltip: l.commentsPageTooltip,
                          onPressed: state.canEdit
                              ? () {
                                  if (!_current) return;
                                  _focus.unfocus();
                                  setState(() => _stampsOpen = !_stampsOpen);
                                }
                              : null,
                          padding: const EdgeInsets.only(left: 4, top: 4),
                          icon: AppGlyphIcon(
                            AppGlyph.commentSmile,
                            color: colors.onSurfaceVariant,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_stampsOpen) ...[
                  const SizedBox(height: 10),
                  if (demo) ...[
                    NovelCommentExpressionTabs(
                      stamps: _stampTab,
                      onChanged: state.canEdit
                          ? (stamp) {
                              if (!_current) {
                                return;
                              }
                              if (!stamp && state.draft.stampId != null) {
                                controller.useTextDraft();
                              }
                              setState(() => _stampTab = stamp);
                            }
                          : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (demo && !_stampTab)
                    DemoInlinePicker(
                      text: _text,
                      onDraft: state.canEdit && _current
                          ? controller.setDraft
                          : null,
                    )
                  else
                    KeyedSubtree(
                      key: const ValueKey('comment-stamps'),
                      child: ref
                          .watch(commentStampsProvider)
                          .when(
                            loading: () => const SizedBox(
                              height: 48,
                              child: Center(
                                child: SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            ),
                            error: (_, _) => TextButton(
                              onPressed: () {
                                if (_current) {
                                  ref.invalidate(commentStampsProvider);
                                }
                              },
                              child: Text(
                                l.commentsPageChild16,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            data: (items) => items.isEmpty
                                ? Text(
                                    l.commentsPageChild17,
                                    style: const TextStyle(fontSize: 11),
                                  )
                                : Wrap(
                                    children: [
                                      for (final stamp in items)
                                        _StampTile(
                                          key: ValueKey(
                                            'comment-stamp-${stamp.id}',
                                          ),
                                          stamp: stamp,
                                          selected:
                                              state.draft.stampId == stamp.id,
                                          onTap: state.canEdit
                                              ? () => _selectStamp(stamp)
                                              : null,
                                        ),
                                    ],
                                  ),
                          ),
                    ),
                  const SizedBox(height: 10),
                  if (!demo || _stampTab)
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 11,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            l.commentStampNote,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StampTile extends StatelessWidget {
  const _StampTile({
    super.key,
    required this.stamp,
    required this.selected,
    required this.onTap,
  });
  final CommentStamp stamp;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.commentsPageChild5(stamp.id),
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox.square(
        dimension: _stampSide(context) + 12,
        child: Center(
          child: Container(
            width: _stampSide(context),
            height: _stampSide(context),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: selected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(9),
            ),
            child: stamp.image == null
                ? Center(
                    child: Text(
                      context.l10n.commentsPageChild5(stamp.id),
                      style: const TextStyle(fontSize: 9),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  )
                : AppImage(uri: stamp.image, fit: BoxFit.contain),
          ),
        ),
      ),
    ),
  );
}

double _stampSide(BuildContext context) =>
    36 * (MediaQuery.textScalerOf(context).scale(9) / 9).clamp(1, 3);

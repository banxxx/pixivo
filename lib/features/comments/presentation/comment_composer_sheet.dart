import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';
import 'comment_labels.dart';
import 'comment_sheet.dart';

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
  bool _allStamps = false, _confirmUnknown = false;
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
    _text = TextEditingController(
      text: ref.read(commentSubmissionProvider(_query)).draft.text,
    );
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
    controller.setDraft(CommentDraft(stampId: stamp.id));
    _text.clear();
    setState(() => _allStamps = false);
  }

  void _removeReply() {
    if (!_current || !ref.read(commentSubmissionProvider(_query)).canEdit) {
      return;
    }
    _focus.unfocus();
    setState(() {
      _query = _query.root;
      _text.text = ref.read(commentSubmissionProvider(_query)).draft.text;
      _confirmUnknown = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final provider = commentSubmissionProvider(_query);
    final state = ref.watch(provider), controller = ref.read(provider.notifier);
    final stamps = ref.watch(commentStampsProvider);
    ref.listen(provider, (previous, next) {
      if (next.phase == CommentSubmissionPhase.sent &&
          previous?.phase != next.phase) {
        _text.clear();
      }
    });
    void close() {
      _focus.unfocus();
      Navigator.pop(context);
    }

    final reply = _query.parentId != null;
    return CommentSheet(
      sheetKey: 'comment-composer-sheet',
      footer: CommentSheetFooter(
        submitKey: const ValueKey('comment-submit'),
        label: reply ? l.commentsPageChild15 : l.commentsPageChild14,
        sendIcon: true,
        onCancel: close,
        onSubmit: state.canEdit && state.draft.isValid
            ? () {
                if (_current) {
                  _focus.unfocus();
                  controller.submit();
                }
              }
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommentSheetHeader(
            title: reply ? l.commentReplyTitle : l.commentNewTitle,
            subtitle: l.commentPublicHint,
            onClose: close,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (reply) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('comment-reply-target'),
                      onPressed: state.canEdit ? _removeReply : null,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 38),
                        backgroundColor: colors.primaryContainer,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        textStyle: const TextStyle(
                          fontFamily: 'Noto Sans SC',
                          fontSize: 11,
                        ),
                      ),
                      icon: const Icon(
                        Icons.subdirectory_arrow_right,
                        size: 13,
                      ),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              l.commentReplyTarget(
                                widget.replyName ?? l.commentsPageBuild,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l.commentRemoveReply,
                            child: const Icon(Icons.close, size: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: state.draft.stampId != null
                      ? Row(
                          children: [
                            Expanded(
                              child: Text(
                                l.commentsPageTitle5(state.draft.stampId!),
                              ),
                            ),
                            TextButton(
                              onPressed: state.canEdit
                                  ? () {
                                      if (_current) {
                                        controller.setDraft(
                                          const CommentDraft(),
                                        );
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
                            TextField(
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
                                hintText: reply
                                    ? l.commentsPageHintText2
                                    : l.commentsPageHintText,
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
                                  controller.setDraft(CommentDraft(text: text));
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Text(
                                    l.commentInputHint,
                                    style: TextStyle(
                                      fontSize: 9,
                                      height: 13 / 9,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l.commentCharacterCount(
                                    state.draft.text.characters.length,
                                  ),
                                  style: TextStyle(
                                    fontSize: 9,
                                    height: 13 / 9,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  key: const ValueKey('comment-stamps'),
                  height: _stampSide(context) + 12,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: l.commentsPageTooltip,
                        onPressed: state.canEdit
                            ? () {
                                _focus.unfocus();
                                setState(() => _allStamps = !_allStamps);
                              }
                            : null,
                        icon: const Icon(
                          Icons.emoji_emotions_outlined,
                          size: 18,
                        ),
                      ),
                      Expanded(
                        child: stamps.when(
                          loading: () => const Center(
                            child: SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                              : ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: items.length,
                                  itemBuilder: (_, i) => _StampTile(
                                    stamp: items[i],
                                    selected:
                                        state.draft.stampId == items[i].id,
                                    onTap: state.canEdit
                                        ? () => _selectStamp(items[i])
                                        : null,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_allStamps && stamps.asData?.value.isNotEmpty == true)
                  Wrap(
                    children: [
                      for (final stamp in stamps.asData!.value)
                        _StampTile(
                          stamp: stamp,
                          selected: state.draft.stampId == stamp.id,
                          onTap: state.canEdit
                              ? () => _selectStamp(stamp)
                              : null,
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _StampTile extends StatelessWidget {
  const _StampTile({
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

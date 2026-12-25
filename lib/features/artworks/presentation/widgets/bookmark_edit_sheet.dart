import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../../shared/widgets/modal_action_session.dart';
import '../../../../shared/widgets/app_glyph.dart';
import 'artwork_action_sheet.dart';
import '../../application/artwork_providers.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../auth/presentation/demo_draft_action.dart';
import '../../../content_control/application/content_control_providers.dart';
import '../../../settings/application/bookmark_preferences.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/bookmark_controller.dart';
import '../../application/bookmark_providers.dart';
import '../../domain/artwork.dart';
import '../../domain/bookmark_detail.dart';
import '../../domain/bookmark_visibility.dart';

Future<void> showBookmarkEditor(
  BuildContext context, {
  required Artwork artwork,
  required bool editing,
  BookmarkVisibility? initialVisibility,
}) async {
  if (!context.mounted) return;
  final origin = ModalRoute.of(context);
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  if (origin?.isCurrent == false ||
      lifecycle != null && lifecycle != AppLifecycleState.resumed) {
    return;
  }
  final container = ProviderScope.containerOf(context, listen: false);
  Object identity() => (
    container.read(artworkAccountScopeProvider),
    container.read(currentUserIdProvider),
    container.read(artworkRepositoryProvider),
    container.read(bookmarkPreferencesRepositoryProvider),
  );
  final owner = identity();
  final session = ModalActionSession(
    sourceIsValid: () =>
        context.mounted && (origin?.isActive ?? true) && owner == identity(),
  );
  try {
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => ArtworkActionScopeGuard(
        child: BookmarkEditSheet(
          artwork: artwork,
          editing: editing,
          initialVisibility: initialVisibility,
          session: session,
        ),
      ),
    );
  } finally {
    session.dispose();
  }
}

class BookmarkEditSheet extends ConsumerStatefulWidget {
  const BookmarkEditSheet({
    required this.artwork,
    required this.editing,
    required this.session,
    this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final bool editing;
  final ModalActionSession session;
  final BookmarkVisibility? initialVisibility;

  @override
  ConsumerState<BookmarkEditSheet> createState() => _BookmarkEditSheetState();
}

class _BookmarkEditSheetState extends ConsumerState<BookmarkEditSheet> {
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final session = widget.session;
    session.attach(route);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    ref.watch(artworkRepositoryProvider);
    ref.watch(bookmarkPreferencesRepositoryProvider);
    session.check();
    if (!session.valid) return const SizedBox.shrink();
    final version = ++_version;
    Widget editor(BookmarkDetail? detail) => _BookmarkEditor(
      key: ValueKey('bookmark-sheet-${widget.artwork.id}'),
      artwork: widget.artwork,
      detail: detail,
      session: session,
      initialVisibility: widget.initialVisibility,
    );
    if (!widget.editing) return editor(null);
    final provider = bookmarkDetailProvider(widget.artwork.id);
    return ref
        .watch(provider)
        .when(
          data: editor,
          loading: () => Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: context.l10n.bookmarkEditSheetSemanticsLabel,
              ),
            ),
          ),
          error: (error, _) => PageMessage(
            title: context.l10n.bookmarkEditSheetTitle2,
            message: bookmarkFailureText(error),
            action: TextButton(
              onPressed: () {
                if (!mounted ||
                    version != _version ||
                    !session.current(route)) {
                  return;
                }
                _version++;
                ref.invalidate(provider);
              },
              child: Text(context.l10n.retryRead),
            ),
          ),
        );
  }
}

class _BookmarkEditor extends ConsumerStatefulWidget {
  const _BookmarkEditor({
    required this.artwork,
    required this.detail,
    required this.session,
    required this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final BookmarkDetail? detail;
  final ModalActionSession session;
  final BookmarkVisibility? initialVisibility;

  @override
  ConsumerState<_BookmarkEditor> createState() => _BookmarkEditorState();
}

class _BookmarkEditorState extends ConsumerState<_BookmarkEditor> {
  final _input = TextEditingController();
  late BookmarkVisibility? _visibility =
      widget.detail?.visibility ?? widget.initialVisibility;
  late final List<String> _tags = [...?widget.detail?.tags];
  String? _inputError;
  bool _saving = false;
  bool _submitted = false;
  int _operation = 0, _buildVersion = 0;
  ModalRoute<dynamic>? _route;

  bool get _active => mounted && widget.session.current(_route);

  void _close() {
    if (!_active || _saving) return;
    _operation++;
    widget.session.close(_route);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _addTag() {
    final name = _input.text.trim();
    if (name.isEmpty) return true;
    final error = RegExp(r'\s').hasMatch(name)
        ? context.l10n.bookmarkEditSheetAddTag
        : _tags.length >= 10 && !_tags.contains(name)
        ? context.l10n.bookmarkEditSheetAddTag2
        : null;
    if (error != null) {
      setState(() => _inputError = error);
      return false;
    }
    setState(() {
      if (!_tags.contains(name)) _tags.add(name);
      _inputError = null;
      _input.clear();
    });
    return true;
  }

  Future<void> _submit({required bool reconcile}) async {
    if (!_active || _saving) return;
    final id = widget.artwork.id;
    final provider = bookmarkProvider(id);
    final current = ref.read(provider);
    if (current.isSaving ||
        current.isReconciling ||
        current.needsConfirmation != reconcile) {
      return;
    }
    if (!reconcile) {
      if (!_addTag()) return;
      if (_visibility == null) {
        setState(() => _inputError = context.l10n.bookmarkEditSheetSave);
        return;
      }
      if (_tags.any((tag) => RegExp(r'\s').hasMatch(tag))) {
        setState(() => _inputError = context.l10n.bookmarkEditSheetSave2);
        return;
      }
    }
    final operation = ++_operation;
    final visibility = _visibility;
    final tags = List.of(_tags);
    final controller = ref.read(bookmarkControllerProvider.notifier);
    bool ownsAction() => _active && operation == _operation;
    setState(() {
      _saving = true;
      _submitted = true;
      _inputError = null;
    });
    try {
      if (reconcile) {
        await controller.reconcile(id);
      } else {
        controller.seed(widget.artwork);
        await controller.setBookmarked(
          id,
          true,
          visibility: visibility!,
          tags: tags,
          allowAdditionFeedback: ownsAction,
        );
      }
      if (!mounted || !ownsAction()) return;
      final result = ref.read(provider);
      if (visibility == null ||
          result.confirmedBookmarked != true ||
          result.needsConfirmation ||
          result.error != null ||
          result.isSaving ||
          result.isReconciling ||
          result.visibility != visibility ||
          result.tags?.length != tags.length ||
          result.tags?.toSet().containsAll(tags) != true) {
        return;
      }
      await ref
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(visibility);
      if (!mounted ||
          !ownsAction() ||
          ref.read(provider).revision != result.revision) {
        return;
      }
      final failed = ref.read(bookmarkPreferencesProvider).failure != null;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final message = context.l10n.bookmarkEditSheetContent;
      widget.session.close(_route);
      if (failed) messenger?.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (ownsAction()) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _route = ModalRoute.of(context);
    final state = ref.watch(bookmarkProvider(widget.artwork.id)),
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final suggestions =
        widget.detail?.suggestedTags ??
        widget.artwork.tags.map((t) => t.name).toList();
    final unknown = state.needsConfirmation;
    final busy = _saving || state.isSaving || state.isReconciling;
    final locked = busy || unknown;
    final version = ++_buildVersion;
    VoidCallback guard(VoidCallback action) => () {
      if (version == _buildVersion && _active && !_saving) action();
    };
    Widget visibility(BookmarkVisibility value) => Expanded(
      child: Semantics(
        selected: _visibility == value,
        child: TextButton(
          key: ValueKey('bookmark-visibility-${value.name}'),
          onPressed: locked
              ? null
              : guard(() => setState(() => _visibility = value)),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 3),
          ),
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: _visibility == value ? c.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppGlyphIcon(
                  value == BookmarkVisibility.public
                      ? AppGlyph.globe
                      : AppGlyph.lock,
                  size: 14,
                  color: _visibility == value
                      ? c.onPrimary
                      : c.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value == BookmarkVisibility.public
                        ? l.publicVisibility
                        : l.privateVisibility,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      color: _visibility == value
                          ? c.onPrimary
                          : c.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final stackActions =
        MediaQuery.sizeOf(context).width < 360 &&
        MediaQuery.textScalerOf(context).scale(12) > 18;
    final cancel = TextButton(
      key: const ValueKey('bookmark-cancel'),
      style: artworkSheetButtonStyle(context, secondary: true),
      onPressed: busy ? null : guard(_close),
      child: Text(l.cancel),
    );
    final save = FilledButton(
      key: const ValueKey('bookmark-save'),
      style: artworkSheetButtonStyle(context),
      onPressed: busy || (!unknown && _visibility == null)
          ? null
          : guard(() => _submit(reconcile: unknown)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (!busy && !unknown)
            AppGlyphIcon(
              _visibility == null
                  ? AppGlyph.heartOutline
                  : AppGlyph.heartFilled,
              size: 14,
            ),
          Flexible(
            child: Text(
              busy
                  ? l.artistFollowButtonBuild
                  : unknown
                  ? l.confirmBookmark
                  : _visibility == null
                  ? l.bookmarkEditSheetChild
                  : _visibility == BookmarkVisibility.private
                  ? l.detailBookmarkPrivate
                  : l.detailBookmarkPublic,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
    return ArtworkActionSheet(
      title: l.detailCustomBookmark,
      subtitle: '${widget.artwork.title} · ${widget.artwork.artist.name}',
      sheetKey: 'bookmark-editor-sheet',
      busy: busy,
      onClose: guard(_close),
      headerAction: locked
          ? null
          : DemoDraftAction<(String, List<String>, BookmarkVisibility?)>(
              target: (widget.artwork.id, state.revision, widget.session),
              session: widget.session,
              allowed: () {
                final latest = ref.read(bookmarkProvider(widget.artwork.id));
                return _active &&
                    !_saving &&
                    !latest.isSaving &&
                    !latest.isReconciling &&
                    !latest.needsConfirmation &&
                    latest.revision == state.revision &&
                    ref.read(artworkContentGateProvider(widget.artwork)) ==
                        null;
              },
              suspend: () {
                final draft = (_input.text, List.of(_tags), _visibility);
                setState(() {
                  _input.clear();
                  _tags.clear();
                  _visibility = null;
                  _inputError = null;
                });
                return draft;
              },
              restore: (draft) => setState(() {
                _input.text = draft.$1;
                _tags
                  ..clear()
                  ..addAll(draft.$2);
                _visibility = draft.$3;
              }),
            ),
      footer: stackActions
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [save, const SizedBox(height: 8), cancel],
            )
          : Row(
              children: [
                SizedBox(width: 92, child: cancel),
                const SizedBox(width: 10),
                Expanded(child: save),
              ],
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtworkActionPreview(
              artwork: widget.artwork,
              metadata: [
                widget.artwork.artist.name,
                if (widget.artwork.bookmarkCount != null)
                  l.detailBookmarkCount(widget.artwork.bookmarkCount!),
                if (widget.artwork.pageCount != null)
                  '${widget.artwork.pageCount}P',
              ].join(' · '),
            ),
            const SizedBox(height: 6),
            Stack(
              children: [
                Positioned.fill(
                  top: 5,
                  bottom: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Row(
                  children: [
                    visibility(BookmarkVisibility.public),
                    visibility(BookmarkVisibility.private),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.bookmarkEditSheetChildren2(_tags.length.toString()),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 18 / 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  l.detailTagLimit,
                  style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 7),
            TextField(
              key: const ValueKey('bookmark-tag-input'),
              controller: _input,
              enabled: !locked,
              decoration: InputDecoration(
                hintText: l.detailTagInput,
                isDense: true,
                prefixIconConstraints: const BoxConstraints(minWidth: 33),
                filled: true,
                fillColor: c.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                prefixIcon: const Icon(Icons.tag, size: 14),
                suffixIcon: IconButton(
                  key: const ValueKey('bookmark-add-tag'),
                  highlightColor: Colors.transparent,
                  tooltip: l.bookmarkEditSheetLabel,
                  onPressed: locked ? null : guard(_addTag),
                  color: c.primary,
                  icon: const AppGlyphIcon(AppGlyph.plus, size: 14),
                ),
                errorText: _inputError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(fontSize: 11, height: 16 / 11),
              textInputAction: TextInputAction.done,
              onSubmitted: locked ? null : (_) => guard(_addTag)(),
            ),
            const SizedBox(height: 7),
            if (_tags.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.detailEmptyTags,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        color: c.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l.detailEmptyTagsHint,
                      style: TextStyle(
                        fontSize: 9,
                        height: 13 / 9,
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final tag in _tags)
                    InputChip(
                      key: ValueKey('bookmark-tag-$tag'),
                      label: Text(tag),
                      labelStyle: const TextStyle(
                        fontFamily: 'Noto Sans SC',
                        fontSize: 10,
                        height: 1.4,
                      ),
                      onDeleted: locked
                          ? null
                          : guard(() => setState(() => _tags.remove(tag))),
                    ),
                ],
              ),
            if (suggestions.any((tag) => !_tags.contains(tag)))
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.detailSuggestedTags,
                    style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
                  ),
                  for (final tag in suggestions.where(
                    (t) => !_tags.contains(t),
                  ))
                    ActionChip(
                      label: Text('+ $tag'),
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      backgroundColor: c.surfaceContainerLow,
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      labelStyle: const TextStyle(
                        fontFamily: 'Noto Sans SC',
                        fontSize: 10,
                        height: 1.4,
                      ),
                      onPressed: locked
                          ? null
                          : guard(() {
                              _input.text = tag;
                              _addTag();
                            }),
                    ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  if (_visibility == null)
                    Icon(
                      Icons.info_outline,
                      size: 11,
                      color: c.onSurfaceVariant,
                    )
                  else
                    AppGlyphIcon(
                      _visibility == BookmarkVisibility.private
                          ? AppGlyph.lock
                          : AppGlyph.globe,
                      size: 11,
                      color: c.onSurfaceVariant,
                    ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _visibility == null
                          ? l.bookmarkEditSheetSave
                          : _visibility == BookmarkVisibility.private
                          ? l.detailPrivateHint
                          : l.detailPublicHint,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (unknown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l.detailBookmarkUncertain),
              ),
            if (_submitted && state.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  bookmarkFailureText(state.error),
                  key: const ValueKey('bookmark-editor-error'),
                  style: TextStyle(color: c.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String bookmarkFailureText(Object? error) {
  final kind = error is AppFailure ? error.kind : null;
  return switch (kind) {
    AppFailureKind.authenticationRequired =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText,
    AppFailureKind.permissionDenied =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText2,
    AppFailureKind.notFound =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText3,
    AppFailureKind.rateLimited =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText4,
    AppFailureKind.network =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText5,
    AppFailureKind.timeout =>
      defaultAppStrings.bookmarkEditSheetBookmarkFailureText6,
    _ => defaultAppStrings.bookmarkEditSheetBookmarkFailureText7,
  };
}

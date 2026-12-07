import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../../shared/widgets/app_glyph.dart';
import 'artwork_action_sheet.dart';
import '../../application/artwork_providers.dart';
import '../../../auth/application/auth_providers.dart';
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
}) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (context) => ArtworkActionScopeGuard(
    child: BookmarkEditSheet(
      artwork: artwork,
      editing: editing,
      initialVisibility: initialVisibility,
    ),
  ),
);

class BookmarkEditSheet extends ConsumerStatefulWidget {
  const BookmarkEditSheet({
    required this.artwork,
    required this.editing,
    this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final bool editing;
  final BookmarkVisibility? initialVisibility;

  @override
  ConsumerState<BookmarkEditSheet> createState() => _BookmarkEditSheetState();
}

class _BookmarkEditSheetState extends ConsumerState<BookmarkEditSheet> {
  late final _scope = ref.read(artworkAccountScopeProvider);
  late final _userId = ref.read(currentUserIdProvider);
  late final _repository = ref.read(artworkRepositoryProvider);

  @override
  Widget build(BuildContext context) {
    final accountChanged =
        ref.watch(artworkAccountScopeProvider) != _scope ||
        ref.watch(currentUserIdProvider) != _userId ||
        ref.watch(artworkRepositoryProvider) != _repository;
    if (accountChanged) {
      return PageMessage(
        title: context.l10n.bookmarkEditSheetTitle,
        action: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.close),
        ),
      );
    }
    Widget editor(BookmarkDetail? detail) => _BookmarkEditor(
      key: ValueKey('bookmark-sheet-${widget.artwork.id}'),
      artwork: widget.artwork,
      detail: detail,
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
              onPressed: () => ref.invalidate(provider),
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
    required this.initialVisibility,
    super.key,
  });

  final Artwork artwork;
  final BookmarkDetail? detail;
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
  Object get _identity => (
    ref.read(artworkAccountScopeProvider),
    ref.read(currentUserIdProvider),
    ref.read(artworkRepositoryProvider),
  );

  Future<void> _rememberAndClose() async {
    final owner = _identity;
    await ref
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(_visibility!);
    if (!mounted || owner != _identity) return;
    final failed = ref.read(bookmarkPreferencesProvider).failure != null;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = context.l10n.bookmarkEditSheetContent;
    Navigator.pop(context);
    if (failed) messenger?.showSnackBar(SnackBar(content: Text(message)));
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

  Future<void> _save() async {
    if (_saving || !_addTag()) return;
    if (_visibility == null) {
      setState(() => _inputError = context.l10n.bookmarkEditSheetSave);
      return;
    }
    if (_tags.any((tag) => RegExp(r'\s').hasMatch(tag))) {
      setState(() => _inputError = context.l10n.bookmarkEditSheetSave2);
      return;
    }
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(artworkRepositoryProvider);
    final userId = ref.read(currentUserIdProvider);
    setState(() {
      _saving = true;
      _submitted = true;
      _inputError = null;
    });
    final controller = ref.read(bookmarkControllerProvider.notifier);
    controller.seed(widget.artwork);
    await controller.setBookmarked(
      widget.artwork.id,
      true,
      visibility: _visibility!,
      tags: List.of(_tags),
    );
    if (!mounted ||
        scope != ref.read(artworkAccountScopeProvider) ||
        repository != ref.read(artworkRepositoryProvider) ||
        userId != ref.read(currentUserIdProvider)) {
      return;
    }
    final state = ref.read(bookmarkProvider(widget.artwork.id));
    if (state.confirmedBookmarked == true &&
        !state.needsConfirmation &&
        state.error == null) {
      await _rememberAndClose();
      return;
    }
    setState(() => _saving = false);
  }

  Future<void> _reconcile() async {
    if (_saving) return;
    final owner = _identity;
    setState(() => _saving = true);
    await ref
        .read(bookmarkControllerProvider.notifier)
        .reconcile(widget.artwork.id);
    if (!mounted || owner != _identity) return;
    final result = ref.read(bookmarkProvider(widget.artwork.id));
    if (result.confirmedBookmarked == true &&
        !result.needsConfirmation &&
        result.error == null &&
        result.visibility == _visibility &&
        result.tags?.toSet().containsAll(_tags) == true &&
        result.tags?.length == _tags.length) {
      await _rememberAndClose();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookmarkProvider(widget.artwork.id)),
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final suggestions =
        widget.detail?.suggestedTags ??
        widget.artwork.tags.map((t) => t.name).toList();
    final unknown = state.needsConfirmation;
    final locked = _saving || unknown;
    Widget visibility(BookmarkVisibility value) => Expanded(
      child: Semantics(
        selected: _visibility == value,
        child: TextButton(
          key: ValueKey('bookmark-visibility-${value.name}'),
          onPressed: locked ? null : () => setState(() => _visibility = value),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.all(3),
          ),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
    return ArtworkActionSheet(
      title: l.detailCustomBookmark,
      subtitle: '${widget.artwork.title} · ${widget.artwork.artist.name}',
      sheetKey: 'bookmark-editor-sheet',
      busy: _saving,
      footer: Row(
        children: [
          SizedBox(
            width: 92,
            child: TextButton(
              key: const ValueKey('bookmark-cancel'),
              style: artworkSheetButtonStyle(context, secondary: true),
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text(l.cancel),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const ValueKey('bookmark-save'),
              style: artworkSheetButtonStyle(context),
              onPressed: _saving
                  ? null
                  : unknown
                  ? _reconcile
                  : _save,
              child: Text(
                _saving
                    ? l.artistFollowButtonBuild
                    : unknown
                    ? l.confirmBookmark
                    : _visibility == BookmarkVisibility.private
                    ? l.detailBookmarkPrivate
                    : l.detailBookmarkPublic,
                textAlign: TextAlign.center,
              ),
            ),
          ),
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
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  visibility(BookmarkVisibility.public),
                  visibility(BookmarkVisibility.private),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.bookmarkEditSheetChildren2(_tags.length.toString()),
                    style: const TextStyle(fontSize: 12, height: 17 / 12),
                  ),
                ),
                Text(
                  l.detailTagLimit,
                  style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('bookmark-tag-input'),
              controller: _input,
              enabled: !locked,
              decoration: InputDecoration(
                hintText: l.detailTagInput,
                filled: true,
                fillColor: c.surfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                prefixIcon: const Icon(Icons.tag, size: 14),
                suffixIcon: IconButton(
                  key: const ValueKey('bookmark-add-tag'),
                  tooltip: l.bookmarkEditSheetLabel,
                  onPressed: locked ? null : _addTag,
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
              onSubmitted: (_) => _addTag(),
            ),
            const SizedBox(height: 10),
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
                          : () => setState(() => _tags.remove(tag)),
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
                      labelStyle: const TextStyle(
                        fontFamily: 'Noto Sans SC',
                        fontSize: 10,
                        height: 1.4,
                      ),
                      onPressed: locked
                          ? null
                          : () {
                              _input.text = tag;
                              _addTag();
                            },
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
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
                      _visibility == BookmarkVisibility.private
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

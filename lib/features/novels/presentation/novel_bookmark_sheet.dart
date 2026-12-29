import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/series_metadata.dart';
import '../../../shared/widgets/app_chip_label.dart';
import '../../artworks/presentation/widgets/bookmark_editor_controls.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/presentation/demo_draft_action.dart';
import '../../settings/application/bookmark_preferences.dart';
import '../../settings/application/interaction_preferences_provider.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_detail_modals.dart';

class NovelBookmarkSheet extends ConsumerStatefulWidget {
  const NovelBookmarkSheet({
    required this.novel,
    this.fromFavorites = false,
    super.key,
  });
  final bool fromFavorites;
  final Novel novel;
  @override
  ConsumerState<NovelBookmarkSheet> createState() => _NovelBookmarkSheetState();
}

class _NovelBookmarkSheetState extends ConsumerState<NovelBookmarkSheet> {
  final _input = TextEditingController();
  late final _scope = ref.read(novelActionScopeProvider);
  late final _preferences = ref.read(bookmarkPreferencesRepositoryProvider);
  late final _initial = ref.read(novelActionProvider(_key)).detail!;
  late final _pending = ref.read(novelActionProvider(_key)).pendingBookmark;
  late final _selected = (_pending?.tags ?? _initial.tags).toList();
  late BookmarkVisibility? _visibility =
      _pending?.visibility ??
      _initial.visibility ??
      ref.read(effectiveBookmarkVisibilityProvider);
  bool _saving = false, _confirmed = false, _submitted = false;
  String? _error;
  NovelActionKey get _key =>
      (kind: NovelActionKind.bookmark, id: widget.novel.id);
  bool get _current =>
      mounted &&
      _scope == ref.read(novelActionScopeProvider) &&
      identical(
        _preferences,
        ref.read(bookmarkPreferencesRepositoryProvider),
      ) &&
      ref.read(novelGateProvider(widget.novel)) == null;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _add() {
    final tokens = _input.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty);
    final next = {..._selected, ...tokens}.toList();
    if (next.length > 10) {
      setState(() => _error = context.l10n.novelWidgetsSave);
      return false;
    }
    setState(() {
      _selected
        ..clear()
        ..addAll(next);
      _input.clear();
      _error = null;
    });
    return true;
  }

  Future<void> _finish() async {
    if (!_current || _visibility == null) return;
    await ref
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(_visibility!);
    if (!mounted || !_current) return;
    if (ref.read(bookmarkPreferencesProvider).failure != null) {
      setState(() {
        _saving = false;
        _error = context.l10n.novelBookmarkPreferenceFailed;
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (_saving || !_current) return;
    final state = ref.read(novelActionProvider(_key));
    if (state.busy || state.uncertain) return;
    if (_confirmed) {
      setState(() => _saving = true);
      await _finish();
      return;
    }
    if (_visibility == null) {
      setState(() => _error = context.l10n.bookmarkEditSheetSave);
      return;
    }
    if (!_add()) return;
    setState(() {
      _saving = true;
      _submitted = true;
      _error = null;
    });
    final ok = await ref
        .read(novelActionProvider(_key).notifier)
        .set(true, visibility: _visibility!, tags: List.of(_selected));
    if (!mounted || !_current) return;
    if (ok) {
      _confirmed = true;
      await _finish();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _verify() async {
    if (!_current || _saving) return;
    setState(() => _saving = true);
    final ok = await ref.read(novelActionProvider(_key).notifier).verify();
    if (!mounted || !_current) return;
    final detail = ref.read(novelActionProvider(_key)).detail;
    if (ok && _pending?.desired == false) {
      Navigator.pop(context);
      return;
    }
    if (ok &&
        (_submitted || _pending != null) &&
        detail?.isBookmarked == true &&
        detail?.visibility == _visibility &&
        detail!.tags.toSet().length == _selected.toSet().length &&
        detail.tags.toSet().containsAll(_selected)) {
      _confirmed = true;
      await _finish();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(novelActionScopeProvider);
    final preferences = ref.watch(bookmarkPreferencesRepositoryProvider);
    if (_scope != scope || !identical(_preferences, preferences)) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route?.isActive == true) {
          if (route!.isCurrent) {
            Navigator.pop(context);
          } else {
            Navigator.of(context).removeRoute(route);
          }
        }
      });
      return const SizedBox.shrink();
    }
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final state = ref.watch(novelActionProvider(_key));
    final locked = _saving || state.busy || state.uncertain || _confirmed;
    final failed = state.failure != null || _error != null;
    final suggestions = widget.novel.tags
        .where((t) => !_selected.contains(t))
        .take(3);
    final scale = MediaQuery.textScalerOf(context).scale(12);
    final compact = MediaQuery.sizeOf(context).width < 350 || scale > 18;
    final verification = state.uncertain
        ? _UnknownBookmarkStatus(visibility: _visibility)
        : null;
    return PopScope(
      canPop: !_saving && !state.busy,
      child: NovelSheetShell(
        collection: true,
        detailEditor: !widget.fromFavorites && !state.uncertain,
        compactTitle: state.uncertain && compact,
        key: const ValueKey('novel-bookmark-sheet'),
        height: state.uncertain
            ? 570
            : failed
            ? 528
            : 504,
        title: state.uncertain
            ? l.serviceBookmarkVerify
            : widget.fromFavorites
            ? l.nfEdit
            : l.novelBookmarkEdit,
        subtitle: [
          widget.novel.title,
          if (widget.novel.author.name.isNotEmpty) widget.novel.author.name,
        ].join(' · '),
        closeEnabled: !_saving && !state.busy,
        headerAction: locked
            ? null
            : DemoDraftAction<(String, List<String>, BookmarkVisibility?)>(
                target: (_key, _scope, state),
                allowed: () =>
                    _current &&
                    !_saving &&
                    !_confirmed &&
                    identical(state, ref.read(novelActionProvider(_key))) &&
                    !state.uncertain &&
                    !state.busy,
                suspend: () {
                  final draft = (_input.text, List.of(_selected), _visibility);
                  setState(() {
                    _input.clear();
                    _selected.clear();
                    _visibility = null;
                    _error = null;
                  });
                  return draft;
                },
                restore: (draft) => setState(() {
                  _input.text = draft.$1;
                  _selected
                    ..clear()
                    ..addAll(draft.$2);
                  _visibility = draft.$3;
                }),
              ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 42,
                    height: 54,
                    child: widget.novel.cover == null
                        ? const Icon(Icons.menu_book_outlined)
                        : AppImage(uri: widget.novel.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.novel.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (widget.novel.author.name.isNotEmpty)
                            widget.novel.author.name
                          else if (widget.fromFavorites)
                            l.nfNoAuthor,
                          if (widget.novel.textLength case final length?)
                            l.nfLength(
                              widget.fromFavorites
                                  ? length.toString()
                                  : seriesCountLabel(context, length),
                            ),
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 10,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            BookmarkVisibilitySelector(
              collection: true,
              emphasizeSelection: !widget.fromFavorites,
              selected: _visibility,
              dimmed: state.uncertain,
              onChanged: locked
                  ? null
                  : (value) => setState(() {
                      _visibility = value;
                      _error = null;
                    }),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.bookmarkTagsPageTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: widget.fromFavorites ? null : FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  l.novelBookmarkLimit,
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey('novel-bookmark-tags'),
              controller: _input,
              enabled: !locked,
              onSubmitted: (_) => _add(),
              style: TextStyle(fontSize: widget.fromFavorites ? 10 : 11),
              decoration: CollectionStyle.field(context, l.novelBookmarkInput)
                  .copyWith(
                    prefixIcon: state.uncertain
                        ? const Center(
                            child: AppGlyphIcon(AppGlyph.hashOutline, size: 14),
                          )
                        : const Icon(Icons.tag, size: 16),
                    prefixIconConstraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 40,
                    ),
                    suffixIconConstraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 40,
                    ),
                    suffixIcon: IconButton(
                      tooltip: l.novelBookmarkInput,
                      onPressed: locked ? null : _add,
                      icon: state.uncertain
                          ? AppGlyphIcon(
                              AppGlyph.plus,
                              size: 14,
                              color: colors.primary.withValues(alpha: .6),
                            )
                          : Icon(
                              Icons.add,
                              size: 18,
                              color: widget.fromFavorites
                                  ? colors.primary
                                  : locked
                                  ? Theme.of(context).disabledColor
                                  : AppActionColors.of(context).onSoft,
                            ),
                    ),
                  ),
            ),
            SizedBox(
              height: state.uncertain
                  ? 24
                  : widget.fromFavorites
                  ? 6
                  : 12,
            ),
            Text(
              l.novelBookmarkSelected,
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
                fontWeight: widget.fromFavorites ? null : FontWeight.w500,
              ),
            ),
            if (_selected.isEmpty)
              Padding(
                padding: EdgeInsets.only(
                  top: widget.fromFavorites ? 0 : 3,
                  bottom: widget.fromFavorites ? 0 : 16,
                ),
                child: Text(
                  l.novelDetailNoTags,
                  style: TextStyle(
                    fontSize: widget.fromFavorites ? 10 : 9,
                    color: widget.fromFavorites
                        ? null
                        : colors.onSurfaceVariant,
                  ),
                ),
              )
            else if (state.uncertain)
              Padding(
                padding: const EdgeInsets.only(top: 3, bottom: 22),
                child: DefaultTextStyle(
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(fontSize: 9, color: colors.onSurfaceVariant),
                  child: Wrap(
                    spacing: 4,
                    children: [
                      for (final (i, tag) in _selected.indexed) ...[
                        if (i > 0) const Text('·'),
                        Text(tag),
                      ],
                    ],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 5,
                children: [
                  for (final tag in _selected)
                    if (widget.fromFavorites)
                      TextButton.icon(
                        key: ValueKey('nf-delete-tag-$tag'),
                        onPressed: locked
                            ? null
                            : () => setState(() => _selected.remove(tag)),
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onSurfaceVariant,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          alignment: AlignmentDirectional.centerStart,
                          textStyle: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                              ),
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: Icon(
                          Icons.close,
                          size: 12,
                          semanticLabel: MaterialLocalizations.of(context)
                              .deleteButtonTooltip,
                        ),
                        label: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    else
                      InputChip(
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        backgroundColor: CollectionStyle.panel(context),
                        deleteIcon: const Icon(Icons.close, size: 12),
                        label: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10),
                        ),
                        onDeleted: locked
                            ? null
                            : () => setState(() => _selected.remove(tag)),
                      ),
                ],
              ),
            if (state.uncertain && suggestions.isNotEmpty)
              Wrap(
                key: const ValueKey('novel-bookmark-locked-suggestions'),
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.detailSuggestedTags,
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  for (final tag in suggestions)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: CollectionStyle.panel(context),
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppGlyphIcon(
                              AppGlyph.plus,
                              size: 9,
                              color: AppColors.commentMutedIconFor(
                                colors.brightness,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              )
            else if (!failed && suggestions.isNotEmpty)
              AppChipWrap(
                children: [
                  Text(
                    l.novelBookmarkSuggestions,
                    style: const TextStyle(fontSize: 10),
                  ),
                  for (final tag in suggestions)
                    BookmarkTagSuggestion(
                      tag: tag,
                      onPressed: locked
                          ? null
                          : () {
                              if (_selected.length >= 10) {
                                setState(() => _error = l.novelWidgetsSave);
                              } else {
                                setState(() => _selected.add(tag));
                              }
                            },
                    ),
                ],
              ),
            if (!state.uncertain) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  AppGlyphIcon(
                    _visibility == BookmarkVisibility.private
                        ? AppGlyph.lockOutline
                        : AppGlyph.globe,
                    size: 11,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _visibility == BookmarkVisibility.private
                          ? l.novelBookmarkPrivateNote
                          : l.novelBookmarkPublicNote,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (failed && !state.uncertain) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Container(
                  decoration: widget.fromFavorites
                      ? null
                      : BoxDecoration(
                          color: CollectionStyle.panel(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                  padding: EdgeInsets.only(left: widget.fromFavorites ? 0 : 12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, size: 18, color: colors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error ?? l.novelBookmarkFailed,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('novel-bookmark-retry'),
                        onPressed: _saving || state.busy ? null : _save,
                        child: Text(
                          l.retry,
                          style: widget.fromFavorites
                              ? null
                              : TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: _saving || state.busy
                                      ? null
                                      : AppActionColors.of(context).onSoft,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        bodyFooter: verification,
        footer: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 92),
              child: TextButton(
                key: const ValueKey('novel-bookmark-later'),
                onPressed: _saving || state.busy
                    ? null
                    : () => Navigator.pop(context),
                style: CollectionStyle.button(
                  context,
                  secondary: true,
                  size: 12,
                ),
                child: Text(
                  state.uncertain ? l.serviceBookmarkLater : l.cancel,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: ValueKey(
                  state.uncertain
                      ? 'novel-bookmark-verify'
                      : 'novel-bookmark-save',
                ),
                onPressed: _saving || state.busy
                    ? null
                    : state.uncertain
                    ? _verify
                    : _save,
                style: CollectionStyle.button(context, size: 12),
                child: Text(
                  _saving || state.busy
                      ? state.uncertain
                            ? l.novelDetailPageLabel3
                            : l.bookmarkSaving
                      : state.uncertain
                      ? l.serviceBookmarkVerify
                      : _confirmed
                      ? l.retry
                      : widget.fromFavorites
                      ? l.mirrorSaveChanges
                      : _visibility == BookmarkVisibility.private
                      ? l.novelBookmarkSavePrivate
                      : l.novelBookmarkSavePublic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps the locked intent and read-only action together while the draft scrolls.
class _UnknownBookmarkStatus extends StatelessWidget {
  const _UnknownBookmarkStatus({required this.visibility});
  final BookmarkVisibility? visibility;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppGlyphIcon(
                switch (visibility) {
                  BookmarkVisibility.public => AppGlyph.globeOutline,
                  BookmarkVisibility.private => AppGlyph.lockOutline,
                  null => AppGlyph.infoOutline,
                },
                size: 11,
                color: AppColors.commentMutedIconFor(colors.brightness),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l.serviceBookmarkLocked,
                  key: const ValueKey('novel-bookmark-locked-note'),
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const ValueKey('novel-bookmark-uncertain'),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: CollectionStyle.panel(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  AppGlyphIcon(
                    AppGlyph.clock3,
                    key: const ValueKey('novel-bookmark-unknown-icon'),
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.serviceBookmarkUnknown,
                      key: const ValueKey('novel-bookmark-unknown-body'),
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 11),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/presentation/demo_draft_action.dart';
import '../../settings/application/bookmark_preferences.dart';
import '../../settings/application/interaction_preferences_provider.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_detail_modals.dart';

class NovelBookmarkSheet extends ConsumerStatefulWidget {
  const NovelBookmarkSheet({required this.novel, super.key});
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
    return PopScope(
      canPop: !_saving && !state.busy,
      child: NovelSheetShell(
        key: const ValueKey('novel-bookmark-sheet'),
        height: state.uncertain
            ? 570
            : failed
            ? 528
            : 504,
        title: state.uncertain ? l.serviceBookmarkVerify : l.novelBookmarkEdit,
        subtitle: '${widget.novel.title} · ${widget.novel.author.name}',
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
                        widget.novel.author.name,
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
            SegmentedButton<BookmarkVisibility>(
              style: state.uncertain
                  ? ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? colors.primary.withValues(alpha: .5)
                            : null,
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? Colors.white
                            : null,
                      ),
                    )
                  : null,
              segments: [
                ButtonSegment(
                  value: BookmarkVisibility.public,
                  icon: const Icon(Icons.public, size: 14),
                  label: Text(l.publicVisibility),
                ),
                ButtonSegment(
                  value: BookmarkVisibility.private,
                  icon: const Icon(Icons.lock_outline, size: 14),
                  label: Text(l.privateVisibility),
                ),
              ],
              selected: {?_visibility},
              emptySelectionAllowed: _visibility == null,
              showSelectedIcon: false,
              onSelectionChanged: locked
                  ? null
                  : (s) => setState(() {
                      _visibility = s.single;
                      _error = null;
                    }),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.bookmarkTagsPageTitle,
                    style: const TextStyle(fontSize: 12),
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
              decoration: InputDecoration(
                hintText: l.novelBookmarkInput,
                prefixIcon: const Icon(Icons.tag, size: 16),
                suffixIcon: IconButton(
                  tooltip: l.novelBookmarkInput,
                  onPressed: locked ? null : _add,
                  icon: const Icon(Icons.add, size: 18),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l.novelBookmarkSelected,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
            if (_selected.isEmpty)
              Text(l.novelDetailNoTags, style: const TextStyle(fontSize: 10))
            else
              Wrap(
                spacing: 5,
                children: [
                  for (final tag in _selected)
                    InputChip(
                      label: Text(tag, style: const TextStyle(fontSize: 10)),
                      onDeleted: locked
                          ? null
                          : () => setState(() => _selected.remove(tag)),
                    ),
                ],
              ),
            if (!failed && widget.novel.tags.any((t) => !_selected.contains(t)))
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.novelBookmarkSuggestions,
                    style: const TextStyle(fontSize: 10),
                  ),
                  for (final tag
                      in widget.novel.tags
                          .where((t) => !_selected.contains(t))
                          .take(3))
                    ActionChip(
                      label: Text(tag, style: const TextStyle(fontSize: 10)),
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
              Text(
                _visibility == BookmarkVisibility.private
                    ? l.novelBookmarkPrivateNote
                    : l.novelBookmarkPublicNote,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (failed && !state.uncertain) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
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
                      child: Text(l.retry),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        bodyFooter: state.uncertain ? const _UnknownBookmarkStatus() : null,
        footer: Row(
          children: [
            SizedBox(
              width: 92,
              child: TextButton(
                key: const ValueKey('novel-bookmark-later'),
                onPressed: _saving || state.busy
                    ? null
                    : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: state.uncertain ? colors.onSurface : null,
                  textStyle: state.uncertain
                      ? Theme.of(context).textTheme.labelLarge!
                            .copyWith(fontSize: 12, fontWeight: FontWeight.w600)
                      : null,
                ).withoutPressOverlay(),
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  textStyle: state.uncertain
                      ? Theme.of(context).textTheme.labelLarge!
                            .copyWith(fontSize: 12, fontWeight: FontWeight.w600)
                      : null,
                ),
                child: Text(
                  _saving || state.busy
                      ? l.bookmarkSaving
                      : state.uncertain
                      ? l.serviceBookmarkVerify
                      : _confirmed
                      ? l.retry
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
  const _UnknownBookmarkStatus();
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
              Icon(Icons.public, size: 12, color: colors.onSurfaceVariant),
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
                color: colors.brightness == Brightness.light
                    ? const Color(0xFFF6F7F9)
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule,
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

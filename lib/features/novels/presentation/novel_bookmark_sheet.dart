import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/bookmark_visibility.dart';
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
  late final _selected = _initial.tags.toList();
  late BookmarkVisibility? _visibility =
      _initial.visibility ?? ref.read(effectiveBookmarkVisibilityProvider);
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
    if (ok &&
        _submitted &&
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
        height: failed ? 528 : 504,
        title: l.novelBookmarkEdit,
        subtitle: '${widget.novel.title} · ${widget.novel.author.name}',
        closeEnabled: !_saving && !state.busy,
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
            const SizedBox(height: 12),
            SegmentedButton<BookmarkVisibility>(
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
            const SizedBox(height: 10),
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
            const SizedBox(height: 12),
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
            const SizedBox(height: 8),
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
            if (failed || state.uncertain) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    Icon(Icons.error_outline, size: 18, color: colors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error ??
                            (state.uncertain
                                ? l.novelBookmarkUncertain
                                : l.novelBookmarkFailed),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('novel-bookmark-retry'),
                      onPressed: _saving || state.busy
                          ? null
                          : state.uncertain
                          ? _verify
                          : _save,
                      child: Text(
                        state.uncertain ? l.novelBookmarkVerify : l.retry,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        footer: Row(
          children: [
            SizedBox(
              width: 92,
              child: TextButton(
                onPressed: _saving || state.busy
                    ? null
                    : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(l.cancel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: const ValueKey('novel-bookmark-save'),
                onPressed: _saving || state.busy || state.uncertain
                    ? null
                    : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  _saving || state.busy
                      ? l.bookmarkSaving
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

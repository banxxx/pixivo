import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_favorites_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_favorites_modals.dart';
import 'novel_favorites_widgets.dart';
import 'novel_widgets.dart';

class NovelBookmarksPage extends ConsumerWidget {
  const NovelBookmarksPage({
    this.initialVisibility = BookmarkVisibility.public,
    this.initialTag,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  final String? initialTag;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _Favorites(
    key: ValueKey((
      ref.watch(novelActionScopeProvider),
      initialVisibility,
      initialTag,
    )),
    initialVisibility: initialVisibility,
    initialTag: initialTag,
  );
}

class _Favorites extends ConsumerStatefulWidget {
  const _Favorites({
    required this.initialVisibility,
    this.initialTag,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  final String? initialTag;
  @override
  ConsumerState<_Favorites> createState() => _FavoritesState();
}

class _FavoritesState extends ConsumerState<_Favorites> {
  late final _scope = ref.read(novelActionScopeProvider);
  late BookmarkVisibility _visibility = widget.initialVisibility;
  late String? _tag = widget.initialTag;
  bool _selecting = false,
      _confirming = false,
      _editing = false,
      _restored = false;
  final _selected = <String>{};
  Novel? _failedEdit;
  NovelQuery get _query => NovelQuery(
    kind: NovelFeedKind.bookmarks,
    userId: _scope.user,
    visibility: _visibility,
    tag: _tag,
  );
  bool get _valid => mounted && _scope == ref.read(novelActionScopeProvider);
  bool get _locked =>
      _confirming ||
      _editing ||
      ref.read(novelFavoriteBatchProvider(_query)).busy;
  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  void _mode(bool value) {
    if (_locked) return;
    ref.read(novelFavoriteBatchProvider(_query).notifier).dismissFailures();
    setState(() {
      _selecting = value;
      _selected.clear();
      if (value) {
        _selected.addAll(
          ref.read(novelFavoriteBatchProvider(_query)).remaining,
        );
      }
    });
  }

  void _range(BookmarkVisibility v) {
    if (_locked || _visibility == v) return;
    setState(() {
      _visibility = v;
      _tag = null;
      _selecting = false;
      _selected.clear();
      _failedEdit = null;
      _restored = true;
    });
  }

  Future<void> _tagSheet() async {
    if (_locked) return;
    final query = _query;
    final value = await showAppBottomSheet<String>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => NovelFavoriteGuard(
        scope: _scope,
        child: NovelFavoriteTagSheet(visibility: _visibility, selected: _tag),
      ),
    );
    if (!_valid || query != _query || value == null) return;
    setState(() {
      _tag = value.isEmpty ? null : value;
      _selecting = false;
      _selected.clear();
      _failedEdit = null;
      _restored = true;
    });
  }

  Future<void> _refresh() async {
    if (_locked) return;
    final query = _query;
    await ref.read(novelFavoritesFeedProvider(query).notifier).refresh();
    if (!_valid || query != _query) return;
    final state = ref.read(novelFavoritesFeedProvider(query));
    if (state.initialError == null && state.refreshError == null) {
      ref.read(novelFavoriteBatchProvider(query).notifier).clearConfirmed();
    }
  }

  Future<void> _edit(Novel n) async {
    if (_locked || ref.read(novelGateProvider(n)) != null) return;
    setState(() {
      _editing = true;
      _failedEdit = null;
    });
    try {
      final fresh = await ref.read(novelFavoriteEditorProvider).prepare(n);
      if (!_valid) return;
      if (!mounted) return;
      await editNovelBookmark(context, ref, fresh);
    } catch (_) {
      if (_valid) {
        setState(() {
          _editing = false;
          _failedEdit = n;
        });
      }
      return;
    }
    if (!_valid) return;
    final action = ref.read(
      novelActionProvider((kind: NovelActionKind.bookmark, id: n.id)),
    );
    setState(() {
      _editing = false;
      _failedEdit = action.failure != null ? n : null;
    });
    if (action.failure == null) await _refresh();
  }

  Future<void> _remove(List<Novel> rows, {bool retry = false}) async {
    if (_locked) return;
    final query = _query,
        batch = ref.read(novelFavoriteBatchProvider(query).notifier);
    final candidates = retry
        ? batch.pendingEntries
        : rows.where((n) => _selected.contains(n.id)).toList();
    if (candidates.isEmpty) return;
    if (!retry) {
      setState(() => _confirming = true);
      final ok = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        builder: (_) => NovelFavoriteGuard(
          scope: _scope,
          novels: candidates,
          child: NovelFavoriteConfirm(count: candidates.length),
        ),
      );
      if (!_valid || query != _query) return;
      setState(() => _confirming = false);
      if (ok != true ||
          candidates.any((n) => ref.read(novelGateProvider(n)) != null)) {
        return;
      }
    }
    await batch.remove(candidates, retry: retry);
    if (!_valid || query != _query) return;
    setState(() {
      _selected
        ..clear()
        ..addAll(ref.read(novelFavoriteBatchProvider(query)).remaining);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(novelFavoriteEditorProvider);
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final query = _query,
        p = novelFavoritesFeedProvider(query),
        s = ref.watch(p);
    final controller = ref.read(p.notifier),
        bp = novelFavoriteBatchProvider(query),
        batch = ref.watch(bp);
    final revoked = favoriteRevoked(s.initialError);
    final rows = <String, Novel>{
      if (!revoked)
        for (final n in s.items) n.id: n,
    };
    if (!revoked && s.hasLoaded) {
      for (final n in ref.read(bp.notifier).pendingEntries) {
        rows.putIfAbsent(n.id, () => n);
      }
    } else if (revoked) {
      _selecting = false;
      _failedEdit = null;
    }
    final visible = rows.values
        .where((n) => !batch.removed.contains(n.id))
        .toList();
    final allowed = visible
        .where((n) => ref.watch(novelGateProvider(n)) == null)
        .map((n) => n.id)
        .toSet();
    _selected.retainAll(allowed);
    if (!_restored && s.hasLoaded) {
      _restored = true;
      if (!revoked && batch.remaining.isNotEmpty) {
        _selecting = true;
        _selected.addAll(batch.remaining.intersection(allowed));
      }
    }
    ref.listen(novelRevisionProvider, (_, next) {
      if (!_locked) {
        scheduleMicrotask(() {
          if (_valid && query == _query && !_locked) unawaited(_refresh());
        });
      }
    });
    final locked = _locked,
        guest = _scope.user == null,
        large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final uncertain = batch.results.values.contains(
      NovelFavoriteResult.uncertain,
    );
    Widget status() {
      if (guest) {
        return NovelFavoriteStatus(
          title: l.nfGuest,
          message: l.nfGuestHint,
          action: l.novelGoLogin,
          onAction: () => context.push(
            Uri(
              path: '/login',
              queryParameters: {
                'next': Uri(
                  path: '/novels/bookmarks',
                  queryParameters: {
                    'visibility': _visibility.name,
                    'tag': ?_tag,
                  },
                ).toString(),
              },
            ).toString(),
          ),
        );
      }
      if (s.isInitialLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.initialError != null) {
        return NovelFavoriteStatus(
          title: l.nfFailure,
          message: l.nfFailureHint,
          action: l.retry,
          onAction: _refresh,
        );
      }
      if (_tag != null) {
        return NovelFavoriteStatus(
          title: l.nfTagEmpty,
          message: l.nfTagEmptyHint,
          action: l.nfOtherTag,
          onAction: _tagSheet,
        );
      }
      return NovelFavoriteStatus(
        title: _visibility == BookmarkVisibility.private
            ? l.nfEmptyPrivate
            : l.nfEmptyPublic,
        message: _visibility == BookmarkVisibility.private
            ? l.nfPrivateHint
            : l.nfEmptyHint,
        action: l.nfRead,
        onAction: () => context.push('/novels'),
      );
    }

    Widget list() => RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (s.isRefreshing) const LinearProgressIndicator(),
          if (s.refreshError != null) NovelError(s.refreshError, _refresh),
          for (final n in visible) ...[
            NovelFavoriteRow(
              novel: n,
              selected: _selecting ? _selected.contains(n.id) : null,
              onOpen: locked
                  ? null
                  : () => context.push('/novels/${Uri.encodeComponent(n.id)}'),
              onEdit: locked ? null : () => _edit(n),
              onSelect: locked
                  ? null
                  : () => setState(() {
                      if (!_selected.remove(n.id)) _selected.add(n.id);
                    }),
            ),
            const Divider(height: 1, thickness: 1),
          ],
          if (s.loadMoreError != null)
            NovelError(s.loadMoreError, () => controller.loadMore()),
          if (s.canLoadMore)
            TextButton(
              key: const ValueKey('nf-more'),
              onPressed: locked || s.isLoadingMore ? null : controller.loadMore,
              child: Text(l.nfLoadMore),
            ),
        ],
      ),
    );
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          titleSpacing: 0,
          centerTitle: _selecting,
          leading: _selecting
              ? TextButton(
                  key: const ValueKey('nf-cancel-selection'),
                  onPressed: locked ? null : () => _mode(false),
                  child: Text(
                    batch.results.isEmpty ? l.cancel : l.done,
                    style: const TextStyle(fontSize: 11),
                  ),
                )
              : IconButton(
                  key: const ValueKey('nf-back'),
                  tooltip: l.back,
                  onPressed: locked ? null : _back,
                  icon: const Icon(Icons.chevron_left, size: 22),
                ),
          title: Text(
            _selecting ? l.nfSelected(_selected.length.toString()) : l.nfTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          actions: [
            if (_selecting)
              TextButton(
                key: const ValueKey('nf-all'),
                onPressed: locked
                    ? null
                    : () => setState(() => _selected.addAll(allowed)),
                child: Text(
                  l.nfAllLoaded,
                  style: const TextStyle(fontSize: 11),
                ),
              )
            else if (!guest && allowed.isNotEmpty)
              TextButton(
                key: const ValueKey('nf-select'),
                onPressed: locked ? null : () => _mode(true),
                child: Text(l.nfSelect, style: const TextStyle(fontSize: 11)),
              ),
          ],
        ),
        body: Column(
          children: [
            SizedBox(
              key: const ValueKey('nf-tabs'),
              width: double.infinity,
              height: large ? 64 : 44,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final v in BookmarkVisibility.values)
                      TextButton(
                        key: ValueKey('nf-range-${v.name}'),
                        onPressed: locked ? null : () => _range(v),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                if (v == BookmarkVisibility.private) ...[
                                  Icon(
                                    Icons.lock_outline,
                                    size: 11,
                                    color: c.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  v == BookmarkVisibility.public
                                      ? l.publicVisibility
                                      : l.privateVisibility,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: v == _visibility
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: v == _visibility
                                        ? c.onSurface
                                        : c.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 18,
                              height: 2,
                              color: v == _visibility
                                  ? c.primary
                                  : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              key: const ValueKey('nf-filter'),
              height: large ? 64 : 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: TextButton.icon(
                        key: const ValueKey('nf-tag'),
                        onPressed: locked || guest ? null : _tagSheet,
                        style: TextButton.styleFrom(
                          backgroundColor: c.surfaceContainerLow,
                          foregroundColor: c.onSurfaceVariant,
                          minimumSize: const Size(0, 32),
                        ).withoutPressOverlay(),
                        icon: const Icon(Icons.sell_outlined, size: 12),
                        label: Text(
                          _tag ?? l.bookmarkTagsSheetTitle2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _selecting ? l.nfOnlyLoaded : l.nfSourceOrder,
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
            if (_failedEdit != null)
              Row(
                children: [
                  Expanded(
                    child: Text(l.nfRetryEdit, textAlign: TextAlign.center),
                  ),
                  TextButton(
                    key: const ValueKey('nf-retry-edit'),
                    onPressed: locked ? null : () => _edit(_failedEdit!),
                    child: Text(l.retry),
                  ),
                ],
              ),
            if (_selecting && batch.results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Column(
                  children: [
                    Text(
                      l.nfResult(
                        batch.removed.length.toString(),
                        batch.remaining.length.toString(),
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        color: batch.remaining.isEmpty ? c.primary : c.error,
                      ),
                    ),
                    if (uncertain)
                      Text(
                        l.nfPending,
                        style: TextStyle(
                          fontSize: 10,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: visible.isEmpty && !s.canLoadMore ? status() : list(),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          key: const ValueKey('nf-bottom'),
          color: c.surface,
          padding: EdgeInsets.fromLTRB(
            16,
            _selecting ? 6 : 0,
            16,
            MediaQuery.paddingOf(context).bottom,
          ),
          child: _selecting
              ? SizedBox(
                  height: large ? 72 : 48,
                  child: FilledButton(
                    key: ValueKey(
                      batch.remaining.isEmpty ? 'nf-remove' : 'nf-retry-failed',
                    ),
                    onPressed:
                        locked || (_selected.isEmpty && batch.remaining.isEmpty)
                        ? null
                        : () => _remove(
                            visible,
                            retry: batch.remaining.isNotEmpty,
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: batch.remaining.isEmpty
                          ? const Color(0xFFFF4F5D)
                          : null,
                    ),
                    child: Text(
                      batch.busy
                          ? l.bookmarkSaving
                          : batch.remaining.isNotEmpty
                          ? uncertain
                                ? l.nfVerify
                                : l.retry
                          : l.nfRemove(_selected.length.toString()),
                    ),
                  ),
                )
              : SizedBox(
                  height: 22,
                  child: Center(
                    child: Text(
                      guest || s.items.isEmpty
                          ? ''
                          : _tag == null
                          ? l.nfLoaded(visible.length.toString())
                          : l.nfTagCurrent(_tag!),
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

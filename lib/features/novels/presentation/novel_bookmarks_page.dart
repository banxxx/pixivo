import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'novel_tag_components.dart';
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
      barrierColor: CollectionStyle.scrim(context),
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
      await editNovelBookmark(context, ref, fresh, fromFavorites: true);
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
      if (s.isInitialLoading || s.isRefreshing) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.initialError != null || s.refreshError != null) {
        return NovelFavoriteStatus(
          title: l.nfFailure,
          message: l.nfFailureHint,
          action: l.novelReload,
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
            if (n != visible.last) const Divider(height: 1, thickness: 1),
          ],
          NovelFavoriteFooter(
            state: s,
            actionKey: const ValueKey('nf-more'),
            onRefresh: _refresh,
            onLoadMore: controller.loadMore,
            emptyHint: visible.isEmpty ? l.favoritesMoreHint : null,
            locked: locked,
          ),
        ],
      ),
    );
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          leadingWidth: _selecting && large ? 88 : 48,
          titleSpacing: 0,
          centerTitle: _selecting,
          leading: _selecting
              ? TextButton(
                  key: const ValueKey('nf-cancel-selection'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: locked ? null : () => _mode(false),
                  child: Text(
                    batch.results.isEmpty ? l.cancel : l.done,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                )
              : IconButton(
                  key: const ValueKey('nf-back'),
                  tooltip: l.back,
                  onPressed: locked ? null : _back,
                  icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                ),
          title: Text(
            _selecting ? l.nfSelected(_selected.length.toString()) : l.nfTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: _selecting ? 15 : 17,
              fontWeight: FontWeight.w400,
            ),
          ),
          actions: [
            if (_selecting && allowed.isNotEmpty)
              TextButton(
                key: const ValueKey('nf-all'),
                onPressed: locked
                    ? null
                    : () => setState(() => _selected.addAll(allowed)),
                child: Text(
                  l.nfAllLoaded,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              )
            else if (!guest && allowed.isNotEmpty)
              TextButton(
                key: const ValueKey('nf-select'),
                onPressed: locked ? null : () => _mode(true),
                child: Text(
                  l.nfSelect,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            NovelTagRange(
              key: const ValueKey('nf-tabs'),
              value: _visibility,
              onChanged: locked ? null : _range,
              forFavorites: true,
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
                      child: TextButton(
                        key: const ValueKey('nf-tag'),
                        onPressed: locked || guest ? null : _tagSheet,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(48, 48),
                          alignment: AlignmentDirectional.centerStart,
                          foregroundColor: c.onSurfaceVariant,
                        ).withoutPressOverlay(),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 30),
                          decoration: BoxDecoration(
                            color: CollectionStyle.panel(context),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.sell_outlined, size: 12),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  _tag ?? l.bookmarkTagsSheetTitle2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const AppGlyphIcon(
                                AppGlyph.chevronDown,
                                size: 11,
                              ),
                            ],
                          ),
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
                    Row(
                      children: [
                        if (batch.remaining.isNotEmpty) ...[
                          AppGlyphIcon(
                            AppGlyph.circleAlert,
                            size: 14,
                            color: CollectionStyle.warning(context),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            l.nfResult(
                              batch.removed.length.toString(),
                              batch.remaining.length.toString(),
                            ),
                            style: TextStyle(
                              fontSize: 10,
                              color: batch.remaining.isEmpty
                                  ? AppActionColors.of(context).onSoft
                                  : CollectionStyle.warning(context),
                            ),
                          ),
                        ),
                      ],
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
              child: visible.isEmpty && s.nextCursor == null
                  ? status()
                  : list(),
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
                    style: CollectionStyle.button(
                      context,
                      destructive: batch.remaining.isEmpty,
                    ),
                    child: Text(
                      batch.busy
                          ? l.bookmarkSaving
                          : batch.remaining.isNotEmpty
                          ? uncertain
                                ? l.nfVerify
                                : l.shelfRetryFailed
                          : l.nfRemove(_selected.length.toString()),
                    ),
                  ),
                )
              : SizedBox(
                  height: guest || visible.isEmpty
                      ? 0
                      : large
                      ? 36
                      : 22,
                  child: Center(
                    child: Text(
                      guest || visible.isEmpty
                          ? ''
                          : _tag == null
                          ? l.nfLoaded(visible.length.toString())
                          : l.nfTagCurrent(_tag!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

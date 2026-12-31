import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../manga/application/manga_reading_providers.dart';
import '../../novels/application/novel_reading_providers.dart';
import '../../novels/presentation/novel_widgets.dart';
import '../application/shelf_batch_controller.dart';
import '../application/shelf_providers.dart';
import '../domain/shelf_entry.dart';
import 'shelf_modals.dart';
import 'shelf_widgets.dart';

class ReadingShelfPage extends ConsumerWidget {
  const ReadingShelfPage({this.initialTab = ShelfTab.local, super.key});
  final ShelfTab initialTab;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context), actions = AppActionColors.of(context);
    final dark = theme.brightness == Brightness.dark;
    final palette = theme.colorScheme.copyWith(
      primary: actions.onSoft,
      primaryContainer: actions.soft,
      surface: dark ? AppColors.darkBackground : null,
      onSurface: dark ? AppColors.commentDarkText : null,
      onSurfaceVariant: dark ? AppColors.commentDarkTextSecondary : null,
      outlineVariant: dark ? AppColors.commentDarkBorder : null,
      surfaceContainerLow: CollectionStyle.panel(context),
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: palette,
        scaffoldBackgroundColor: palette.surface,
      ),
      child: _Shelf(
        key: ValueKey(ref.watch(shelfScopeProvider)),
        initialTab: initialTab,
      ),
    );
  }
}

class _Shelf extends ConsumerStatefulWidget {
  const _Shelf({required this.initialTab, super.key});
  final ShelfTab initialTab;
  @override
  ConsumerState<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends ConsumerState<_Shelf> {
  late ShelfTab _tab = widget.initialTab;
  late final _scope = ref.read(shelfScopeProvider);
  bool _managing = false, _confirming = false;
  final _selected = <ShelfKey>{};
  final _filters = {
    ShelfTab.local: const ShelfFilter(order: ShelfOrder.read),
    ShelfTab.manga: const ShelfFilter(order: ShelfOrder.updated),
    ShelfTab.novels: const ShelfFilter(),
  };
  bool get _valid => mounted && _scope == ref.read(shelfScopeProvider);
  bool _belongs(ShelfKey key) => switch (_tab) {
    ShelfTab.local =>
      key.kind == ShelfKind.mangaLocal || key.kind == ShelfKind.novelLocal,
    ShelfTab.manga => key.kind == ShelfKind.mangaWatch,
    ShelfTab.novels => key.kind == ShelfKind.novelWatch,
  };
  void _back() {
    if (GoRouter.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  void _switch(ShelfTab tab) {
    if (ref.read(shelfBatchProvider).busy || _confirming) return;
    setState(() {
      _tab = tab;
      _managing = false;
      _selected.clear();
    });
  }

  void _manage(bool value) {
    if (ref.read(shelfBatchProvider).busy) return;
    if (!value) ref.read(shelfBatchProvider.notifier).clearFailures();
    setState(() {
      _managing = value;
      _selected.clear();
    });
  }

  Color? get _scrim =>
      CollectionStyle.dark(context) ? const Color(0x8F000000) : null;

  Future<void> _filter() async {
    final value = await showAppBottomSheet<ShelfFilter>(
      context: context,
      barrierColor: _scrim,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => ShelfModalGuard(
        scope: _scope,
        child: ShelfFilterSheet(tab: _tab, value: _filters[_tab]!),
      ),
    );
    if (value != null && _valid) setState(() => _filters[_tab] = value);
  }

  Future<void> _refresh() async {
    if (ref.read(shelfBatchProvider).busy) return;
    if (_tab == ShelfTab.local) {
      _retryLocal();
      return;
    }
    await ref.read(shelfWatchlistProvider(_tab).notifier).refresh();
  }

  void _retryLocal() {
    final m = ref.read(mangaReadingProvider),
        n = ref.read(novelReadingProvider);
    if (m.library == null && !m.isLoading) ref.invalidate(mangaReadingProvider);
    if (n.library == null && !n.isLoading) ref.invalidate(novelReadingProvider);
  }

  Future<void> _saveLocal() async {
    final m = ref.read(mangaReadingProvider),
        n = ref.read(novelReadingProvider);
    for (final p in m.library?.entries ?? []) {
      if (!_valid) return;
      if (m.unsavedIds.contains(p.artwork.id)) {
        await ref.read(mangaReadingProvider.notifier).record(p);
      }
    }
    for (final p in n.library?.entries ?? []) {
      if (!_valid) return;
      if (n.unsavedIds.contains(p.novel.id)) {
        await ref.read(novelReadingProvider.notifier).record(p);
      }
    }
  }

  Future<void> _open(ShelfEntry e, {bool resume = false}) async {
    if (!_valid || ref.read(shelfEntryBlockedProvider(e))) return;
    String path;
    if (e.local || resume && e.readAt != null) {
      path = e.novelProgress != null
          ? '/novels/${Uri.encodeComponent(e.novelProgress!.novel.id)}/read'
          : '/artworks/${Uri.encodeComponent(e.mangaProgress!.artwork.id)}/read';
    } else {
      path = e.key.kind == ShelfKind.novelWatch
          ? '/novel-series/${Uri.encodeComponent(e.key.id)}'
          : '/manga/series/${Uri.encodeComponent(e.key.id)}';
    }
    await context.push(path);
    if (_valid && _tab != ShelfTab.local) await _refresh();
  }

  Future<void> _remove(List<ShelfEntry> entries, {bool retry = false}) async {
    if (_confirming || ref.read(shelfBatchProvider).busy || entries.isEmpty) {
      return;
    }
    if (!retry) {
      setState(() => _confirming = true);
      final yes = await showAppDialog<bool>(
        context: context,
        barrierColor: _scrim,
        useSafeArea: false,
        builder: (_) => ShelfModalGuard(
          scope: _scope,
          entries: entries,
          child: ShelfConfirmDialog(
            local: _tab == ShelfTab.local,
            count: entries.length,
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _confirming = false);
      if (yes != true || !_valid) return;
    }
    if (!_valid) return;
    await ref.read(shelfBatchProvider.notifier).remove(entries, retry: retry);
    if (_valid) {
      setState(() {
        _selected
          ..clear()
          ..addAll(ref.read(shelfBatchProvider).remaining.where(_belongs));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final local = _tab == ShelfTab.local;
    final m = ref.watch(mangaReadingProvider),
        n = ref.watch(novelReadingProvider);
    final batch = ref.watch(shelfBatchProvider);
    final rows = shelfFilterEntries(
      ref.watch(shelfEntriesProvider(_tab)),
      _filters[_tab]!,
    ).where((e) => e.local || !batch.removed.contains(e.key)).toList();
    final blocked = {
      for (final e in rows) e.key: ref.watch(shelfEntryBlockedProvider(e)),
    };
    final selectable = rows.where((e) => blocked[e.key] != true).toList();
    final picked = selectable.where((e) => _selected.contains(e.key)).toList();
    final results = Map.fromEntries(
      batch.results.entries.where((e) => _belongs(e.key)),
    );
    final remaining = results.entries
        .where((e) => e.value != ShelfResult.removed)
        .map((e) => e.key)
        .toSet();
    final uncertain = results.values.contains(ShelfResult.uncertain);
    final active = batch.busy || _confirming;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final remote = local ? null : ref.watch(shelfWatchlistProvider(_tab));
    if (!local) {
      final tab = _tab;
      ref.listen(shelfWatchlistProvider(tab), (previous, next) {
        if ((previous?.isRefreshing == true ||
                previous?.isInitialLoading == true) &&
            !next.isRefreshing &&
            !next.isInitialLoading &&
            next.hasLoaded &&
            next.initialError == null &&
            next.refreshError == null) {
          ref.read(shelfBatchProvider.notifier).clearConfirmed(tab);
        }
      });
    }
    final guest = !local && _scope.user == null;
    final localError =
        m.library == null && m.failure != null || n.loadFailure != null;
    final loading = local
        ? (m.isLoading || n.isLoading)
        : (remote!.isInitialLoading || remote.isRefreshing);
    final failed = local ? localError : remote!.initialError != null;
    final filter = _filters[_tab]!;
    final showManage = _managing || rows.isNotEmpty || remaining.isNotEmpty;
    final showBatch =
        _managing && (selectable.isNotEmpty || remaining.isNotEmpty || active);
    final nextPage = remote?.canLoadMore == true;
    final loop = remote?.cursorLoopDetected == true;
    void loadMore() {
      if (!_valid || active) return;
      ref.read(shelfWatchlistProvider(_tab).notifier).loadMore();
    }

    void resetFilter() =>
        setState(() => _filters[_tab] = ShelfFilter(order: filter.order));
    Widget status() {
      if (guest) {
        return ShelfStatus(
          title: l.shelfLoginTitle,
          message: l.shelfLoginHint,
          icon: const Icon(Icons.login),
          action: l.novelGoLogin,
          onAction: () => context.push(
            Uri(
              path: '/login',
              queryParameters: {'next': '/reading?tab=${_tab.name}'},
            ).toString(),
          ),
          secondary: l.shelfShowLocal,
          onSecondary: () => _switch(ShelfTab.local),
        );
      }
      if (loading || remote?.isLoadingMore == true) {
        return const Center(child: CircularProgressIndicator());
      }
      final appendFailed =
          nextPage &&
          remote?.loadMoreError != null &&
          remote?.refreshError == null;
      if (failed || remote?.refreshError != null || appendFailed || loop) {
        return ShelfStatus(
          title: local ? l.shelfLocalFailed : l.shelfLoadFailed,
          message: loop && remote?.refreshError == null
              ? l.shelfLoopHint
              : novelFailureLabel(
                  local
                      ? m.failure ?? n.loadFailure
                      : remote!.initialError ??
                            remote.refreshError ??
                            remote.loadMoreError,
                ),
          icon: const AppGlyphIcon(AppGlyph.circleAlert, size: 28),
          actionKey: ValueKey(
            loop
                ? 'shelf-loop-reload'
                : appendFailed
                ? 'shelf-page-retry'
                : 'shelf-status-action',
          ),
          action: appendFailed ? l.retry : l.reload,
          onAction: appendFailed ? loadMore : _refresh,
          secondary: local ? l.shelfBack : l.shelfShowLocal,
          onSecondary: local ? _back : () => _switch(ShelfTab.local),
        );
      }
      if (nextPage) {
        return ShelfStatus(
          title: filter.unreadOnly ? l.shelfEmptyFiltered : l.shelfMoreTitle,
          message: filter.unreadOnly
              ? l.shelfEmptyFilteredHint
              : l.shelfMoreHint,
          action: l.continueLoading,
          actionKey: const ValueKey('shelf-load-more'),
          onAction: loadMore,
          secondary: filter.unreadOnly ? l.shelfReset : null,
          onSecondary: filter.unreadOnly ? resetFilter : null,
        );
      }
      return ShelfStatus(
        title: filter.unreadOnly
            ? l.shelfEmptyFiltered
            : local
            ? l.shelfEmptyLocal
            : _tab == ShelfTab.novels
            ? l.shelfEmptyNovels
            : l.shelfEmptyManga,
        message: filter.unreadOnly
            ? l.shelfEmptyFilteredHint
            : local
            ? l.shelfEmptyLocalHint
            : l.shelfEmptyWatchHint,
        action: filter.unreadOnly
            ? l.shelfReset
            : _tab == ShelfTab.novels
            ? l.shelfDiscoverNovels
            : l.shelfDiscoverArtwork,
        onAction: filter.unreadOnly
            ? resetFilter
            : () => context.push(
                _tab == ShelfTab.novels ? '/novels' : '/discover',
              ),
      );
    }

    Widget list() => RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: ValueKey('shelf-list-${_tab.name}'),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (local) ShelfNotice(l.shelfLocalHint),
          if (loading) const LinearProgressIndicator(),
          if (localError && local) ...[
            ShelfNotice(l.shelfLocalFailed, warning: true),
            Center(
              child: TextButton(
                key: const ValueKey('shelf-local-retry'),
                onPressed: active ? null : _retryLocal,
                child: Text(l.retry),
              ),
            ),
          ],
          if (local && (m.unsavedIds.isNotEmpty || n.unsavedIds.isNotEmpty))
            TextButton(
              key: const ValueKey('shelf-save-retry'),
              onPressed: active ? null : _saveLocal,
              child: Text(l.shelfSavedRetry),
            ),
          if (remote?.refreshError != null)
            Column(
              children: [
                ShelfNotice(
                  novelFailureLabel(remote!.refreshError),
                  warning: true,
                ),
                TextButton(
                  key: const ValueKey('shelf-page-retry'),
                  onPressed: active || remote.isLoadingMore ? null : _refresh,
                  child: Text(l.retry),
                ),
              ],
            ),
          for (final e in rows) ...[
            ShelfRow(
              entry: e,
              hidden: blocked[e.key]!,
              managing: _managing,
              selected: _selected.contains(e.key),
              unsaved:
                  m.unsavedIds.contains(e.mangaProgress?.artwork.id) ||
                  n.unsavedIds.contains(e.novelProgress?.novel.id),
              onTap: active || blocked[e.key] == true
                  ? null
                  : _managing
                  ? () => setState(
                      () => _selected.contains(e.key)
                          ? _selected.remove(e.key)
                          : _selected.add(e.key),
                    )
                  : () => _open(e),
              onContinue: active ? null : () => _open(e, resume: true),
            ),
            if (_tab == ShelfTab.novels && !_managing && e != rows.last)
              Divider(height: 1, thickness: 1, color: c.outlineVariant),
          ],
          if (remote?.isLoadingMore == true)
            const SizedBox(
              height: 48,
              child: Center(child: LinearProgressIndicator()),
            )
          else if (!loading &&
              (loop || remote?.loadMoreError != null) &&
              !(loop && remote?.refreshError != null))
            TextButton(
              key: ValueKey(
                loop
                    ? 'shelf-loop-reload'
                    : remote?.refreshError == null
                    ? 'shelf-page-retry'
                    : 'shelf-append-retry',
              ),
              onPressed: active
                  ? null
                  : loop || !nextPage
                  ? _refresh
                  : loadMore,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: CollectionStyle.warning(context),
                textStyle: Theme.of(context).textTheme.labelLarge!
                    .copyWith(fontSize: 10, height: 1.5),
              ),
              child: Text(
                loop || !nextPage
                    ? l.commentsPageChild4
                    : l.novelRankMoreFailed,
                textAlign: TextAlign.center,
                semanticsLabel: loop || !nextPage
                    ? '${l.shelfLoopHint} ${l.reload}'
                    : '${novelFailureLabel(remote!.loadMoreError)} ${l.retry}',
              ),
            )
          else if (nextPage)
            TextButton(
              key: const ValueKey('shelf-load-more'),
              onPressed: active ? null : loadMore,
              child: Text(l.loadMore),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
    final editTitle = _managing && !local;
    final compact = !large && MediaQuery.sizeOf(context).width >= 350;
    final tabs = SizedBox(
      key: const ValueKey('shelf-tabs'),
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            for (final tab in ShelfTab.values)
              Semantics(
                selected: _tab == tab,
                inMutuallyExclusiveGroup: true,
                child: TextButton(
                  key: ValueKey('shelf-tab-${tab.name}'),
                  onPressed: active ? null : () => _switch(tab),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        switch (tab) {
                          ShelfTab.local => l.shelfLocal,
                          ShelfTab.manga => l.shelfManga,
                          ShelfTab.novels => l.shelfNovels,
                        },
                        style: TextStyle(
                          fontSize: 13,
                          height: 19 / 13,
                          fontWeight: _tab == tab
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: _tab == tab ? c.onSurface : c.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 18,
                        height: 2,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1),
                          color: _tab == tab ? c.primary : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final orderLabel = switch (filter.order) {
      ShelfOrder.source => l.shelfSource,
      ShelfOrder.updated => l.shelfUpdated,
      ShelfOrder.read => l.shelfRead,
    };
    final summary = local
        ? '${l.shelfRead} · ${l.shelfLocal}'
        : '$orderLabel · ${filter.unreadOnly ? l.shelfUnread : l.shelfFilter}';
    final manage = TextButton(
      key: const ValueKey('shelf-manage'),
      style: TextButton.styleFrom(
        alignment: compact ? const Alignment(1, .45) : Alignment.centerRight,
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
        foregroundColor: c.primary,
      ),
      onPressed: active || selectable.isEmpty && !_managing
          ? null
          : () => _manage(!_managing),
      child: Text(
        _managing ? l.shelfDone : l.shelfManage,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w400),
      ),
    );
    final controls = Text(
      summary,
      key: const ValueKey('shelf-controls'),
      style: TextStyle(fontSize: 10, height: 1.4, color: c.onSurfaceVariant),
    );

    return PopScope(
      canPop: !active,
      child: Scaffold(
        appBar: AppBar(
          key: const ValueKey('shelf-header'),
          toolbarHeight: 52,
          centerTitle: editTitle,
          backgroundColor: c.surface,
          foregroundColor: c.onSurface,
          titleSpacing: 0,
          leadingWidth: _managing && !local ? 64 : 48,
          leading: _managing && !local
              ? TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: c.primary,
                  ),
                  key: const ValueKey('shelf-exit'),
                  onPressed: active ? null : () => _manage(false),
                  child: Text(
                    l.cancel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                )
              : IconButton(
                  tooltip: l.back,
                  onPressed: active ? null : _back,
                  icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                ),
          title: Text(
            _managing && !local
                ? l.shelfSelected(picked.length.toString())
                : l.shelfTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: editTitle ? 15 : 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            if (_managing && selectable.isNotEmpty)
              TextButton(
                key: const ValueKey('shelf-all'),
                style: TextButton.styleFrom(
                  foregroundColor: c.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onPressed: active || remaining.isNotEmpty
                    ? null
                    : () => setState(
                        () => _selected.addAll(selectable.map((e) => e.key)),
                      ),
                child: Text(
                  l.shelfSelectAll,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              )
            else if (!_managing && !local && !guest)
              IconButton(
                key: const ValueKey('shelf-filter'),
                tooltip: l.shelfFilter,
                onPressed: active ? null : _filter,
                icon: const AppGlyphIcon(AppGlyph.slidersHorizontal, size: 22),
              ),
          ],
        ),
        body: Column(
          children: [
            if (guest)
              tabs
            else if (compact)
              // The trailing action has its own 48 px target beside the tab strip.
              Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 68),
                        child: tabs,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 84),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 32),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: controls,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (showManage)
                    Positioned(
                      bottom: 0,
                      right: 16,
                      child: SizedBox(width: 56, child: manage),
                    ),
                ],
              )
            else ...[
              tabs,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: controls),
                    if (showManage) manage,
                  ],
                ),
              ),
            ],
            if (_managing && results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    ShelfNotice(
                      l.shelfResult(
                        (results.length - remaining.length).toString(),
                        remaining.length.toString(),
                      ),
                      warning: remaining.isNotEmpty,
                    ),
                    if (uncertain)
                      Text(
                        l.shelfPendingHint,
                        style: TextStyle(
                          fontSize: 10,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(child: rows.isEmpty ? status() : list()),
          ],
        ),
        bottomNavigationBar: Container(
          key: const ValueKey('shelf-bottom'),
          color: c.surface,
          padding: EdgeInsets.fromLTRB(
            16,
            showBatch ? 6 : 0,
            16,
            MediaQuery.paddingOf(context).bottom,
          ),
          child: showBatch
              ? ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: remaining.isNotEmpty
                      ? Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                style: CollectionStyle.button(
                                  context,
                                  secondary: true,
                                  size: 12,
                                ),
                                key: const ValueKey('shelf-results-done'),
                                onPressed: active ? null : () => _manage(false),
                                child: Text(l.shelfDone),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                style: CollectionStyle.button(
                                  context,
                                  size: 12,
                                ),
                                key: const ValueKey('shelf-retry-failed'),
                                onPressed: active
                                    ? null
                                    : () => _remove(
                                        ref
                                            .read(shelfBatchProvider.notifier)
                                            .pendingEntries
                                            .where(
                                              (e) => remaining.contains(e.key),
                                            )
                                            .toList(),
                                        retry: true,
                                      ),
                                child: Text(
                                  uncertain
                                      ? l.shelfVerify
                                      : l.shelfRetryFailed,
                                ),
                              ),
                            ),
                          ],
                        )
                      : FilledButton(
                          key: const ValueKey('shelf-remove'),
                          onPressed: active || picked.isEmpty
                              ? null
                              : () => _remove(picked),
                          style:
                              CollectionStyle.button(
                                context,
                                destructive: true,
                                size: local ? 14 : 12,
                              ).copyWith(
                                backgroundColor: _confirming
                                    ? WidgetStatePropertyAll(
                                        CollectionStyle.danger(context),
                                      )
                                    : null,
                                foregroundColor: _confirming
                                    ? const WidgetStatePropertyAll(Colors.white)
                                    : null,
                              ),
                          child: Text(
                            batch.busy
                                ? l.shelfBusy
                                : local
                                ? l.shelfRemoveLocal(picked.length.toString())
                                : l.shelfRemoveWatch(picked.length.toString()),
                          ),
                        ),
                )
              : SizedBox(
                  height: large ? 40 : 23,
                  child: Center(
                    child: Text(
                      local
                          ? l.shelfLocalFooter
                          : guest || rows.isEmpty
                          ? ''
                          : l.shelfLoaded(rows.length.toString()),
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

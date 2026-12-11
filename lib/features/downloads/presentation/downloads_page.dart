import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/page_header.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_cleanup_sheet.dart';
import 'download_confirmation_dialog.dart';
import 'download_empty_state.dart';
import 'download_offline_state.dart';
import 'download_missing_dialog.dart';
import 'download_job_row.dart';
import 'download_labels.dart';
import 'download_management_components.dart';
import 'download_scope_guard.dart';
import 'download_settings_page.dart';

class DownloadsPage extends ConsumerStatefulWidget {
  const DownloadsPage({this.localOnly = false, super.key});
  final bool localOnly;
  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  DownloadTab? _tab;
  final _selected = <String>{};
  Set<String> _deleteFailures = {};
  bool _editing = false, _acting = false, _cacheCleanupFailed = false;
  int _operation = 0;

  @override
  void didUpdateWidget(covariant DownloadsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localOnly != widget.localOnly) {
      _operation++;
      _finishEditing();
      _acting = false;
      _tab = null;
    }
  }

  String _viewerLocation(String id) =>
      '/downloads/${Uri.encodeComponent(id)}/view${widget.localOnly ? '?offline=true' : ''}';

  bool _current(Object scope, int operation) =>
      mounted &&
      operation == _operation &&
      scope == ref.read(downloadActionScopeProvider);

  void _finishEditing() {
    _editing = false;
    _selected.clear();
  }

  void _back() {
    if (_editing) {
      setState(_finishEditing);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.localOnly ? '/home' : '/profile');
    }
  }

  bool get _enabled {
    final state = ref.read(downloadControllerProvider);
    return state.isReady && !state.isLoading && !state.isBusy && !_acting;
  }

  Future<bool> _confirm({
    required Object scope,
    required String title,
    required String message,
    required String confirm,
    bool destructive = false,
    bool guardCache = false,
    Object? cache,
    bool export = false,
    String? summary,
  }) async =>
      await showAppDialog<bool>(
        context: context,
        builder: (context) => DownloadScopeGuard(
          scope: scope,
          guardCache: guardCache,
          cacheIdentity: cache,
          child: DownloadConfirmationDialog(
            key: ValueKey(
              export ? 'download-export-dialog' : 'download-delete-dialog',
            ),
            icon: export ? AppGlyph.imagePlus : AppGlyph.trash,
            danger: destructive,
            minHeight: export ? 356 : 290,
            summary: summary,
            note: export
                ? context.l10n.downloadExportPermissionNote
                : context.l10n.downloadDeleteNote,
            title: title,
            message: message,
            actions: [
              DownloadDialogAction(
                onPressed: () => Navigator.pop(context, false),
                label: context.l10n.cancel,
              ),
              DownloadDialogAction(
                key: const ValueKey('download-dialog-confirm'),
                onPressed: () => Navigator.pop(context, true),
                primary: true,
                danger: destructive,
                label: confirm,
              ),
            ],
          ),
        ),
      ) ??
      false;

  Future<void> _delete(Set<String> ids, {bool clearImages = false}) async {
    if (!_enabled) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = ++_operation;
    final cache = ref.read(imageCacheServiceProvider);
    final clearCache = ref.read(clearImageCacheProvider);
    setState(() => _acting = true);
    try {
      await _performDelete(
        ids,
        scope: scope,
        operation: operation,
        clearImages: clearImages,
        cache: cache,
        clearCache: clearCache,
      );
    } finally {
      if (_current(scope, operation)) setState(() => _acting = false);
    }
  }

  Future<void> _performDelete(
    Set<String> ids, {
    required Object scope,
    required int operation,
    required bool clearImages,
    required Object? cache,
    required Future<void> Function() clearCache,
    DownloadCleanupSelection? cleanup,
  }) async {
    final jobs = ref
        .read(downloadControllerProvider)
        .jobs
        .where((job) => ids.contains(job.id) && (cleanup?.accepts(job) ?? true))
        .toList();
    if (jobs.isEmpty && !clearImages) return;
    final s = context.l10n;
    final confirmed = await _confirm(
      scope: scope,
      title: clearImages ? s.downloadsPageTitle : s.downloadsPageTitle2,
      message: s.downloadsPageContent3(
        jobs.isEmpty
            ? ''
            : s.downloadsPageContent(
                '${jobs.length}',
                downloadBytes(jobs.fold(0, (sum, j) => sum + j.byteCount)),
              ),
        clearImages ? s.downloadsPageContent2 : '',
      ),
      confirm: clearImages ? s.downloadsPageChild : s.downloadsPageChild2,
      destructive: true,
      guardCache: clearImages,
      cache: cache,
    );
    if (!_current(scope, operation) ||
        !confirmed ||
        (clearImages &&
            !identical(cache, ref.read(imageCacheServiceProvider)))) {
      return;
    }
    final acceptedIds = ref
        .read(downloadControllerProvider)
        .jobs
        .where(
          (job) =>
              jobs.any((j) => j.id == job.id) &&
              (cleanup?.accepts(job) ?? true),
        )
        .map((j) => j.id)
        .toSet();
    final result = await ref
        .read(downloadControllerProvider.notifier)
        .deleteJobs(acceptedIds);
    if (!_current(scope, operation)) return;
    var cacheFailed = false;
    if (clearImages) {
      if (!identical(cache, ref.read(imageCacheServiceProvider))) {
        cacheFailed = true;
      } else {
        try {
          await clearCache();
        } catch (_) {
          cacheFailed = true;
        }
      }
    }
    if (!_current(scope, operation)) return;
    final remaining = ref.read(downloadControllerProvider).jobs;
    final failed = acceptedIds.difference(result.succeeded)
      ..retainAll(remaining.map((j) => j.id));
    setState(() {
      if (clearImages) _cacheCleanupFailed = cacheFailed;
      _deleteFailures = _deleteFailures.difference(ids)..addAll(failed);
      _selected.removeAll(result.succeeded);
      if (failed.isNotEmpty) {
        _tab = downloadTabFor(
          remaining.firstWhere((j) => failed.contains(j.id)),
        );
        _editing = true;
        _selected.addAll(
          failed.where(
            (id) =>
                remaining.any((j) => j.id == id && downloadTabFor(j) == _tab),
          ),
        );
      } else if (_selected.isEmpty) {
        _finishEditing();
      }
    });
  }

  Future<void> _export() async {
    if (!_enabled || _selected.isEmpty) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = ++_operation;
    final ids = Set<String>.of(_selected);
    final s = context.l10n;
    setState(() => _acting = true);
    try {
      final confirmed = await _confirm(
        scope: scope,
        title: s.downloadExportTitle,
        message: s.downloadExportBody('${ids.length}'),
        confirm: s.downloadsPageChild3,
        export: true,
        summary: s.downloadSelectionSummary(
          '${ids.length}',
          downloadBytes(
            ref
                .read(downloadControllerProvider)
                .jobs
                .where((j) => ids.contains(j.id))
                .fold(0, (sum, j) => sum + j.byteCount),
          ),
        ),
      );
      if (!_current(scope, operation) || !confirmed) return;
      final result = await ref
          .read(downloadControllerProvider.notifier)
          .exportJobs(ids);
      if (!_current(scope, operation)) return;
      setState(() {
        _selected.removeAll(result.succeeded);
        if (_selected.isEmpty) _finishEditing();
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.succeeded.containsAll(ids)
                  ? s.downloadsPageContent5
                  : s.downloadsPageContent6,
            ),
          ),
        );
    } finally {
      if (_current(scope, operation)) setState(() => _acting = false);
    }
  }

  Future<void> _cleanup() async {
    if (!_enabled) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = ++_operation;
    final cache = ref.read(imageCacheServiceProvider);
    final clearCache = ref.read(clearImageCacheProvider);
    final jobs = ref.read(downloadControllerProvider).jobs;
    setState(() => _acting = true);
    try {
      final selection = await showAppBottomSheet<DownloadCleanupSelection>(
        context: context,
        backgroundColor: Colors.transparent,
        showDragHandle: false,
        builder: (_) => DownloadScopeGuard(
          scope: scope,
          guardCache: true,
          cacheIdentity: cache,
          child: DownloadCleanupSheet(jobs: jobs),
        ),
      );
      if (!_current(scope, operation) ||
          selection == null ||
          !identical(cache, ref.read(imageCacheServiceProvider))) {
        return;
      }
      await _performDelete(
        selection.ids,
        scope: scope,
        operation: operation,
        clearImages: selection.clearImages,
        cache: cache,
        clearCache: clearCache,
        cleanup: selection,
      );
    } finally {
      if (_current(scope, operation)) setState(() => _acting = false);
    }
  }

  Future<void> _all({required bool retry}) async {
    if (!_enabled || (retry && widget.localOnly)) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = ++_operation;
    final controller = ref.read(downloadControllerProvider.notifier);
    final jobs = ref
        .read(downloadControllerProvider)
        .jobs
        .where(
          (j) =>
              j.kind == DownloadKind.images &&
              (retry
                  ? downloadTabFor(j) == DownloadTab.failed && j.hasFailures
                  : j.hasActivePages),
        )
        .toList();
    setState(() => _acting = true);
    try {
      for (final job in jobs) {
        if (!_current(scope, operation)) return;
        if (retry) {
          await controller.retry(job.id);
        } else {
          await controller.pause(job.id);
        }
      }
    } finally {
      if (_current(scope, operation)) setState(() => _acting = false);
    }
  }

  Future<void> _open(DownloadJob snapshot) async {
    if (!_enabled) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = ++_operation;
    final controller = ref.read(downloadControllerProvider.notifier);
    final manager = ref.read(downloadManagerProvider);
    setState(() => _acting = true);
    try {
      final pages = await controller.openJob(snapshot.id);
      if (!mounted || !_current(scope, operation)) return;
      // The manager result is current even before its async stream repaints UI.
      final job = manager?.state.jobs
          .where((j) => j.id == snapshot.id)
          .firstOrNull;
      if (job == null) return;
      if (job.pages.any((p) => p.status == DownloadPageStatus.missing)) {
        final action = await showAppDialog<MissingDownloadAction>(
          context: context,
          builder: (_) => DownloadScopeGuard(
            scope: scope,
            child: DownloadMissingDialog(
              job: job,
              availablePages: pages.length,
              allowNetworkActions: !widget.localOnly,
            ),
          ),
        );
        if (!mounted || !_current(scope, operation)) return;
        switch (action) {
          case MissingDownloadAction.remove:
            final removed = await controller.removeMissingRecord(job.id);
            if (!removed && _current(scope, operation)) {
              setState(() => _tab = DownloadTab.failed);
            }
          case MissingDownloadAction.retry:
            if (widget.localOnly) return;
            if (job.kind == DownloadKind.animationGif) {
              context.push(
                '/artworks/${Uri.encodeComponent(job.artworkId)}/ugoira',
              );
            } else {
              await controller.retry(job.id);
              if (_current(scope, operation)) {
                setState(() => _tab = DownloadTab.active);
              }
            }
          case MissingDownloadAction.openAvailable:
            context.push(_viewerLocation(job.id));
          case null:
            break;
        }
      } else if (pages.isNotEmpty) {
        context.push(_viewerLocation(job.id));
      }
    } finally {
      if (_current(scope, operation)) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(downloadActionScopeProvider, (_, _) {
      _operation++;
      setState(() {
        _finishEditing();
        _acting = false;
        _cacheCleanupFailed = false;
        _deleteFailures = {};
        _tab = null;
      });
    });
    final s = context.l10n;
    final state = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final scope = ref.watch(downloadActionScopeProvider);
    final tab =
        _tab ??
        (!widget.localOnly &&
                state.jobs.any((j) => downloadTabFor(j) == DownloadTab.active)
            ? DownloadTab.active
            : DownloadTab.completed);
    if (!state.isLoading) _tab = tab;
    final visible = state.jobs.where((j) => downloadTabFor(j) == tab).toList();
    final offlineEmpty =
        widget.localOnly &&
        state.isReady &&
        !state.isLoading &&
        !state.jobs.any((j) => j.completedPages > 0);
    final busy = !_enabled;
    final visibleIds = visible.map((j) => j.id).toSet();
    if (!state.isBusy && !_acting) _selected.retainAll(visibleIds);
    final canExport =
        _selected.isNotEmpty &&
        state.jobs
            .where((j) => _selected.contains(j.id))
            .every((j) => j.isCompleted);
    final now = ref.read(downloadDisplayClockProvider)().toLocal();
    String group(DownloadJob job) {
      if (tab == DownloadTab.active) {
        return job.hasActivePages
            ? s.downloadLabelsDownloadStatusLabel3
            : s.downloadManagePaused;
      }
      if (tab == DownloadTab.failed) return s.downloadsPageTabLabel;
      final date = job.createdAt.toLocal();
      return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day
          ? s.downloadManageToday
          : s.downloadManageEarlier;
    }

    final grouped = <String, List<DownloadJob>>{};
    for (final job in visible) {
      grouped.putIfAbsent(group(job), () => []).add(job);
    }
    final rows = <Widget>[];
    for (final entry in grouped.entries) {
      rows.add(DownloadGroupLabel(entry.key));
      for (final job in entry.value) {
        rows.add(
          DownloadJobRow(
            key: ValueKey('download-row-${job.id}'),
            job: job,
            editing: _editing,
            selected: _selected.contains(job.id),
            onOpen: () => _open(job),
            enabled: !busy,
            localOnly: widget.localOnly,
            onSelect: () => setState(() {
              if (!_selected.remove(job.id)) _selected.add(job.id);
            }),
            onDelete: () => _delete({job.id}),
          ),
        );
      }
    }
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_finishEditing);
      },
      child: Scaffold(
        appBar: AppBar(
          key: const ValueKey('downloads-header'),
          toolbarHeight: 52,
          titleSpacing: 0,
          leadingWidth: _editing ? 64 : 48,
          leading: _editing
              ? DownloadTextAction(
                  label: s.cancel,
                  onPressed: busy ? null : () => setState(_finishEditing),
                )
              : IconButton(
                  tooltip: s.back,
                  onPressed: _back,
                  icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                ),
          centerTitle: _editing,
          title: Text(
            _editing
                ? s.bookmarksPageTitle2('${_selected.length}')
                : s.downloads,
            style: downloadText(
              context,
              _editing ? 15 : 17,
              weight: FontWeight.w600,
            ),
          ),
          actions: [
            if (_editing)
              DownloadTextAction(
                label: s.bookmarksPageChild2,
                onPressed: busy
                    ? null
                    : () => setState(() => _selected.addAll(visibleIds)),
              )
            else if (!offlineEmpty)
              IconButton(
                tooltip: s.downloadSettingsPageTitle,
                onPressed: busy ? null : () => showDownloadSettings(context),
                icon: const AppGlyphIcon(AppGlyph.sliders, size: 20),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: () async {
              if (!_acting) await controller.refresh();
            },
            child: CustomScrollView(
              key: PageStorageKey(('downloads', scope, tab)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (offlineEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: DownloadOfflineEmpty(onBack: _back),
                  ),
                if (!offlineEmpty) ...[
                  if (widget.localOnly)
                    const SliverToBoxAdapter(child: DownloadOfflineNotice())
                  else
                    SliverToBoxAdapter(
                      child: DownloadStorageCard(
                        state: state,
                        onCleanup: busy ? null : _cleanup,
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: DownloadTabs(
                      selected: tab,
                      jobs: state.jobs,
                      onChanged: _acting
                          ? null
                          : (value) => setState(() {
                              _tab = value;
                              _finishEditing();
                            }),
                    ),
                  ),
                  if (state.isLoading || state.isBusy)
                    const SliverToBoxAdapter(child: LinearProgressIndicator()),
                  if (state.error case final error?)
                    SliverToBoxAdapter(
                      child: ListTile(
                        title: Text(
                          downloadFailureLabel(error),
                          style: downloadText(context, 11),
                        ),
                        trailing: IconButton(
                          tooltip: s.downloadsPageTooltip,
                          onPressed: controller.dismissError,
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                  if (state.exportTotal > 0)
                    SliverToBoxAdapter(
                      child: DownloadGroupLabel(
                        s.downloadsPageChild5(
                          '${state.exportCompleted}',
                          '${state.exportTotal}',
                        ),
                      ),
                    ),
                  if (_deleteFailures.isNotEmpty)
                    SliverToBoxAdapter(
                      child: ListTile(
                        title: Text(
                          s.storageCleanFailed,
                          style: downloadText(context, 11),
                        ),
                        trailing: DownloadTextAction(
                          key: const ValueKey('downloads-retry-delete'),
                          label: s.retry,
                          onPressed: busy
                              ? null
                              : () => _delete(Set.of(_deleteFailures)),
                        ),
                      ),
                    ),
                  if (_cacheCleanupFailed)
                    SliverToBoxAdapter(
                      child: ListTile(
                        title: Text(
                          s.downloadsPageChild8,
                          style: downloadText(context, 11),
                        ),
                        trailing: DownloadTextAction(
                          key: const ValueKey('downloads-retry-cache'),
                          label: s.retry,
                          onPressed: busy
                              ? null
                              : () => _delete({}, clearImages: true),
                        ),
                      ),
                    ),
                  // The retained summary keeps row positions stable while editing.
                  if (state.jobs.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        key: const ValueKey('downloads-summary'),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.localOnly && tab == DownloadTab.completed
                                    ? s.downloadOfflineSummary
                                    : s.downloadsPageChild6(
                                        '${visible.length}',
                                        downloadBytes(
                                          visible.fold(
                                            0,
                                            (sum, j) => sum + j.byteCount,
                                          ),
                                        ),
                                      ),
                                style: downloadText(
                                  context,
                                  10,
                                  secondary: true,
                                ),
                              ),
                            ),
                            if (!_editing) ...[
                              if (tab != DownloadTab.completed &&
                                  !(widget.localOnly &&
                                      tab == DownloadTab.failed))
                                DownloadTextAction(
                                  key: const ValueKey('downloads-all'),
                                  label: tab == DownloadTab.active
                                      ? s.downloadManagePauseAll
                                      : s.downloadManageRetryAll,
                                  onPressed:
                                      busy ||
                                          !visible.any(
                                            (j) =>
                                                j.kind == DownloadKind.images &&
                                                (tab == DownloadTab.active
                                                    ? j.hasActivePages
                                                    : j.hasFailures),
                                          )
                                      ? null
                                      : () => _all(
                                          retry: tab == DownloadTab.failed,
                                        ),
                                ),
                              DownloadTextAction(
                                key: const ValueKey('downloads-edit'),
                                label: s.downloadsPageChild7,
                                onPressed: busy || visible.isEmpty
                                    ? null
                                    : () => setState(() => _editing = true),
                              ),
                            ] else
                              const SizedBox(height: 48),
                          ],
                        ),
                      ),
                    ),
                  if ((tab == DownloadTab.failed ||
                          (widget.localOnly && tab == DownloadTab.active)) &&
                      visible.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: DownloadInsetPanel(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              widget.localOnly
                                  ? s.downloadOfflineTransfers
                                  : s.downloadManageRetryHint,
                              style: downloadText(context, 10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (visible.isEmpty && !state.isLoading)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: state.jobs.isEmpty && state.isReady
                          ? const DownloadEmptyState()
                          : PageMessage(
                              title: switch (tab) {
                                DownloadTab.active => s.downloadsPageTitle4,
                                DownloadTab.completed => s.downloadsPageTitle5,
                                DownloadTab.failed => s.downloadsPageTitle6,
                              },
                              icon: Icons.download_outlined,
                            ),
                    )
                  else
                    SliverList.list(children: rows),
                  if (tab == DownloadTab.active && state.preferences.wifiOnly)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: DownloadInsetPanel(
                          child: ListTile(
                            leading: const AppGlyphIcon(AppGlyph.wifi),
                            title: Text(
                              s.downloadSettingsPageTitle2,
                              style: downloadText(context, 11),
                            ),
                            subtitle: Text(
                              s.downloadSettingsPageSubtitle,
                              style: downloadText(context, 9),
                            ),
                            trailing: DownloadTextAction(
                              label: s.downloadSettingsPageTitle,
                              onPressed: busy
                                  ? null
                                  : () => showDownloadSettings(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: !_editing
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  key: const ValueKey('downloads-edit-actions'),
                  padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
                  child: DownloadEditActions(
                    selectedCount: _selected.length,
                    onExport: busy || !canExport ? null : _export,
                    onDelete: busy || _selected.isEmpty
                        ? null
                        : () => _delete(Set.of(_selected)),
                  ),
                ),
              ),
      ),
    );
  }
}

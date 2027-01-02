import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import 'demo_queue_page.dart';
import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/page_header.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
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

class _DownloadsPageState extends ConsumerState<DownloadsPage>
    with WidgetsBindingObserver {
  DownloadTab? _tab;
  final _selected = <String>{};
  final _failureDetailsTargetKey = GlobalKey();
  String? _failureDetailsJobId;
  Object? _failureDetailsScope;
  Set<String> _deleteFailures = {};
  bool _editing = false, _acting = false;
  _DownloadCacheBinding? _cacheRetry;
  int _operation = 0;
  int? _modalOperation, _exportOperation;
  DownloadController? _operationController, _viewController;
  int? _operationGeneration, _viewGeneration;
  Object _session = Object();
  bool _resumed = true;
  String? _exportMessage;

  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _resumed = state == AppLifecycleState.resumed;
      if (!_resumed) _invalidateOperation();
    });
  }

  void _invalidateOperation() {
    _operation++;
    _session = Object();
    _acting = false;
    _modalOperation = null;
    _exportOperation = null;
    _operationController = null;
    _exportMessage = null;
  }

  int _begin() {
    final controller = ref.read(downloadControllerProvider.notifier);
    setState(() {
      _operation++;
      _session = Object();
      _operationController = controller;
      _operationGeneration = controller.generation;
      _acting = true;
      _exportMessage = null;
    });
    return _operation;
  }

  void _finish(int operation) {
    if (!mounted || operation != _operation) return;
    setState(() {
      _acting = false;
      _exportOperation = null;
      if (_modalOperation == operation) _modalOperation = null;
    });
  }

  void _changeSelection(VoidCallback change) {
    setState(() {
      _session = Object();
      _exportMessage = null;
      change();
    });
  }

  @override
  void didUpdateWidget(covariant DownloadsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localOnly != widget.localOnly) {
      _invalidateOperation();
      _finishEditing();
      _acting = false;
      _tab = null;
    }
  }

  String _viewerLocation(String id) =>
      '/downloads/${Uri.encodeComponent(id)}/view${widget.localOnly ? '?offline=true' : ''}';

  bool _current(Object scope, int operation, {bool requirePage = true}) =>
      mounted &&
      _resumed &&
      operation == _operation &&
      scope == ref.read(downloadActionScopeProvider) &&
      identical(
        _operationController,
        ref.read(downloadControllerProvider.notifier),
      ) &&
      _operationGeneration == _operationController?.generation &&
      (!requirePage || _active);

  void _finishEditing() {
    _session = Object();
    _editing = false;
    _selected.clear();
    _failureDetailsJobId = null;
    _failureDetailsScope = null;
  }

  void _toggleFailureDetails(String jobId, Object scope) {
    final collapse =
        _failureDetailsJobId == jobId && _failureDetailsScope == scope;
    setState(() {
      _failureDetailsJobId = collapse ? null : jobId;
      _failureDetailsScope = collapse ? null : scope;
    });
    if (collapse) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _failureDetailsTargetKey.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.42,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  void _back() {
    if (!_active) return;
    _invalidateOperation();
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
    return _active &&
        state.isReady &&
        !state.isLoading &&
        !state.isBusy &&
        !_acting;
  }

  Future<bool> _confirm({
    required Object scope,
    required int operation,
    required String title,
    required String message,
    required String confirm,
    bool destructive = false,
    bool guardCache = false,
    Object? cache,
    bool Function()? cacheCurrent,
    bool export = false,
    String? summary,
  }) async {
    var submitted = false;
    _modalOperation = operation;
    try {
      return await showAppDialog<bool>(
            context: context,
            useSafeArea: !export,
            barrierColor: export
                ? ArtworkActionTheme.scrim(context)
                : DownloadStyle.scrim(context),
            builder: (context) => DownloadScopeGuard(
              scope: scope,
              guardCache: guardCache,
              cacheIdentity: cache,
              expireOnCover: true,
              isValid: () =>
                  _current(scope, operation, requirePage: false) &&
                  (cacheCurrent?.call() ?? true),
              child: Builder(
                builder: (dialogContext) {
                  void close(bool accepted) {
                    if (submitted ||
                        !dialogContext.mounted ||
                        ModalRoute.of(dialogContext)?.isCurrent != true ||
                        !_current(scope, operation, requirePage: false) ||
                        !(cacheCurrent?.call() ?? true)) {
                      return;
                    }
                    final state = ref.read(downloadControllerProvider);
                    if (accepted &&
                        (!state.isReady || state.isLoading || state.isBusy)) {
                      return;
                    }
                    submitted = true;
                    Navigator.pop(dialogContext, accepted);
                  }

                  return DownloadConfirmationDialog(
                    key: ValueKey(
                      export
                          ? 'download-export-dialog'
                          : 'download-delete-dialog',
                    ),
                    icon: export ? AppGlyph.imagePlus : AppGlyph.trashOutline,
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
                        key: const ValueKey('download-dialog-cancel'),
                        onPressed: () => close(false),
                        label: context.l10n.cancel,
                      ),
                      DownloadDialogAction(
                        key: const ValueKey('download-dialog-confirm'),
                        onPressed: () => close(true),
                        primary: true,
                        danger: destructive,
                        label: confirm,
                      ),
                    ],
                  );
                },
              ),
            ),
          ) ??
          false;
    } finally {
      if (_modalOperation == operation) _modalOperation = null;
    }
  }

  Future<void> _delete(
    Set<String> ids, {
    bool clearImages = false,
    _DownloadCacheBinding? retryCache,
  }) async {
    if (!_enabled) return;
    if (retryCache != null &&
        (!identical(retryCache, _cacheRetry) || !retryCache.matches(ref))) {
      return;
    }
    final scope = ref.read(downloadActionScopeProvider);
    final operation = _begin();
    final cache = retryCache ?? _DownloadCacheBinding(ref);
    try {
      await _performDelete(
        ids,
        scope: scope,
        operation: operation,
        clearImages: clearImages,
        cache: cache,
      );
    } finally {
      _finish(operation);
    }
  }

  Future<void> _performDelete(
    Set<String> ids, {
    required Object scope,
    required int operation,
    required bool clearImages,
    required _DownloadCacheBinding cache,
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
      operation: operation,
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
      cache: cache.service,
      cacheCurrent: clearImages ? () => cache.matches(ref) : null,
    );
    if (!_current(scope, operation) ||
        !confirmed ||
        (clearImages && !cache.matches(ref))) {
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
    final result = await _operationController!.deleteJobs(acceptedIds);
    if (!_current(scope, operation)) return;
    var cacheFailed = false;
    if (clearImages) {
      if (!cache.matches(ref)) {
        cacheFailed = true;
      } else {
        try {
          await cache.clear();
        } catch (_) {
          cacheFailed = true;
        }
        if (!_current(scope, operation)) return;
        if (!cache.matches(ref, allowOwnReset: true)) cacheFailed = true;
      }
    }
    if (!_current(scope, operation)) return;
    final remaining = ref.read(downloadControllerProvider).jobs;
    final failed = acceptedIds.difference(result.succeeded)
      ..retainAll(remaining.map((j) => j.id));
    setState(() {
      if (clearImages) _cacheRetry = cacheFailed ? cache : null;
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

  String _exportResultMessage(
    AppLocalizations s,
    Set<String> accepted,
    DownloadBatchResult result,
  ) {
    if (result.succeeded.containsAll(accepted)) return s.downloadsPageContent5;
    if (result.succeeded.isNotEmpty) return s.downloadsPageContent6;
    final failures = result.failures.values;
    final first = failures.firstOrNull;
    if (first == null || failures.any((item) => item.kind != first.kind)) {
      return s.failureOperation;
    }
    if (first.kind == DownloadFailureKind.permissionDenied) {
      return s.downloadExportPermissionDenied;
    }
    return downloadFailureLabel(first);
  }

  Future<void> _export(Set<String> selection) async {
    if (!_enabled || selection.isEmpty) return;
    final scope = ref.read(downloadActionScopeProvider);
    final ids = ref
        .read(downloadControllerProvider)
        .jobs
        .where((job) => selection.contains(job.id) && job.isCompleted)
        .map((job) => job.id)
        .toSet();
    if (ids.isEmpty) return;
    final operation = _begin();
    final controller = _operationController!;
    final s = context.l10n;
    try {
      final confirmed = await _confirm(
        scope: scope,
        operation: operation,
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
      final accepted = ref
          .read(downloadControllerProvider)
          .jobs
          .where((job) => ids.contains(job.id) && job.isCompleted)
          .map((job) => job.id)
          .toSet();
      if (accepted.isEmpty) return;
      setState(() => _exportOperation = operation);
      final result = await controller.exportJobs(accepted);
      if (!_current(scope, operation)) return;
      setState(() {
        _selected.removeAll(result.succeeded);
        if (_selected.isEmpty) _finishEditing();
        _exportMessage = _exportResultMessage(s, accepted, result);
      });
    } finally {
      _finish(operation);
    }
  }

  Future<void> _cleanup() async {
    if (!_enabled) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = _begin();
    final cache = _DownloadCacheBinding(ref);
    final jobs = ref.read(downloadControllerProvider).jobs;
    try {
      _modalOperation = operation;
      final selection = await showAppBottomSheet<DownloadCleanupSelection>(
        context: context,
        barrierColor: DownloadStyle.scrim(context),
        backgroundColor: Colors.transparent,
        showDragHandle: false,
        builder: (_) => DownloadScopeGuard(
          scope: scope,
          guardCache: true,
          expireOnCover: true,
          cacheIdentity: cache.service,
          isValid: () =>
              _current(scope, operation, requirePage: false) &&
              cache.matches(ref),
          child: DownloadCleanupSheet(jobs: jobs),
        ),
      );
      if (_modalOperation == operation) _modalOperation = null;
      if (!_current(scope, operation) ||
          selection == null ||
          !cache.matches(ref)) {
        return;
      }
      await _performDelete(
        selection.ids,
        scope: scope,
        operation: operation,
        clearImages: selection.clearImages,
        cache: cache,
        cleanup: selection,
      );
    } finally {
      _finish(operation);
    }
  }

  Future<void> _all({required bool retry}) async {
    if (!_enabled || (retry && widget.localOnly)) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = _begin();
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
      _finish(operation);
    }
  }

  Future<void> _open(DownloadJob snapshot) async {
    if (!_enabled) return;
    final scope = ref.read(downloadActionScopeProvider);
    final operation = _begin();
    final controller = ref.read(downloadControllerProvider.notifier);
    final manager = ref.read(downloadManagerProvider);
    try {
      final pages = await controller.openJob(snapshot.id);
      if (!mounted || !_current(scope, operation)) return;
      // The manager result is current even before its async stream repaints UI.
      final job = manager?.state.jobs
          .where((j) => j.id == snapshot.id)
          .firstOrNull;
      if (job == null) return;
      if (job.pages.any((p) => p.status == DownloadPageStatus.missing)) {
        var submitted = false;
        // Jobs are immutable. A changed page, file reference or task invalidates
        // the choices offered by this particular preflight. Read the manager
        // directly so a queued stream repaint cannot admit an old callback.
        bool validMissing({bool accepting = false}) {
          if (!_current(scope, operation, requirePage: false)) return false;
          final state = manager?.state;
          return manager?.isActive == true &&
              state != null &&
              identical(
                state.jobs.where((j) => j.id == job.id).firstOrNull,
                job,
              ) &&
              (!accepting ||
                  (state.isReady && !state.isLoading && !state.isBusy));
        }

        _modalOperation = operation;
        final action = await showAppDialog<MissingDownloadAction>(
          context: context,
          useSafeArea: false,
          barrierColor: ArtworkActionTheme.scrim(context),
          builder: (dialogContext) => DownloadScopeGuard(
            scope: scope,
            expireOnCover: true,
            isValid: validMissing,
            child: DownloadMissingDialog(
              job: job,
              availablePages: pages.length,
              allowNetworkActions: !widget.localOnly,
              onSelected: (action) {
                if (submitted ||
                    !dialogContext.mounted ||
                    ModalRoute.of(dialogContext)?.isCurrent != true ||
                    !validMissing(accepting: action != null)) {
                  return;
                }
                submitted = true;
                Navigator.pop(dialogContext, action);
              },
            ),
          ),
        );
        if (_modalOperation == operation) _modalOperation = null;
        if (!mounted ||
            !_current(scope, operation) ||
            !validMissing(accepting: true)) {
          return;
        }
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
      _finish(operation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (!current && _modalOperation != _operation) _invalidateOperation();
    ref.listen(downloadActionScopeProvider, (_, _) {
      setState(() {
        _invalidateOperation();
        _finishEditing();
        _cacheRetry = null;
        _deleteFailures = {};
        _tab = null;
      });
    });
    ref.listen(downloadControllerProvider, (_, _) {
      final controller = ref.read(downloadControllerProvider.notifier);
      if (_viewController != null &&
          (!identical(controller, _viewController) ||
              _viewGeneration != controller.generation)) {
        setState(() {
          _invalidateOperation();
          _finishEditing();
          _cacheRetry = null;
          _deleteFailures = {};
        });
      }
    });
    ref.watch(imageCacheServiceProvider);
    ref.watch(clearImageCacheProvider);
    final s = context.l10n;
    final state = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    _viewController = controller;
    _viewGeneration = controller.generation;
    final scope = ref.watch(downloadActionScopeProvider);
    final session = _session, generation = controller.generation;
    bool valid({bool busyAllowed = false}) =>
        mounted &&
        _active &&
        identical(session, _session) &&
        scope == ref.read(downloadActionScopeProvider) &&
        identical(controller, ref.read(downloadControllerProvider.notifier)) &&
        generation == controller.generation &&
        (busyAllowed || _enabled);
    VoidCallback guarded(VoidCallback action, {bool busyAllowed = false}) =>
        () {
          if (valid(busyAllowed: busyAllowed)) action();
        };
    final selectedIds = Set<String>.of(_selected);
    final retryIds = Set<String>.of(_deleteFailures);
    final cacheRetry = _cacheRetry;
    final tab =
        _tab ??
        (!widget.localOnly &&
                state.jobs.any((j) => downloadTabFor(j) == DownloadTab.active)
            ? DownloadTab.active
            : DownloadTab.completed);
    if (state.isReady) _tab = tab;
    final visible = state.jobs.where((j) => downloadTabFor(j) == tab).toList();
    final selectedFailureJob =
        !widget.localOnly &&
            !_editing &&
            tab == DownloadTab.failed &&
            _failureDetailsScope == scope
        ? visible
              .where((job) => job.id == _failureDetailsJobId && job.hasFailures)
              .firstOrNull
        : null;
    final offlineEmpty =
        widget.localOnly &&
        state.isReady &&
        !state.isLoading &&
        !state.jobs.any((j) => j.completedPages > 0);
    final busy = !_enabled;
    final initialRead = !state.isReady && state.jobs.isEmpty;
    final reading = state.isLoading || (!state.isReady && _acting);
    final canReload =
        !state.isReady &&
        !reading &&
        !state.isBusy &&
        ref.watch(downloadManagerProvider) != null;

    Future<void> refresh() async {
      if (!valid(busyAllowed: true)) return;
      final latest = ref.read(downloadControllerProvider);
      if (_acting || latest.isLoading || latest.isBusy) return;
      if (state.isReady && latest.isReady) {
        await controller.refresh();
        return;
      }
      // Recovery uses refresh's initialization path. Other operations still
      // require a ready manager. Lock immediately, before its first event.
      if (!canReload || latest.isReady) return;
      final operation = _begin();
      try {
        await controller.refresh();
      } finally {
        _finish(operation);
      }
    }

    final reload = canReload
        ? TextButton(
            key: const ValueKey('downloads-reload'),
            onPressed: refresh,
            child: Text(s.reload),
          )
        : null;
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
    String summary() {
      if (widget.localOnly && tab == DownloadTab.completed) {
        return s.downloadOfflineSummary;
      }
      final size = visible.fold<int>(0, (sum, j) => sum + j.byteCount);
      final count = '${visible.length}';
      if (tab == DownloadTab.failed) {
        final retryable = visible
            .expand((j) => j.pages)
            .where((p) => p.isRetryable)
            .length;
        if (retryable > 0 && selectedFailureJob == null) {
          return s.downloadFailureHeading(
            s.downloadsPageChild6(count, downloadBytes(size)),
            retryable,
          );
        }
      }
      if (tab == DownloadTab.active) {
        if (visible.any((job) => job.kind == DownloadKind.animationGif)) {
          return s.downloadsPageChild6(count, '—');
        }
        final moving = visible
            .expand((j) => j.pages)
            .where((p) => p.status == DownloadPageStatus.downloading)
            .toList();
        final known =
            moving.isNotEmpty &&
            moving.every((p) => p.speedBytesPerSecond != null);
        final received = visible
            .expand((j) => j.pages)
            .fold<int>(
              0,
              (n, p) =>
                  n +
                  (p.status == DownloadPageStatus.completed
                      ? p.byteCount
                      : p.receivedBytes),
            );
        final amount = s.downloadsPageChild6(count, downloadBytes(received));
        if (known) {
          final speed = moving.fold<double>(
            0,
            (n, p) => n + p.speedBytesPerSecond!,
          );
          return '$amount · ${downloadBytes(speed.round())}/s';
        }
        return amount;
      }
      return s.downloadsPageChild6(count, downloadBytes(size));
    }

    final rows = <Widget>[];
    for (final entry in grouped.entries) {
      rows.add(
        DownloadGroupLabel(
          tab == DownloadTab.completed
              ? entry.key
              : '${entry.key} · ${entry.value.length}',
        ),
      );
      for (final job in entry.value) {
        rows.add(
          DownloadJobRow(
            key: ValueKey('download-row-${job.id}'),
            job: job,
            editing: _editing,
            selected: _selected.contains(job.id),
            onOpen: guarded(() => _open(job)),
            enabled: !busy,
            localOnly: widget.localOnly,
            failureDetailsSelected:
                _failureDetailsJobId == job.id && _failureDetailsScope == scope,
            onFailureDetails: guarded(
              () => _toggleFailureDetails(job.id, scope),
            ),
            onSelect: guarded(
              () => _changeSelection(() {
                if (!_selected.remove(job.id)) _selected.add(job.id);
              }),
            ),
            onDelete: guarded(() => _delete({job.id})),
          ),
        );
      }
    }
    return ArtworkActionTheme(
      child: PopScope(
        canPop: !_editing,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _active) {
            setState(() {
              _invalidateOperation();
              _finishEditing();
            });
          }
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
                    size: 13,
                    onPressed: busy
                        ? null
                        : guarded(() => _changeSelection(_finishEditing)),
                  )
                : IconButton(
                    tooltip: s.back,
                    onPressed: guarded(_back, busyAllowed: true),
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
                weight: FontWeight.w500,
              ),
            ),
            actions: [
              if (!_editing && ref.watch(demoInteractionsProvider))
                IconButton(
                  key: const ValueKey('demo-queue-open'),
                  tooltip: s.sampleQueue,
                  icon: const Icon(Icons.offline_pin_outlined, size: 21),
                  onPressed: () => openSampleQueue(context),
                ),
              if (_editing && visible.isNotEmpty)
                DownloadTextAction(
                  label: s.bookmarksPageChild2,
                  size: 13,
                  onPressed: busy
                      ? null
                      : guarded(
                          () => _changeSelection(
                            () => _selected.addAll(visibleIds),
                          ),
                        ),
                )
              else if (!_editing && !offlineEmpty && state.isReady)
                IconButton(
                  tooltip: s.downloadSettingsPageTitle,
                  onPressed: busy
                      ? null
                      : guarded(() => showDownloadSettings(context)),
                  icon: widget.localOnly
                      ? const AppGlyphIcon(AppGlyph.settings2, size: 20)
                      : const AppGlyphIcon(
                          AppGlyph.slidersHorizontal,
                          size: 18,
                        ),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: refresh,
              child: CustomScrollView(
                key: PageStorageKey(('downloads', scope, tab)),
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (initialRead && reading)
                    const SliverToBoxAdapter(child: LinearProgressIndicator())
                  else if (initialRead)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: PageMessage(
                        title: s.storageUnavailable,
                        glyph: AppGlyph.circleAlert,
                        message: state.error == null
                            ? null
                            : downloadFailureLabel(state.error!),
                        action: reload,
                      ),
                    )
                  else if (offlineEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: DownloadOfflineEmpty(onBack: _back),
                    )
                  else ...[
                    if (widget.localOnly)
                      const SliverToBoxAdapter(child: DownloadOfflineNotice())
                    else
                      SliverToBoxAdapter(
                        child: DownloadStorageCard(
                          state: state,
                          onCleanup: busy ? null : guarded(_cleanup),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: DownloadTabs(
                        selected: tab,
                        jobs: state.jobs,
                        onChanged: _acting || reading || state.isBusy
                            ? null
                            : (value) {
                                if (!valid(busyAllowed: canReload)) return;
                                _changeSelection(() {
                                  _tab = value;
                                  _finishEditing();
                                });
                              },
                      ),
                    ),
                    if (reading || state.isBusy)
                      const SliverToBoxAdapter(
                        child: LinearProgressIndicator(),
                      ),
                    if (!reading && state.error != null)
                      SliverToBoxAdapter(
                        child: PageMessage(
                          placement: MessagePlacement.inline,
                          title: downloadFailureLabel(state.error!),
                          action:
                              reload ??
                              IconButton(
                                tooltip: s.downloadsPageTooltip,
                                onPressed: guarded(
                                  controller.dismissError,
                                  busyAllowed: true,
                                ),
                                icon: const Icon(Icons.close),
                              ),
                        ),
                      ),
                    if (_exportOperation == _operation && state.exportTotal > 0)
                      SliverToBoxAdapter(
                        child: DownloadGroupLabel(
                          s.downloadsPageChild5(
                            '${state.exportCompleted}',
                            '${state.exportTotal}',
                          ),
                        ),
                      ),
                    if (_exportMessage != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: AppNotice(
                            key: const ValueKey('downloads-export-result'),
                            message: _exportMessage!,
                          ),
                        ),
                      ),
                    if (_deleteFailures.isNotEmpty)
                      SliverToBoxAdapter(
                        child: ListTile(
                          title: Text(
                            s.downloadBatchDeleteFailed,
                            style: downloadText(context, 11),
                          ),
                          trailing: DownloadTextAction(
                            key: const ValueKey('downloads-retry-delete'),
                            label: s.retry,
                            onPressed: busy
                                ? null
                                : guarded(() => _delete(retryIds)),
                          ),
                        ),
                      ),
                    if (cacheRetry != null)
                      SliverToBoxAdapter(
                        child: ListTile(
                          title: Text(
                            cacheRetry.matches(ref)
                                ? s.storageCacheCleanupFailed
                                : s.cacheScopeExpired,
                            style: downloadText(context, 11),
                          ),
                          trailing: DownloadTextAction(
                            key: const ValueKey('downloads-retry-cache'),
                            label: s.retry,
                            onPressed: busy || !cacheRetry.matches(ref)
                                ? null
                                : guarded(
                                    () => _delete(
                                      {},
                                      clearImages: true,
                                      retryCache: cacheRetry,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    // The retained summary keeps row positions stable while editing.
                    if (visible.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          key: const ValueKey('downloads-summary'),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  summary(),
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
                                    size: 10,
                                    icon: tab == DownloadTab.active
                                        ? const Icon(
                                            Icons.pause_outlined,
                                            size: 13,
                                          )
                                        : const AppGlyphIcon(
                                            AppGlyph.refresh,
                                            size: 12,
                                          ),
                                    label: tab == DownloadTab.active
                                        ? s.downloadManagePauseAll
                                        : s.downloadManageRetryAll,
                                    onPressed:
                                        busy ||
                                            !visible.any(
                                              (j) =>
                                                  j.kind ==
                                                      DownloadKind.images &&
                                                  (tab == DownloadTab.active
                                                      ? j.hasActivePages
                                                      : j.hasFailures),
                                            )
                                        ? null
                                        : guarded(
                                            () => _all(
                                              retry: tab == DownloadTab.failed,
                                            ),
                                          ),
                                  ),
                                DownloadTextAction(
                                  key: const ValueKey('downloads-edit'),
                                  alignEnd: true,
                                  label: s.downloadsPageChild7,
                                  onPressed: busy
                                      ? null
                                      : guarded(
                                          () => _changeSelection(
                                            () => _editing = true,
                                          ),
                                        ),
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
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                          child: widget.localOnly
                              ? DownloadInsetPanel(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      s.downloadOfflineTransfers,
                                      style: downloadText(context, 10),
                                    ),
                                  ),
                                )
                              : DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: DownloadStyle.warningSurface(
                                      context,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 56,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Row(
                                        children: [
                                          AppGlyphIcon(
                                            AppGlyph.circleAlert,
                                            color: DownloadStyle.warning(
                                              context,
                                            ),
                                            size: 14,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              s.downloadManageRetryHint,
                                              style: downloadText(
                                                context,
                                                10,
                                                color: DownloadStyle.warning(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    if (visible.isEmpty &&
                        !state.isLoading &&
                        state.jobs.isEmpty &&
                        state.isReady)
                      const SliverToBoxAdapter(child: DownloadEmptyState())
                    else if (visible.isEmpty &&
                        !state.isLoading &&
                        state.isReady)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: PageMessage(
                          title: switch (tab) {
                            DownloadTab.active => s.downloadsPageTitle4,
                            DownloadTab.completed => s.downloadsPageTitle5,
                            DownloadTab.failed => s.downloadsPageTitle6,
                          },
                          glyph: AppGlyph.downloadOutline,
                        ),
                      )
                    else
                      SliverList.list(children: rows),
                    if (selectedFailureJob != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          key: _failureDetailsTargetKey,
                          padding: const EdgeInsets.only(top: 4),
                          child: DownloadFailureSummary(
                            key: ValueKey((scope, selectedFailureJob.id)),
                            job: selectedFailureJob,
                          ),
                        ),
                      ),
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
                                    : guarded(
                                        () => showDownloadSettings(context),
                                      ),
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
          bottomNavigationBar: !_editing || visible.isEmpty
              ? null
              : SafeArea(
                  top: false,
                  child: Padding(
                    key: const ValueKey('downloads-edit-actions'),
                    padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
                    child: DownloadEditActions(
                      selectedCount: _selected.length,
                      onExport: busy || !canExport
                          ? null
                          : guarded(() => _export(selectedIds)),
                      onDelete: busy || _selected.isEmpty
                          ? null
                          : guarded(() => _delete(selectedIds)),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DownloadCacheBinding {
  _DownloadCacheBinding(WidgetRef ref)
    : service = ref.read(imageCacheServiceProvider),
      clear = ref.read(clearImageCacheProvider),
      reset = ref.read(imageCacheResetProvider);
  Object? service;
  Future<void> Function() clear;
  ImageCacheReset? reset;
  bool matches(WidgetRef ref, {bool allowOwnReset = false}) {
    final current = ref.read(imageCacheServiceProvider);
    final action = ref.read(clearImageCacheProvider);
    if (identical(current, service) && identical(action, clear)) return true;
    final next = ref.read(imageCacheResetProvider);
    if (allowOwnReset &&
        !identical(next, reset) &&
        identical(next?.action, clear)) {
      service = current;
      clear = action;
      reset = next;
      return true;
    }
    return false;
  }
}

class DownloadFailureSummary extends StatefulWidget {
  const DownloadFailureSummary({required this.job, super.key});

  final DownloadJob job;

  @override
  State<DownloadFailureSummary> createState() => _DownloadFailureSummaryState();
}

class _DownloadFailureSummaryState extends State<DownloadFailureSummary> {
  bool _showAllPages = false;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final failed = widget.job.pages.where((page) => page.isRetryable).toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final visiblePages = _showAllPages ? failed : failed.take(3).toList();
    final failuresByKind = <DownloadFailureKind, DownloadFailure>{};
    for (final page in failed) {
      final failure = page.failure;
      if (failure != null) {
        failuresByKind.putIfAbsent(failure.kind, () => failure);
      }
    }
    final title = widget.job.title.isEmpty
        ? strings.untitledArtwork
        : widget.job.title;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DownloadGroupLabel(
          strings.downloadFailureHeading(title, failed.length),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DownloadInsetPanel(
            key: ValueKey('download-failure-detail-card-${widget.job.id}'),
            showShadow: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final page in visiblePages)
                    _DownloadFailurePageSummaryRow(
                      jobId: widget.job.id,
                      page: page,
                    ),
                  if (failed.length > 3)
                    Align(
                      child: TextButton(
                        key: ValueKey('download-failure-more-${widget.job.id}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: downloadText(context, 10),
                        ),
                        onPressed: () => setState(() {
                          _showAllPages = !_showAllPages;
                        }),
                        child: Text(
                          _showAllPages
                              ? strings.downloadFailureCollapseMorePages
                              : strings.downloadFailureMorePages(
                                  (failed.length - visiblePages.length)
                                      .toString(),
                                ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (failuresByKind.isNotEmpty) ...[
          DownloadGroupLabel(strings.downloadFailurePossibleCauses),
          Padding(
            key: ValueKey('download-failure-causes-${widget.job.id}'),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: DownloadInsetPanel(
              showShadow: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final failure in failuresByKind.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '· ${strings.downloadFailurePossibleCause(downloadFailureLabel(failure))}',
                          style: downloadText(context, 9, secondary: true),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _DownloadFailurePageSummaryRow extends StatelessWidget {
  const _DownloadFailurePageSummaryRow({
    required this.jobId,
    required this.page,
  });

  final String jobId;
  final DownloadPage page;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final size = page.totalBytes == null
        ? '—'
        : downloadBytes(page.totalBytes!);
    final pageNumber = strings.downloadsPageTitle7('${page.index + 1}');
    final pageLabel = '$pageNumber · $size';
    final reason = page.failure == null
        ? downloadStatusLabel(page.status)
        : downloadFailureLabel(page.failure!);
    final compact =
        MediaQuery.sizeOf(context).width >= 360 &&
        MediaQuery.textScalerOf(context).scale(12) <= 15;

    Widget badge() => Container(
      constraints: const BoxConstraints(minWidth: 28),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: DownloadStyle.warningSurface(context),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'P${page.index + 1}',
        textAlign: TextAlign.center,
        style: downloadText(context, 9, color: DownloadStyle.warning(context)),
      ),
    );

    return Padding(
      key: ValueKey('download-failure-detail-$jobId-${page.index}'),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: compact
          ? Row(
              children: [
                badge(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(pageLabel, style: downloadText(context, 10)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: downloadText(
                      context,
                      9,
                      color: DownloadStyle.warning(context),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    badge(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(pageLabel, style: downloadText(context, 10)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 36, top: 4),
                  child: Text(
                    reason,
                    style: downloadText(
                      context,
                      9,
                      color: DownloadStyle.warning(context),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

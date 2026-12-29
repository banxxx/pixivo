import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../downloads/application/download_action_scope.dart';
import '../../downloads/application/download_controller.dart';
import '../../downloads/domain/download_models.dart';
import '../../downloads/presentation/download_cleanup_sheet.dart';
import '../../downloads/presentation/download_confirmation_dialog.dart';
import '../../downloads/presentation/download_labels.dart';
import '../../downloads/presentation/download_scope_guard.dart';
import '../application/storage_usage_provider.dart';
import 'privacy_settings_components.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';
import 'storage_cache_sheet.dart';
import 'cache_cleanup_dialog.dart';
import 'storage_usage_card.dart';

class StorageSettingsPage extends ConsumerStatefulWidget {
  const StorageSettingsPage({super.key});
  @override
  ConsumerState<StorageSettingsPage> createState() => _StorageState();
}

class _StorageState extends ConsumerState<StorageSettingsPage>
    with WidgetsBindingObserver {
  _StorageSaveRetry? _retry;
  _StorageCleanupRetry? _cleanupRetry;
  _StorageBinding? _operation;
  Object _session = Object();
  bool _working = false;
  bool _cacheOpen = false;
  bool _resumed = true;
  _StorageBinding? _modal;
  bool get _modalOpen => _modal != null && identical(_modal, _operation);
  String? _message;
  final _noticeKey = GlobalKey();
  double _noticeHeight = 48;

  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;
  bool get _enabled {
    final state = ref.read(downloadControllerProvider);
    return _active &&
        !_working &&
        state.isReady &&
        !state.isLoading &&
        !state.isBusy &&
        ref.read(downloadManagerProvider) != null;
  }

  @override
  void initState() {
    super.initState();
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  void _invalidate() {
    _session = Object();
    _operation = null;
    _working = false;
    _retry = null;
    _cleanupRetry = null;
    _message = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (!_resumed) setState(_invalidate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  _StorageBinding _begin({bool keepCleanup = false}) {
    final binding = _StorageBinding(ref);
    setState(() {
      _session = Object();
      _operation = binding;
      _working = true;
      _retry = null;
      if (!keepCleanup) _cleanupRetry = null;
      _message = null;
    });
    return binding;
  }

  bool _current(_StorageBinding binding, {bool requirePage = true}) =>
      mounted &&
      _resumed &&
      identical(_operation, binding) &&
      binding.matches(ref) &&
      (!requirePage || _active);

  void _finish(_StorageBinding binding) {
    if (mounted && identical(_operation, binding)) {
      setState(() {
        _operation = null;
        _working = false;
      });
    }
  }

  void _measureNotice() {
    if (!mounted || _retry == null) return;
    final box = _noticeKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize && box.size.height != _noticeHeight) {
      setState(() => _noticeHeight = box.size.height);
    }
  }

  Future<void> _save(
    DownloadPreferences Function(DownloadPreferences) change,
    Object session, {
    _StorageSaveRetry? retry,
  }) async {
    if (!_enabled ||
        !identical(session, _session) ||
        (retry != null &&
            (!identical(retry, _retry) || !retry.binding.matches(ref)))) {
      return;
    }
    final state = ref.read(downloadControllerProvider);
    final binding = _begin();
    try {
      final saved = await binding.controller.setPreferences(
        change(state.preferences),
      );
      if (_current(binding) && !saved) {
        setState(() => _retry = _StorageSaveRetry(change, binding));
      }
    } finally {
      _finish(binding);
    }
  }

  Future<void> _refresh(Object session) async {
    final state = ref.read(downloadControllerProvider);
    if (!_active ||
        !identical(session, _session) ||
        _working ||
        state.isBusy ||
        state.isLoading) {
      return;
    }
    final binding = _begin();
    try {
      ref.invalidate(imageCacheUsageProvider);
      await binding.controller.refresh();
    } finally {
      _finish(binding);
    }
  }

  Future<void> _cache({bool metadata = false}) async {
    if (!_active || _working || _cacheOpen) {
      return;
    }
    _cacheOpen = true;
    try {
      if (metadata) {
        await showAppBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          showDragHandle: false,
          builder: (_) => const StorageCacheSheet(),
        );
      } else {
        await showAppDialog<void>(
          context: context,
          useSafeArea: false,
          barrierDismissible: false,
          builder: (_) => const CacheCleanupDialog(),
        );
      }
    } finally {
      _cacheOpen = false;
    }
  }

  Future<void> _cleanDownloads(
    Object session, {
    _StorageCleanupRetry? retry,
    bool filesOnly = false,
    bool cacheOnly = false,
  }) async {
    if (!_enabled ||
        !identical(session, _session) ||
        (retry != null &&
            (!identical(retry, _cleanupRetry) ||
                !retry.binding.matches(ref)))) {
      return;
    }
    final binding = _begin(keepCleanup: retry != null);
    final cache = retry?.cache ?? _StorageCacheBinding(ref);
    var selection = retry?.selection;
    try {
      if (selection == null) {
        _modal = binding;
        selection = await showAppBottomSheet<DownloadCleanupSelection>(
          context: context,
          backgroundColor: Colors.transparent,
          showDragHandle: false,
          builder: (_) => DownloadScopeGuard(
            scope: binding.scope,
            guardCache: true,
            cacheIdentity: cache.service,
            expireOnCover: true,
            isValid: () =>
                _current(binding, requirePage: false) && cache.matches(ref),
            child: DownloadCleanupSheet(
              jobs: ref.read(downloadControllerProvider).jobs,
            ),
          ),
        );
        if (identical(_modal, binding)) _modal = null;
        if (!_current(binding) || selection == null || !cache.matches(ref)) {
          return;
        }
      }
      final chosen = selection;
      bool accepts(DownloadJob job) =>
          retry == null ? chosen.accepts(job) : retry.accepts(job);
      final candidates = cacheOnly
          ? <DownloadJob>[]
          : ref.read(downloadControllerProvider).jobs.where(accepts).toList();
      final clearImages =
          !filesOnly && (retry?.cachePending ?? chosen.clearImages);
      if (candidates.isEmpty && !clearImages) {
        if (retry != null && _current(binding)) {
          setState(
            () => _cleanupRetry = retry.withPending({}, retry.cachePending),
          );
        }
        return;
      }
      if (clearImages && !cache.matches(ref)) return;
      final confirmed = await _confirmCleanup(
        binding,
        cache,
        candidates,
        clearImages,
      );
      if (!_current(binding) ||
          !confirmed ||
          (clearImages && !cache.matches(ref))) {
        return;
      }
      final acceptedIds = ref
          .read(downloadControllerProvider)
          .jobs
          .where((j) => candidates.any((c) => c.id == j.id) && accepts(j))
          .map((j) => j.id)
          .toSet();
      final result = acceptedIds.isEmpty
          ? DownloadBatchResult()
          : await binding.controller.deleteJobs(acceptedIds);
      if (!_current(binding)) return;
      final failed = acceptedIds.difference(result.succeeded)
        ..retainAll(ref.read(downloadControllerProvider).jobs.map((j) => j.id));
      var cacheFailed = retry?.cachePending ?? false;
      if (clearImages) {
        cacheFailed = true;
        if (cache.matches(ref)) {
          try {
            await cache.clear();
            cacheFailed = false;
          } catch (_) {
            cacheFailed = true;
          }
          if (!_current(binding)) return;
          // A normal clear rebuilds its service, including after a partial failure.
          if (!cache.matches(ref, allowOwnReset: true)) cacheFailed = true;
          ref.invalidate(imageCacheUsageProvider);
        }
      }
      final remaining = cacheOnly ? retry!.ids : failed;
      if (!_current(binding)) return;
      setState(() {
        _cleanupRetry = remaining.isEmpty && !cacheFailed
            ? null
            : _StorageCleanupRetry(
                chosen,
                remaining,
                cacheFailed,
                cache,
                binding,
              );
        _message =
            _cleanupRetry == null && (acceptedIds.isNotEmpty || clearImages)
            ? clearImages
                  ? acceptedIds.isEmpty
                        ? context.l10n.storageSettingsPageClear
                        : context.l10n.storageCleanupDone
                  : context.l10n.storageCleanDone
            : null;
      });
    } finally {
      if (identical(_modal, binding)) _modal = null;
      _finish(binding);
    }
  }

  Future<bool> _confirmCleanup(
    _StorageBinding binding,
    _StorageCacheBinding cache,
    List<DownloadJob> jobs,
    bool clearImages,
  ) async {
    final s = context.l10n;
    var submitted = false;
    _modal = binding;
    try {
      return await showAppDialog<bool>(
            context: context,
            builder: (dialogContext) => DownloadScopeGuard(
              scope: binding.scope,
              guardCache: clearImages,
              cacheIdentity: cache.service,
              expireOnCover: true,
              isValid: () =>
                  _current(binding, requirePage: false) &&
                  (!clearImages || cache.matches(ref)),
              child: Builder(
                builder: (context) {
                  void close(bool accepted) {
                    if (submitted ||
                        !dialogContext.mounted ||
                        ModalRoute.of(dialogContext)?.isCurrent != true ||
                        !_current(binding, requirePage: false) ||
                        (clearImages && !cache.matches(ref))) {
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
                    key: const ValueKey('storage-download-confirmation'),
                    title: clearImages
                        ? s.downloadsPageTitle
                        : s.downloadsPageTitle2,
                    icon: AppGlyph.trash,
                    danger: true,
                    note: s.downloadDeleteNote,
                    message: s.downloadsPageContent3(
                      jobs.isEmpty
                          ? ''
                          : s.downloadsPageContent(
                              '${jobs.length}',
                              downloadBytes(
                                jobs.fold(0, (sum, j) => sum + j.byteCount),
                              ),
                            ),
                      clearImages ? s.downloadsPageContent2 : '',
                    ),
                    actions: [
                      DownloadDialogAction(
                        label: s.cancel,
                        onPressed: () => close(false),
                      ),
                      DownloadDialogAction(
                        key: const ValueKey('storage-download-confirm'),
                        label: s.clear,
                        primary: true,
                        danger: true,
                        onPressed: () => close(true),
                      ),
                    ],
                  );
                },
              ),
            ),
          ) ??
          false;
    } finally {
      if (identical(_modal, binding)) _modal = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (!current && !_modalOpen) _invalidate();
    ref.listen(downloadActionScopeProvider, (_, _) => setState(_invalidate));
    ref.listen(downloadControllerProvider, (_, _) {
      final binding = _operation ?? _retry?.binding ?? _cleanupRetry?.binding;
      if (binding != null && !binding.matches(ref)) setState(_invalidate);
    });
    ref.watch(imageCacheServiceProvider);
    ref.watch(clearImageCacheProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureNotice());
    final s = context.l10n;
    final state = ref.watch(downloadControllerProvider);
    final cache = ref.watch(imageCacheUsageProvider);
    final manager = ref.watch(downloadManagerProvider);
    final session = _session, retry = _retry, cleanupRetry = _cleanupRetry;
    final colors = Theme.of(context).colorScheme;
    final p = state.preferences;
    final enabled =
        manager != null &&
        state.isReady &&
        !state.isLoading &&
        !state.isBusy &&
        !_working;
    final used = manager != null && state.usageKnown
        ? state.usage.usedBytes
        : null;
    final cacheBytes = cache.asData?.value;
    String bytes(int? value) => value == null ? '—' : downloadBytes(value);
    final controls = AppSegmentedControl<int>(
      key: const ValueKey('storage-concurrent-control'),
      compact: true,
      outlinedSelection: true,
      options: const {1: '1', 2: '2', 3: '3', 4: '4'},
      value: p.maxConcurrent,
      onChanged: enabled
          ? (v) => _save((p) => p.copyWith(maxConcurrent: v), session)
          : null,
    );
    Widget label(String text) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            height: 19 / 13,
            letterSpacing: .4,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
    return Stack(
      children: [
        SettingsScaffold(
          title: s.storageDesignTitle,
          subtitle: s.storageDesignSubtitle,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 1, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StorageUsageCard(
                    key: const ValueKey('storage-usage-card'),
                    downloadBytesUsed: used,
                    cacheBytes: cacheBytes,
                    availableBytes: state.usageKnown
                        ? state.usage.availableBytes
                        : null,
                  ),
                  if (cache.hasError ||
                      (manager != null &&
                          !state.isLoading &&
                          !state.usageKnown))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.storageUsageUnavailable),
                      trailing: TextButton(
                        onPressed: _working || state.isBusy
                            ? null
                            : () => _refresh(session),
                        child: Text(s.retry),
                      ),
                    ),
                  if (state.isLoading || (_working && !_modalOpen))
                    const LinearProgressIndicator(),
                  if (manager == null || (!state.isReady && !state.isLoading))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        manager == null
                            ? s.storageUnavailable
                            : s.settingsReadFailed,
                      ),
                      trailing: manager == null
                          ? null
                          : TextButton(
                              onPressed: _working
                                  ? null
                                  : () => _refresh(session),
                              child: Text(s.reload),
                            ),
                    ),
                  const SizedBox(height: 10),
                  label(s.storageSettingsPageTitle2),
                  const SizedBox(height: 10),
                  AppSurface.frosted(
                    child: Column(
                      children: [
                        PrivacySettingsRow(
                          key: const ValueKey('storage-quality-row'),
                          title: s.storageQuality,
                          subtitle: s.storageQualityNew,
                          glyph: AppGlyph.image,
                          tone: AppIconTone.amber,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppSegmentedControl<DownloadQuality>(
                                key: const ValueKey('storage-quality'),
                                compact: true,
                                outlinedSelection: true,
                                options: {
                                  for (final q in DownloadQuality.values)
                                    q: downloadQualityLabel(q),
                                },
                                value: p.quality,
                                onChanged: enabled
                                    ? (v) => _save(
                                        (p) => p.copyWith(quality: v),
                                        session,
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.storageQualityHelp,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 17 / 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 1),
                        PrivacySettingsRow(
                          key: const ValueKey('downloads-wifi-only'),
                          title: s.downloadSettingsPageTitle2,
                          subtitle: s.storageWifiHelp,
                          glyph: AppGlyph.wifi,
                          tone: AppIconTone.green,
                          value: p.wifiOnly,
                          onChanged: enabled
                              ? (v) => _save(
                                  (p) => p.copyWith(wifiOnly: v),
                                  session,
                                )
                              : null,
                        ),
                        const SizedBox(height: 1),
                        Column(
                          key: const ValueKey('storage-concurrent-row'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PrivacySettingsRow(
                              title: s.downloadSettingsPageChildren,
                              subtitle: s.storageConcurrentHelp,
                              glyph: AppGlyph.layers,
                              tone: AppIconTone.green,
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              child: Semantics(
                                container: true,
                                label: s.downloadSettingsPageChildren,
                                child: controls,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  label(s.storageGroup),
                  const SizedBox(height: 10),
                  AppSurface.frosted(
                    child: Column(
                      children: [
                        _StorageLink(
                          key: const ValueKey('storage-location'),
                          title: s.downloadSettingsPageTitle3,
                          subtitle: s.storageLocation,
                          glyph: AppGlyph.folder,
                          tone: AppIconTone.sky,
                        ),
                        _StorageLink(
                          key: const ValueKey('storage-downloads'),
                          title: s.storageManage,
                          subtitle: s.storageManageHelp,
                          glyph: AppGlyph.download,
                          tone: AppIconTone.green,
                          value: bytes(used),
                          onTap: () => context.push('/downloads'),
                        ),
                        const SizedBox(height: 1),
                        _StorageLink(
                          key: const ValueKey('storage-cache'),
                          title: s.storageCacheManage,
                          subtitle: s.storageCacheHelp,
                          glyph: AppGlyph.database,
                          tone: AppIconTone.amber,
                          value: bytes(cacheBytes),
                          onTap: _cache,
                        ),
                        const SizedBox(height: 1),
                        _StorageLink(
                          key: const ValueKey('storage-clean-downloads'),
                          title: s.storageClean,
                          subtitle: s.storageCleanHelp,
                          glyph: AppGlyph.trash,
                          tone: AppIconTone.amber,
                          danger: true,
                          chevron: true,
                          value: bytes(used),
                          onTap: enabled
                              ? () => _cleanDownloads(session)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(_message!),
                      ),
                    ),
                  if (cleanupRetry != null && cleanupRetry.ids.isNotEmpty)
                    _CleanupFeedback(
                      key: const ValueKey('storage-download-failure'),
                      message: s.downloadBatchDeleteFailed,
                      onRetry: enabled
                          ? () => _cleanDownloads(
                              session,
                              retry: cleanupRetry,
                              filesOnly: true,
                            )
                          : null,
                    ),
                  if (cleanupRetry != null && cleanupRetry.cachePending)
                    _CleanupFeedback(
                      key: const ValueKey('storage-cache-failure'),
                      message: cleanupRetry.cache.matches(ref)
                          ? s.storageCacheCleanupFailed
                          : s.cacheScopeExpired,
                      onRetry: enabled && cleanupRetry.cache.matches(ref)
                          ? () => _cleanDownloads(
                              session,
                              retry: cleanupRetry,
                              cacheOnly: true,
                            )
                          : null,
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      s.storageUsageScope,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _working || state.isBusy || state.isLoading
                          ? null
                          : () => _refresh(session),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(s.storageRefresh),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _cache(metadata: true),
                      child: Text(s.historySettingsPageTitle9),
                    ),
                  ),
                  if (retry != null) SizedBox(height: _noticeHeight + 32),
                ],
              ),
            ),
          ],
        ),
        if (retry != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: SizedBox(
              key: _noticeKey,
              child: AppNotice(
                key: const ValueKey('storage-save-error'),
                backgroundColor: colors.brightness == Brightness.dark
                    ? colors.surfaceContainerHighest
                    : null,
                message: s.interactionSaveFailed,
                action: s.retry,
                onAction: enabled
                    ? () => _save(retry.change, session, retry: retry)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class _StorageBinding {
  _StorageBinding(WidgetRef ref)
    : scope = ref.read(downloadActionScopeProvider),
      controller = ref.read(downloadControllerProvider.notifier),
      generation = ref.read(downloadControllerProvider.notifier).generation;
  final Object scope;
  final DownloadController controller;
  final int generation;
  bool matches(WidgetRef ref) =>
      scope == ref.read(downloadActionScopeProvider) &&
      identical(controller, ref.read(downloadControllerProvider.notifier)) &&
      generation == controller.generation;
}

class _StorageSaveRetry {
  const _StorageSaveRetry(this.change, this.binding);
  final DownloadPreferences Function(DownloadPreferences) change;
  final _StorageBinding binding;
}

class _StorageCacheBinding {
  _StorageCacheBinding(WidgetRef ref)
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
    final nextReset = ref.read(imageCacheResetProvider);
    if (allowOwnReset &&
        !identical(nextReset, reset) &&
        identical(nextReset?.action, clear)) {
      service = current;
      clear = action;
      reset = nextReset;
      return true;
    }
    return false;
  }
}

class _StorageCleanupRetry {
  const _StorageCleanupRetry(
    this.selection,
    this.ids,
    this.cachePending,
    this.cache,
    this.binding,
  );
  final DownloadCleanupSelection selection;
  final Set<String> ids;
  final bool cachePending;
  final _StorageCacheBinding cache;
  final _StorageBinding binding;
  // A failed deletion persists canceled intent. Resumed or newly completed jobs
  // must be selected afresh; only the original IDs remain eligible for retry.
  bool accepts(DownloadJob job) =>
      ids.contains(job.id) &&
      !job.hasActivePages &&
      (selection.accepts(job) ||
          job.pages.every((p) => p.status == DownloadPageStatus.canceled));
  _StorageCleanupRetry withPending(Set<String> ids, bool cachePending) =>
      _StorageCleanupRetry(selection, ids, cachePending, cache, binding);
}

class _CleanupFeedback extends StatelessWidget {
  const _CleanupFeedback({
    required this.message,
    required this.onRetry,
    super.key,
  });
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    ),
  );
}

class _StorageLink extends StatelessWidget {
  const _StorageLink({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.tone,
    this.value,
    this.danger = false,
    this.chevron = false,
    this.onTap,
    super.key,
  });
  final String title, subtitle;
  final AppGlyph glyph;
  final AppIconTone tone;
  final String? value;
  final bool danger, chevron;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final large =
        MediaQuery.textScalerOf(context).scale(12) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    final emphasis = danger ? colors.error : colors.onSurface;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              SettingsIcon(glyph: glyph, tone: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        height: 22 / 15,
                        color: emphasis,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        height: 17 / 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (large && value != null)
                      Text(
                        value!,
                        style: TextStyle(
                          fontSize: 13,
                          color: danger
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (!large && value != null) ...[
                const SizedBox(width: 12),
                Text(
                  value!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    color: danger ? colors.error : colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (onTap != null || chevron) ...[
                const SizedBox(width: 12),
                AppGlyphIcon(
                  AppGlyph.chevronRight,
                  size: 18,
                  color: danger
                      ? colors.error
                      : colors.brightness == Brightness.light
                      ? const Color(0xFFA7ADB7)
                      : colors.outline,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

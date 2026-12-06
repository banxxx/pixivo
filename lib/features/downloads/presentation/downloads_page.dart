import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../core/images/image_cache_service_provider.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_settings_page.dart';

enum _DownloadTab { active, completed, failed }

_DownloadTab _tabFor(DownloadJob job) {
  if (job.isCompleted) return _DownloadTab.completed;
  if (job.hasActivePages || job.isPaused) return _DownloadTab.active;
  return _DownloadTab.failed;
}

String _tabLabel(_DownloadTab tab) => switch (tab) {
  _DownloadTab.active => defaultAppStrings.downloadLabelsDownloadStatusLabel3,
  _DownloadTab.completed => defaultAppStrings.completed,
  _DownloadTab.failed => defaultAppStrings.downloadsPageTabLabel,
};

class DownloadsPage extends ConsumerStatefulWidget {
  const DownloadsPage({super.key});

  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  _DownloadTab? _tab;
  final _selected = <String>{};
  bool _editing = false;
  bool _acting = false;
  bool _cacheCleanupFailed = false;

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
      context.go('/profile');
    }
  }

  Future<void> _delete(Set<String> ids, {bool clearImages = false}) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final jobs = ref
        .read(downloadControllerProvider)
        .jobs
        .where((job) => ids.contains(job.id))
        .toList();
    if (jobs.isEmpty && !clearImages) return;
    final bytes = jobs.fold(0, (sum, job) => sum + job.byteCount);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          clearImages
              ? context.l10n.downloadsPageTitle
              : context.l10n.downloadsPageTitle2,
        ),
        content: Text(
          context.l10n.downloadsPageContent3(
            (jobs.isEmpty
                    ? ''
                    : context.l10n.downloadsPageContent(
                        (jobs.length).toString(),
                        (downloadBytes(bytes)).toString(),
                      ))
                .toString(),
            (clearImages ? context.l10n.downloadsPageContent2 : '').toString(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              clearImages
                  ? context.l10n.downloadsPageChild
                  : context.l10n.downloadsPageChild2,
            ),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    setState(() {
      _acting = true;
      _cacheCleanupFailed = false;
    });
    final result = await ref
        .read(downloadControllerProvider.notifier)
        .deleteJobs(ids);
    if (!mounted) return;
    if (clearImages && scope == ref.read(artworkAccountScopeProvider)) {
      try {
        await ref.read(clearImageCacheProvider)();
      } catch (_) {
        if (mounted && scope == ref.read(artworkAccountScopeProvider)) {
          setState(() => _cacheCleanupFailed = true);
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _acting = false;
      if (scope == ref.read(artworkAccountScopeProvider)) {
        _selected.removeAll(result.succeeded);
        if (result.failures.isNotEmpty) {
          _tab = _DownloadTab.failed;
          _editing = true;
          _selected.addAll(result.failures.keys);
        } else if (_selected.isEmpty) {
          _finishEditing();
        }
      }
    });
  }

  Future<void> _export() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final ids = Set<String>.of(_selected);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.downloadsPageTitle3),
        content: Text(
          context.l10n.downloadsPageContent4((ids.length).toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.downloadsPageChild3),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    setState(() => _acting = true);
    final result = await ref
        .read(downloadControllerProvider.notifier)
        .exportJobs(ids);
    if (!mounted) return;
    setState(() => _acting = false);
    if (scope != ref.read(artworkAccountScopeProvider)) return;
    setState(() {
      _selected.removeAll(result.succeeded);
      if (_selected.isEmpty) _finishEditing();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.failures.isEmpty
              ? context.l10n.downloadsPageContent5
              : context.l10n.downloadsPageContent6,
        ),
      ),
    );
  }

  Future<void> _cleanup() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final jobs = ref.read(downloadControllerProvider).jobs;
    final selection = await showModalBottomSheet<_CleanupSelection>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _CleanupSheet(jobs: jobs),
    );
    if (!mounted ||
        selection == null ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    await _delete(selection.ids, clearImages: selection.clearImages);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (mounted) {
        setState(() {
          _finishEditing();
          _acting = false;
          _cacheCleanupFailed = false;
          _tab = null;
        });
      }
    });
    final state = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final scope = ref.watch(artworkAccountScopeProvider);
    final tab =
        _tab ??
        (state.jobs.any((job) => _tabFor(job) == _DownloadTab.active)
            ? _DownloadTab.active
            : _DownloadTab.completed);
    if (!state.isLoading) _tab = tab;
    final visible = state.jobs.where((job) => _tabFor(job) == tab).toList();
    final busy = state.isLoading || state.isBusy || _acting;
    final visibleIds = visible.map((job) => job.id).toSet();
    _selected.retainAll(visibleIds);
    final selectedJobs = state.jobs
        .where((job) => _selected.contains(job.id))
        .toList();
    final canExport =
        selectedJobs.isNotEmpty && selectedJobs.every((job) => job.isCompleted);
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_finishEditing);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _editing
              ? TextButton(
                  onPressed: busy ? null : () => setState(_finishEditing),
                  child: Text(context.l10n.cancel),
                )
              : BackButton(onPressed: _back),
          title: Text(
            _editing
                ? context.l10n.bookmarksPageTitle2(
                    (_selected.length).toString(),
                  )
                : context.l10n.downloads,
          ),
          actions: [
            if (_editing)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() => _selected.addAll(visibleIds)),
                child: Text(context.l10n.bookmarksPageChild2),
              )
            else
              IconButton(
                tooltip: context.l10n.downloadSettingsPageTitle,
                onPressed: () => showDownloadSettings(context),
                icon: const Icon(Icons.tune_rounded),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              key: PageStorageKey(('downloads', scope, tab)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.downloadsPageChildren(
                                      (downloadBytes(state.usage.usedBytes))
                                          .toString(),
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    state.usage.availableBytes == null
                                        ? context.l10n.downloadsPageChildren2
                                        : context.l10n.downloadsPageChildren3(
                                            (downloadBytes(
                                              state.usage.availableBytes!,
                                            )).toString(),
                                          ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: busy ? null : _cleanup,
                              child: Text(context.l10n.downloadsPageChild4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final value in _DownloadTab.values)
                          ChoiceChip(
                            key: ValueKey('downloads-tab-${value.name}'),
                            label: Text(_tabLabel(value)),
                            selected: tab == value,
                            onSelected: (_) => setState(() {
                              _tab = value;
                              _finishEditing();
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
                if (busy)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                if (state.error case final error?)
                  SliverToBoxAdapter(
                    child: ListTile(
                      title: Text(downloadFailureLabel(error)),
                      trailing: IconButton(
                        tooltip: context.l10n.downloadsPageTooltip,
                        onPressed: controller.dismissError,
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                if (state.exportTotal > 0 && busy)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        context.l10n.downloadsPageChild5(
                          (state.exportCompleted).toString(),
                          (state.exportTotal).toString(),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.downloadsPageChild6(
                              (visible.length).toString(),
                              (downloadBytes(
                                visible.fold(
                                  0,
                                  (sum, job) => sum + job.byteCount,
                                ),
                              )).toString(),
                            ),
                          ),
                        ),
                        if (!_editing)
                          TextButton(
                            key: const ValueKey('downloads-edit'),
                            onPressed: busy || visible.isEmpty
                                ? null
                                : () => setState(() {
                                    _editing = true;
                                    _tab = tab;
                                  }),
                            child: Text(context.l10n.downloadsPageChild7),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_cacheCleanupFailed)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(context.l10n.downloadsPageChild8),
                    ),
                  ),
                if (visible.isEmpty && !state.isLoading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: switch (tab) {
                        _DownloadTab.active => context.l10n.downloadsPageTitle4,
                        _DownloadTab.completed =>
                          context.l10n.downloadsPageTitle5,
                        _DownloadTab.failed => context.l10n.downloadsPageTitle6,
                      },
                      icon: Icons.download_outlined,
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) => _DownloadJobTile(
                      job: visible[index],
                      editing: _editing,
                      selected: _selected.contains(visible[index].id),
                      enabled: !busy,
                      onSelect: () => setState(() {
                        if (!_selected.remove(visible[index].id)) {
                          _selected.add(visible[index].id);
                        }
                      }),
                      onDelete: () => _delete({visible[index].id}),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
        bottomNavigationBar: !_editing
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        key: const ValueKey('downloads-export-selected'),
                        onPressed: busy || !canExport ? null : _export,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(context.l10n.downloadsPageTitle3),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('downloads-delete-selected'),
                        onPressed: busy || _selected.isEmpty
                            ? null
                            : () => _delete(Set.of(_selected)),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(
                          context.l10n.downloadsPageLabel(
                            (_selected.length).toString(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _DownloadJobTile extends ConsumerWidget {
  const _DownloadJobTile({
    required this.job,
    required this.editing,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.onDelete,
  });
  final DownloadJob job;
  final bool editing;
  final bool selected;
  final bool enabled;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(downloadControllerProvider.notifier);
    final active = job.pages.where((page) => page.isActive).firstOrNull;
    final failures = job.pages.where((page) => page.isRetryable).toList();
    final status =
        active?.status ??
        (job.isCompleted
            ? DownloadPageStatus.completed
            : job.isPaused
            ? DownloadPageStatus.paused
            : failures.firstOrNull?.status ?? DownloadPageStatus.queued);
    final total = job.totalBytes;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (editing)
            Checkbox(
              key: ValueKey('download-select-${job.id}'),
              value: selected,
              onChanged: enabled ? (_) => onSelect() : null,
            ),
          if (job.thumbnail != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 76,
                child: AppImage(uri: job.thumbnail),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.title.isEmpty ? context.l10n.untitledArtwork : job.title,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  job.kind == DownloadKind.animationGif
                      ? context.l10n.downloadsPageChildren4(
                          (job.artistName).toString(),
                        )
                      : '${job.artistName} · ${downloadQualityLabel(job.quality)} · ${downloadFormatLabel(job.format)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  job.kind == DownloadKind.animationGif
                      ? context.l10n.downloadsPageChildren5(
                          (downloadStatusLabel(status)).toString(),
                        )
                      : context.l10n.downloadsPageChildren7(
                          (downloadStatusLabel(status)).toString(),
                          (job.completedPages).toString(),
                          (job.pages.length).toString(),
                          (active == null
                                  ? ''
                                  : context.l10n.downloadsPageChildren6(
                                      (active.index + 1).toString(),
                                    ))
                              .toString(),
                        ),
                ),
                if (!job.isCompleted) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: job.progress),
                  const SizedBox(height: 6),
                  Text(
                    job.kind == DownloadKind.animationGif
                        ? context.l10n.downloadsPageChildren8(
                            (job.receivedBytes).toString(),
                            (total ?? '—').toString(),
                          )
                        : '${downloadBytes(job.receivedBytes)}${total == null ? '' : ' / ${downloadBytes(total)}'}${active?.speedBytesPerSecond == null ? '' : ' · ${downloadBytes(active!.speedBytesPerSecond!.round())}/s'}${active?.remainingSeconds == null ? '' : context.l10n.downloadsPageChildren9((active!.remainingSeconds).toString())}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (failures.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final page in failures.take(5))
                        Chip(
                          label: Text('${page.index + 1}'),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .errorContainer,
                        ),
                      if (failures.length > 5)
                        Text(
                          context.l10n.downloadsPageChildren10(
                            (failures.length - 5).toString(),
                          ),
                        ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => _showFailures(context, failures),
                    child: Text(context.l10n.downloadsPageChild9),
                  ),
                ],
                if (!editing)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (job.isCompleted)
                        TextButton(
                          onPressed: enabled
                              ? () => context.push(
                                  '/downloads/${Uri.encodeComponent(job.id)}/view',
                                )
                              : null,
                          child: Text(context.l10n.downloadsPageChild10),
                        ),
                      if (job.hasActivePages && job.kind == DownloadKind.images)
                        TextButton(
                          onPressed: enabled
                              ? () => controller.pause(job.id)
                              : null,
                          child: Text(context.l10n.downloadsPageChild11),
                        ),
                      if (job.isPaused && job.kind == DownloadKind.images)
                        TextButton(
                          onPressed: enabled
                              ? () => controller.resume(job.id)
                              : null,
                          child: Text(context.l10n.downloadsPageChild12),
                        ),
                      if (job.hasActivePages || job.isPaused)
                        TextButton(
                          onPressed: enabled
                              ? () => controller.cancel(job.id)
                              : null,
                          child: Text(context.l10n.downloadsPageChild13),
                        ),
                      if (job.hasFailures)
                        TextButton(
                          onPressed: enabled
                              ? job.kind == DownloadKind.animationGif
                                    ? () => context.push(
                                        '/artworks/${Uri.encodeComponent(job.artworkId)}/ugoira',
                                      )
                                    : () => controller.retry(job.id)
                              : null,
                          child: Text(
                            job.kind == DownloadKind.animationGif
                                ? context.l10n.downloadsPageChild14
                                : context.l10n.downloadsPageChild15,
                          ),
                        ),
                      if (job.isPaused && job.kind == DownloadKind.animationGif)
                        TextButton(
                          onPressed: enabled
                              ? () => context.push(
                                  '/artworks/${Uri.encodeComponent(job.artworkId)}/ugoira',
                                )
                              : null,
                          child: Text(context.l10n.downloadsPageChild14),
                        ),
                      if (job.hasFailures)
                        TextButton(
                          onPressed: enabled ? onDelete : null,
                          child: Text(context.l10n.delete),
                        ),
                    ],
                  ),
                const Divider(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showFailures(BuildContext context, List<DownloadPage> pages) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              context.l10n.downloadsPageChild16,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final page in pages)
            ListTile(
              title: Text(
                context.l10n.downloadsPageTitle7((page.index + 1).toString()),
              ),
              subtitle: Text(
                page.failure == null
                    ? downloadStatusLabel(page.status)
                    : downloadFailureLabel(page.failure!),
              ),
            ),
        ],
      ),
    );
  }
}

class _CleanupSheet extends StatefulWidget {
  const _CleanupSheet({required this.jobs});
  final List<DownloadJob> jobs;
  @override
  State<_CleanupSheet> createState() => _CleanupSheetState();
}

final class _CleanupSelection {
  const _CleanupSelection({required this.ids, required this.clearImages});
  final Set<String> ids;
  final bool clearImages;
}

class _CleanupSheetState extends State<_CleanupSheet> {
  bool _completed = false;
  bool _failed = true;
  bool _images = false;
  @override
  Widget build(BuildContext context) {
    final jobs = widget.jobs
        .where(
          (job) =>
              (job.isCompleted && _completed) ||
              (!job.hasActivePages && !job.isCompleted && _failed),
        )
        .toList();
    final bytes = jobs.fold(0, (sum, job) => sum + job.byteCount);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.downloadsPageChildren11,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.downloadsPageChildren12(
              (downloadBytes(bytes)).toString(),
            ),
          ),
          CheckboxListTile(
            title: Text(context.l10n.downloadsPageTitle8),
            value: _completed,
            onChanged: (value) => setState(() => _completed = value!),
          ),
          CheckboxListTile(
            title: Text(context.l10n.downloadsPageTitle9),
            value: _failed,
            onChanged: (value) => setState(() => _failed = value!),
          ),
          CheckboxListTile(
            key: const ValueKey('cleanup-images'),
            title: Text(context.l10n.downloadsPageTitle10),
            subtitle: Text(context.l10n.downloadsPageSubtitle),
            value: _images,
            onChanged: (value) => setState(() => _images = value!),
          ),
          Text(context.l10n.downloadsPageChildren13),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('cleanup-confirm'),
              onPressed: jobs.isEmpty && !_images
                  ? null
                  : () => Navigator.pop(
                      context,
                      _CleanupSelection(
                        ids: jobs.map((job) => job.id).toSet(),
                        clearImages: _images,
                      ),
                    ),
              child: Text(
                jobs.isEmpty
                    ? context.l10n.downloadsPageChild17
                    : context.l10n.downloadsPageChild18(
                        (jobs.length).toString(),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_management_components.dart';

class DownloadJobRow extends ConsumerWidget {
  const DownloadJobRow({
    required this.job,
    required this.editing,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.onDelete,
    required this.onOpen,
    this.localOnly = false,
    super.key,
  });
  final DownloadJob job;
  final bool editing, selected, enabled;
  final bool localOnly;
  final VoidCallback onSelect, onDelete, onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final controller = ref.read(downloadControllerProvider.notifier);
    final actionScope = ref.watch(downloadActionScopeProvider);
    final colors = Theme.of(context).colorScheme;
    final active = job.pages.where((p) => p.isActive).firstOrNull;
    final failed = job.pages.where((p) => p.isRetryable).toList();
    final gif = job.kind == DownloadKind.animationGif;
    final status =
        active?.status ??
        (job.isCompleted
            ? DownloadPageStatus.completed
            : job.isPaused
            ? DownloadPageStatus.paused
            : failed.firstOrNull?.status ?? DownloadPageStatus.queued);
    final size = job.isCompleted
        ? 44.0
        : failed.isNotEmpty && active == null
        ? 56.0
        : 64.0;
    final received = job.pages.fold<int>(
      0,
      (sum, p) =>
          sum +
          (p.status == DownloadPageStatus.completed
              ? p.byteCount
              : p.receivedBytes),
    );
    final total = job.totalBytes;
    final large =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    final sideActions =
        !large &&
        !editing &&
        failed.isNotEmpty &&
        !job.hasActivePages &&
        !job.isPaused;
    final info = gif
        ? s.downloadsPageChildren5(downloadStatusLabel(status))
        : s.downloadsPageChildren7(
            downloadStatusLabel(status),
            '${job.completedPages}',
            '${job.pages.length}',
            active == null
                ? ''
                : s.downloadsPageChildren6('${active.index + 1}'),
          );
    void regenerate() =>
        context.push('/artworks/${Uri.encodeComponent(job.artworkId)}/ugoira');
    final actions = <Widget>[
      if (job.pages.any((p) => p.status == DownloadPageStatus.missing))
        DownloadTextAction(
          key: ValueKey('download-missing-${job.id}'),
          label: s.downloadLabelsDownloadStatusLabel5,
          onPressed: enabled ? onOpen : null,
        ),
      if (job.hasActivePages && !gif)
        DownloadTextAction(
          key: ValueKey('download-pause-${job.id}'),
          label: s.downloadsPageChild11,
          onPressed: enabled ? () => controller.pause(job.id) : null,
        ),
      if (job.isPaused && !gif && !localOnly)
        DownloadTextAction(
          key: ValueKey('download-resume-${job.id}'),
          label: s.downloadsPageChild12,
          onPressed: enabled ? () => controller.resume(job.id) : null,
        ),
      if (job.hasActivePages || job.isPaused)
        DownloadTextAction(
          key: ValueKey('download-cancel-${job.id}'),
          label: s.downloadsPageChild13,
          onPressed: enabled ? () => controller.cancel(job.id) : null,
        ),
      if (!localOnly && (job.hasFailures || (job.isPaused && gif)))
        DownloadTextAction(
          key: ValueKey('download-retry-${job.id}'),
          label: gif ? s.downloadsPageChild14 : s.downloadsPageChild15,
          onPressed: !enabled
              ? null
              : gif
              ? regenerate
              : () => controller.retry(job.id),
        ),
      if (job.hasFailures)
        DownloadTextAction(
          label: s.delete,
          danger: true,
          onPressed: enabled ? onDelete : null,
        ),
      if (localOnly && !job.isCompleted && job.completedPages > 0)
        DownloadTextAction(
          key: ValueKey('download-local-open-${job.id}'),
          label: s.downloadsPageChild10,
          onPressed: enabled ? onOpen : null,
        ),
    ];
    return InkWell(
      onTap: editing && enabled ? onSelect : null,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          editing ? 4 : 20,
          job.isCompleted ? 5 : 7,
          20,
          job.isCompleted ? 5 : 7,
        ),
        child: Row(
          crossAxisAlignment: job.isCompleted
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (editing)
              Checkbox(
                key: ValueKey('download-select-${job.id}'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                value: selected,
                onChanged: enabled ? (_) => onSelect() : null,
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox.square(
                key: ValueKey('download-cover-${job.id}'),
                dimension: size,
                // Offline browsing must not resolve a remote thumbnail. The
                // full file is validated and opened only on explicit action.
                child: AppImage(
                  uri: localOnly && job.thumbnail?.scheme != 'asset'
                      ? null
                      : job.thumbnail,
                ),
              ),
            ),
            SizedBox(width: failed.isNotEmpty && active == null ? 10 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    key: ValueKey('download-title-${job.id}'),
                    job.title.isEmpty ? s.untitledArtwork : job.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: downloadText(
                      context,
                      job.isCompleted ? 12 : 13,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (job.isCompleted)
                    Text(
                      gif
                          ? '${s.downloadsPageChildren4(job.artistName)} · ${downloadBytes(job.byteCount)}'
                          : s.downloadManageFileMeta(
                              '${job.pages.length}',
                              downloadBytes(job.byteCount),
                            ),
                      style: downloadText(context, 9, secondary: true),
                    )
                  else ...[
                    Text(
                      info,
                      style: downloadText(context, 9, secondary: true),
                    ),
                    const SizedBox(height: 4),
                    if (job.hasActivePages || job.isPaused) ...[
                      LinearProgressIndicator(
                        key: ValueKey('download-progress-${job.id}'),
                        value: job.progress,
                        minHeight: 4,
                        color: job.isPaused && !job.hasActivePages
                            ? colors.outline
                            : colors.primary,
                        backgroundColor: colors.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      gif && !job.isCompleted
                          ? s.downloadsPageChildren8(
                              '${job.receivedBytes}',
                              '${total ?? '—'}',
                            )
                          : '${downloadBytes(received)}${total == null ? '' : ' / ${downloadBytes(total)}'}'
                                '${active?.speedBytesPerSecond == null ? '' : ' · ${downloadBytes(active!.speedBytesPerSecond!.round())}/s'}'
                                '${active?.remainingSeconds == null ? '' : s.downloadsPageChildren9('${active!.remainingSeconds}')}',
                      style: downloadText(context, 9, secondary: true),
                    ),
                    if (failed.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      if (failed.first.failure != null)
                        Text(
                          downloadFailureLabel(failed.first.failure!),
                          style: downloadText(context, 9, color: colors.error),
                        ),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          for (final page in failed.take(3))
                            Container(
                              key: ValueKey(
                                'download-failure-${job.id}-${page.index}',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.errorContainer,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                'P${page.index + 1}',
                                style: downloadText(
                                  context,
                                  9,
                                  color: colors.error,
                                ),
                              ),
                            ),
                          if (failed.length > 3)
                            Text(
                              s.downloadsPageChildren10('${failed.length - 3}'),
                              style: downloadText(context, 9, secondary: true),
                            ),
                        ],
                      ),
                      if (!editing)
                        _DownloadFailureDetails(
                          jobId: job.id,
                          pages: failed,
                          scope: actionScope,
                          enabled: enabled,
                        ),
                    ],
                    if (!editing && !sideActions)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(spacing: 8, children: actions),
                      ),
                  ],
                ],
              ),
            ),
            if (job.isCompleted && !editing)
              DownloadTextAction(
                key: ValueKey('download-open-${job.id}'),
                label: s.downloadsPageChild10,
                onPressed: enabled ? onOpen : null,
              ),
            if (sideActions) ...[
              const SizedBox(width: 10),
              SizedBox(width: 68, child: Column(children: actions)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DownloadFailureDetails extends StatefulWidget {
  const _DownloadFailureDetails({
    required this.jobId,
    required this.pages,
    required this.scope,
    required this.enabled,
  });

  final String jobId;
  final List<DownloadPage> pages;
  final Object scope;
  final bool enabled;

  @override
  State<_DownloadFailureDetails> createState() =>
      _DownloadFailureDetailsState();
}

class _DownloadFailureDetailsState extends State<_DownloadFailureDetails> {
  Object? _expandedScope;
  bool _showAllPages = false;

  @override
  void didUpdateWidget(covariant _DownloadFailureDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope || oldWidget.jobId != widget.jobId) {
      _expandedScope = null;
      _showAllPages = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final expanded = _expandedScope == widget.scope;
    final pages = widget.pages.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final visiblePages = _showAllPages ? pages : pages.take(3).toList();
    final possibleCauses = <String>{
      for (final page in pages)
        if (page.failure != null) downloadFailureLabel(page.failure!),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DownloadTextAction(
          key: ValueKey('download-failures-${widget.jobId}'),
          label: expanded
              ? strings.downloadFailureDetailsCollapse
              : strings.downloadsPageChild9,
          onPressed: widget.enabled
              ? () => setState(() {
                  if (expanded) {
                    _expandedScope = null;
                    _showAllPages = false;
                  } else {
                    _expandedScope = widget.scope;
                  }
                })
              : null,
        ),
        if (expanded) ...[
          const SizedBox(height: 4),
          Container(
            key: ValueKey('download-failure-detail-card-${widget.jobId}'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final page in visiblePages)
                  Padding(
                    key: ValueKey(
                      'download-failure-detail-${widget.jobId}-${page.index}',
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          constraints: const BoxConstraints(minWidth: 24),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'P${page.index + 1}',
                            textAlign: TextAlign.center,
                            style: downloadText(
                              context,
                              9,
                              color: colors.error,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.downloadsPageTitle7(
                                  '${page.index + 1}',
                                ),
                                style: downloadText(context, 10),
                              ),
                              Text(
                                page.failure == null
                                    ? downloadStatusLabel(page.status)
                                    : downloadFailureLabel(page.failure!),
                                style: downloadText(
                                  context,
                                  9,
                                  color: colors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (pages.length > 3)
                  TextButton(
                    key: ValueKey('download-failure-more-${widget.jobId}'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: downloadText(context, 10),
                    ),
                    onPressed: widget.enabled
                        ? () => setState(() => _showAllPages = !_showAllPages)
                        : null,
                    child: Text(
                      _showAllPages
                          ? strings.downloadFailureCollapseMorePages
                          : strings.downloadFailureMorePages(
                              '${pages.length - visiblePages.length}',
                            ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (possibleCauses.isNotEmpty) ...[
                  Divider(height: 16, color: colors.outlineVariant),
                  Text(
                    strings.downloadFailurePossibleCauses,
                    style: downloadText(context, 10, weight: FontWeight.w600),
                  ),
                  for (final cause in possibleCauses)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        strings.downloadFailurePossibleCause(cause),
                        style: downloadText(context, 9, color: colors.error),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

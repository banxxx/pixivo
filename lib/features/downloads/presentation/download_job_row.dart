import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_management_components.dart';
import 'download_scope_guard.dart';

class DownloadJobRow extends ConsumerWidget {
  const DownloadJobRow({
    required this.job,
    required this.editing,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.onDelete,
    required this.onOpen,
    super.key,
  });
  final DownloadJob job;
  final bool editing, selected, enabled;
  final VoidCallback onSelect, onDelete, onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final controller = ref.read(downloadControllerProvider.notifier);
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
      if (job.isPaused && !gif)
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
      if (job.hasFailures || (job.isPaused && gif))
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
                child: AppImage(uri: job.thumbnail),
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
                        DownloadTextAction(
                          key: ValueKey('download-failures-${job.id}'),
                          label: s.downloadsPageChild9,
                          onPressed: enabled
                              ? () => _showFailures(context, ref, failed)
                              : null,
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

  void _showFailures(
    BuildContext context,
    WidgetRef ref,
    List<DownloadPage> pages,
  ) {
    final scope = ref.read(downloadActionScopeProvider);
    showAppBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (_) => DownloadScopeGuard(
        scope: scope,
        child: DownloadSheetFrame(
          title: context.l10n.downloadsPageChild16,
          children: [
            for (final page in pages)
              ListTile(
                title: Text(
                  context.l10n.downloadsPageTitle7('${page.index + 1}'),
                ),
                subtitle: Text(
                  page.failure == null
                      ? downloadStatusLabel(page.status)
                      : downloadFailureLabel(page.failure!),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

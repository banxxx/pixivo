import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';

import '../../../shared/widgets/app_image.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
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
    required this.onFailureDetails,
    required this.failureDetailsSelected,
    this.localOnly = false,
    super.key,
  });
  final DownloadJob job;
  final bool editing, selected, enabled;
  final bool failureDetailsSelected;
  final bool localOnly;
  final VoidCallback onSelect, onDelete, onOpen, onFailureDetails;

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
    final transferring = job.hasActivePages || job.isPaused;
    final inlineActions =
        transferring &&
        !large &&
        !editing &&
        !gif &&
        failed.isEmpty &&
        !localOnly;
    final showProgress =
        transferring &&
        job.pages.every(
          (page) =>
              page.status == DownloadPageStatus.completed ||
              (page.totalBytes ?? 0) > 0,
        );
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
    final palette = AppActionColors.of(context);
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
          icon: const Icon(Icons.pause_outlined, size: 13),
          muted: true,
          size: 10,
          onPressed: enabled ? () => controller.pause(job.id) : null,
        ),
      if (job.isPaused && !gif && !localOnly)
        DownloadTextAction(
          key: ValueKey('download-resume-${job.id}'),
          label: s.downloadsPageChild12,
          icon: const Icon(Icons.play_arrow_outlined, size: 14),
          size: 10,
          onPressed: enabled ? () => controller.resume(job.id) : null,
        ),
      if (job.hasActivePages || job.isPaused)
        DownloadTextAction(
          key: ValueKey('download-cancel-${job.id}'),
          label: s.cancel,
          semanticLabel: s.downloadsPageChild13,
          icon: const AppGlyphIcon(AppGlyph.close, size: 11),
          muted: true,
          size: 10,
          onPressed: enabled ? () => controller.cancel(job.id) : null,
        ),
      if (!localOnly && (job.hasFailures || (job.isPaused && gif)))
        FilledButton(
          key: ValueKey('download-retry-${job.id}'),
          style: FilledButton.styleFrom(
            backgroundColor: palette.fill,
            foregroundColor: palette.onFill,
            minimumSize: const Size(48, 28),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: Theme.of(context).textTheme.labelSmall!
                .copyWith(fontSize: 10, fontWeight: FontWeight.w600),
            tapTargetSize: MaterialTapTargetSize.padded,
          ).withoutPressOverlay(),
          onPressed: !enabled
              ? null
              : gif
              ? regenerate
              : () => controller.retry(job.id),
          child: Text(
            gif ? s.downloadsPageChild14 : s.retry,
            semanticsLabel: gif ? null : s.downloadsPageChild15,
            textAlign: TextAlign.center,
          ),
        ),
      if (job.hasFailures)
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 28),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            backgroundColor: DownloadStyle.panel(context),
            foregroundColor: colors.onSurfaceVariant,
            textStyle: Theme.of(context).textTheme.labelSmall!
                .copyWith(fontSize: 10, fontWeight: FontWeight.w400),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            tapTargetSize: MaterialTapTargetSize.padded,
          ).withoutPressOverlay(),
          onPressed: enabled ? onDelete : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppGlyphIcon(AppGlyph.trashOutline, size: 10),
              const SizedBox(width: 2),
              Flexible(child: Text(s.delete)),
            ],
          ),
        ),
      if (localOnly && !job.isCompleted && job.completedPages > 0)
        DownloadTextAction(
          key: ValueKey('download-local-open-${job.id}'),
          label: s.downloadsPageChild10,
          onPressed: enabled ? onOpen : null,
        ),
    ];
    final amount = gif && !job.isCompleted
        ? s.downloadsPageChildren8('${job.receivedBytes}', '${total ?? '—'}')
        : '${downloadBytes(received)}${total == null ? '' : ' / ${downloadBytes(total)}'}';
    final speed = active?.speedBytesPerSecond;
    final seconds = active?.remainingSeconds;
    final timing = [
      if (speed != null) '${downloadBytes(speed.round())}/s',
      if (seconds != null)
        s
            .downloadsPageChildren9('$seconds')
            .replaceFirst(RegExp(r'^\s*·\s*'), ''),
    ].join(' · ');
    final actionRow = Wrap(
      spacing: 2,
      alignment: WrapAlignment.end,
      children: actions,
    );
    final title = Text(
      key: ValueKey('download-title-${job.id}'),
      job.title.isEmpty ? s.untitledArtwork : job.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: downloadText(
        context,
        job.isCompleted ? 12 : 13,
        weight: FontWeight.w500,
      ),
    );
    return InkWell(
      onTap: editing && enabled ? onSelect : null,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          editing ? 0 : 20,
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
              CheckboxTheme(
                data: DownloadStyle.checks(context),
                child: Checkbox(
                  key: ValueKey('download-select-${job.id}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  value: selected,
                  onChanged: enabled ? (_) => onSelect() : null,
                ),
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
                  if (showProgress && !large)
                    Row(
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 6),
                        Text(
                          '${(job.progress * 100).floor()}%',
                          style: downloadText(
                            context,
                            10,
                            color: job.hasActivePages
                                ? palette.onSoft
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  else
                    title,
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        Text(
                          info,
                          style: downloadText(context, 9, secondary: true),
                        ),
                        Text(
                          amount,
                          style: downloadText(context, 9, secondary: true),
                        ),
                      ],
                    ),
                    if (transferring) ...[
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          key: ValueKey('download-progress-${job.id}'),
                          value: job.progress,
                          minHeight: 4,
                          color: job.hasActivePages
                              ? palette.fill
                              : DownloadStyle.muted(context),
                          backgroundColor: DownloadStyle.track(context),
                        ),
                      ),
                      if (inlineActions)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                timing,
                                style: downloadText(
                                  context,
                                  9,
                                  secondary: true,
                                ),
                              ),
                            ),
                            actionRow,
                          ],
                        )
                      else if (timing.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            timing,
                            style: downloadText(context, 9, secondary: true),
                          ),
                        ),
                    ],
                    if (failed.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      if (failed.first.failure case final failure?) ...[
                        Row(
                          children: [
                            AppGlyphIcon(
                              switch (failure.kind) {
                                DownloadFailureKind.network => AppGlyph.wifiOff,
                                DownloadFailureKind.timeout => AppGlyph.clock3,
                                _ => AppGlyph.circleAlert,
                              },
                              size: 11,
                              color: DownloadStyle.warning(context),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                downloadFailureLabel(failure),
                                style: downloadText(
                                  context,
                                  9,
                                  color: DownloadStyle.warning(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final page in failed.take(3))
                            _FailedPageTag(
                              key: ValueKey(
                                'download-failure-${job.id}-${page.index}',
                              ),
                              label: s.downloadsPageTitle7('${page.index + 1}'),
                            ),
                          if (failed.length > 3)
                            _FailedPageTag(
                              label: s.downloadsPageChildren10(
                                '${failed.length - 3}',
                              ),
                              summary: true,
                            ),
                        ],
                      ),
                      if (!editing)
                        DownloadTextAction(
                          key: ValueKey('download-failures-${job.id}'),
                          label: failureDetailsSelected
                              ? s.downloadFailureDetailsCollapse
                              : s.downloadsPageChild9,
                          onPressed: enabled ? onFailureDetails : null,
                        ),
                    ],
                    if (!editing && !sideActions && !inlineActions)
                      Align(alignment: Alignment.centerRight, child: actionRow),
                  ],
                ],
              ),
            ),
            if (job.isCompleted && editing && !large)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  downloadBytes(job.byteCount),
                  style: downloadText(context, 9, secondary: true),
                ),
              ),
            if (job.isCompleted && !editing)
              DownloadTextAction(
                key: ValueKey('download-open-${job.id}'),
                label: s.downloadsPageChild10,
                alignEnd: true,
                onPressed: enabled ? onOpen : null,
              ),
            if (sideActions) ...[
              const SizedBox(width: 10),
              SizedBox(
                width: 60,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: actions,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FailedPageTag extends StatelessWidget {
  const _FailedPageTag({required this.label, this.summary = false, super.key});

  final String label;
  final bool summary;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 20),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: summary
          ? DownloadStyle.panel(context)
          : DownloadStyle.warningSurface(context),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        label,
        style: downloadText(
          context,
          9,
          secondary: summary,
          color: summary ? null : DownloadStyle.warning(context),
        ),
      ),
    ),
  );
}

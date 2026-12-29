import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../settings/application/storage_usage_provider.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
import 'download_labels.dart';
import 'download_management_components.dart';

final class DownloadCleanupSelection {
  const DownloadCleanupSelection({
    required this.ids,
    required this.clearImages,
    required this.completed,
    required this.interrupted,
  });
  final Set<String> ids;
  final bool clearImages;
  final bool completed, interrupted;
  bool accepts(DownloadJob job) =>
      ids.contains(job.id) &&
      ((completed && job.isCompleted) ||
          (interrupted && !job.hasActivePages && !job.isCompleted));
}

class DownloadCleanupSheet extends ConsumerStatefulWidget {
  const DownloadCleanupSheet({required this.jobs, super.key});
  final List<DownloadJob> jobs;
  @override
  ConsumerState<DownloadCleanupSheet> createState() => _CleanupState();
}

class _CleanupState extends ConsumerState<DownloadCleanupSheet> {
  bool _completed = false, _failed = true, _images = false;
  bool _closed = false;
  int _revision = 0;
  bool _current(int revision) =>
      mounted &&
      !_closed &&
      revision == _revision &&
      ModalRoute.of(context)?.isCurrent == true &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);
  void _close(int revision, [DownloadCleanupSelection? selection]) {
    if (!_current(revision)) return;
    _closed = true;
    Navigator.pop(context, selection);
  }

  @override
  Widget build(BuildContext context) {
    final revision = _revision;
    final s = context.l10n;
    final cacheBytes = ref.watch(imageCacheUsageProvider).asData?.value;
    final completed = widget.jobs.where((j) => j.isCompleted).toList();
    final failed = widget.jobs
        .where((j) => !j.hasActivePages && !j.isCompleted)
        .toList();
    final jobs = [if (_completed) ...completed, if (_failed) ...failed];
    int knownBytes(List<DownloadJob> jobs) =>
        jobs.fold(0, (sum, j) => sum + j.byteCount);
    final known = knownBytes(jobs) + (_images ? cacheBytes ?? 0 : 0);
    return DownloadSheetFrame(
      key: const ValueKey('downloads-cleanup-sheet'),
      title: s.downloadsPageChildren11,
      onClose: () => _close(revision),
      children: [
        DownloadInsetPanel(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.downloadManageKnownBytes,
                          style: downloadText(context, 9, secondary: true),
                        ),
                        Text(
                          downloadBytes(known),
                          style: downloadText(context, 24),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${s.downloadsPageTitle8} · ${completed.length}',
                          style: downloadText(context, 9, secondary: true),
                        ),
                        Text(
                          '${s.downloadsPageTitle9} · ${failed.length}',
                          style: downloadText(context, 9, secondary: true),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_images && cacheBytes == null)
                  Text(
                    s.downloadsPageSubtitle,
                    style: downloadText(context, 9, secondary: true),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        DownloadInsetPanel(
          child: Column(
            children: [
              _option(
                keyName: 'cleanup-completed',
                title: s.downloadsPageTitle8,
                amount: downloadBytes(knownBytes(completed)),
                value: _completed,
                change: (v) {
                  if (_current(revision)) {
                    setState(() {
                      _completed = v;
                      _revision++;
                    });
                  }
                },
              ),

              _option(
                keyName: 'cleanup-failed',
                title: s.downloadsPageTitle9,
                amount: s.downloadManageKnownOnly(
                  downloadBytes(knownBytes(failed)),
                ),
                value: _failed,
                change: (v) {
                  if (_current(revision)) {
                    setState(() {
                      _failed = v;
                      _revision++;
                    });
                  }
                },
              ),

              _option(
                keyName: 'cleanup-images',
                title: s.downloadsPageTitle10,
                amount: cacheBytes == null ? '—' : downloadBytes(cacheBytes),
                value: _images,
                change: (v) {
                  if (_current(revision)) {
                    setState(() {
                      _images = v;
                      _revision++;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          s.downloadManageCleanupNote,
          style: downloadText(context, 9, secondary: true),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const ValueKey('cleanup-confirm'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: DownloadStyle.danger(context),
            foregroundColor: Colors.white,
            textStyle: downloadText(context, 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: jobs.isEmpty && !_images
              ? null
              : () => _close(
                  revision,
                  DownloadCleanupSelection(
                    ids: jobs.map((j) => j.id).toSet(),
                    clearImages: _images,
                    completed: _completed,
                    interrupted: _failed,
                  ),
                ),
          child: Text(
            jobs.isEmpty
                ? _images
                      ? s.downloadsPageChild17
                      : s.downloadsPageChild
                : s.downloadsPageChild18('${jobs.length}'),
          ),
        ),
        const SizedBox(height: 4),
        DownloadTextAction(
          label: s.cancel,
          muted: true,
          onPressed: () => _close(revision),
        ),
      ],
    );
  }

  Widget _option({
    required String keyName,
    required String title,
    required String amount,
    required bool value,
    required ValueChanged<bool> change,
  }) => CheckboxTheme(
    data: DownloadStyle.checks(context),
    child: ListTileTheme(
      data: const ListTileThemeData(horizontalTitleGap: 4, minLeadingWidth: 24),
      child: CheckboxListTile(
        key: ValueKey(keyName),
        controlAffinity: ListTileControlAffinity.leading,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: MediaQuery.textScalerOf(context).scale(11) > 15
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: downloadText(context, 11)),
                  Text(
                    amount,
                    style: downloadText(context, 10, secondary: true),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: Text(title, style: downloadText(context, 11)),
                  ),
                  Text(
                    amount,
                    style: downloadText(context, 10, secondary: true),
                  ),
                ],
              ),
        value: value,
        onChanged: (v) => change(v!),
      ),
    ),
  );
}

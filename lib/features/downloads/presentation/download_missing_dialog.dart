import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../domain/download_models.dart';
import 'download_confirmation_dialog.dart';

enum MissingDownloadAction { retry, remove, openAvailable }

class DownloadMissingDialog extends StatelessWidget {
  const DownloadMissingDialog({
    required this.job,
    required this.availablePages,
    required this.onSelected,
    this.allowNetworkActions = true,
    super.key,
  });
  final DownloadJob job;
  final int availablePages;
  final ValueChanged<MissingDownloadAction?> onSelected;
  final bool allowNetworkActions;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final canForget =
        job.pages.isNotEmpty &&
        job.pages.every(
          (p) =>
              p.status == DownloadPageStatus.missing &&
              p.relativePath == null &&
              p.originalRelativePath == null,
        );
    return DownloadConfirmationDialog(
      key: const ValueKey('download-missing-dialog'),
      title: s.downloadMissingTitle,
      message: s.downloadMissingBody(job.title),
      note: !allowNetworkActions
          ? s.downloadOfflineMissing
          : availablePages > 0
          ? s.downloadMissingPartial('$availablePages')
          : s.downloadMissingNote,
      icon: AppGlyph.image,
      missing: true,
      danger: true,
      minHeight: 330,
      actions: [
        DownloadDialogAction(
          key: const ValueKey('download-missing-cancel'),
          label: s.cancel,
          onPressed: () => onSelected(null),
        ),
        if (canForget)
          DownloadDialogAction(
            key: const ValueKey('download-missing-remove'),
            label: s.downloadMissingRemove,
            onPressed: () => onSelected(MissingDownloadAction.remove),
          ),
        if (availablePages > 0)
          DownloadDialogAction(
            key: const ValueKey('download-missing-available'),
            label: s.downloadMissingOpen,
            onPressed: () => onSelected(MissingDownloadAction.openAvailable),
          ),
        if (allowNetworkActions)
          DownloadDialogAction(
            key: const ValueKey('download-missing-retry'),
            label: job.kind == DownloadKind.animationGif
                ? s.downloadsPageChild14
                : s.downloadMissingRetry,
            primary: true,
            onPressed: () => onSelected(MissingDownloadAction.retry),
          ),
      ],
    );
  }
}

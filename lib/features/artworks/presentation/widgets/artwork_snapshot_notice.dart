import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

class ArtworkSnapshotNotice extends StatelessWidget {
  const ArtworkSnapshotNotice({
    required this.savedAt,
    required this.onRefresh,
    super.key,
  });

  final DateTime savedAt;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final date = savedAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final dateText = localizations.formatCompactDate(date);
    final timeText = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.artworkSnapshotNoticeChildren,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.artworkSnapshotNoticeChildren2(
                      (dateText).toString(),
                      (timeText).toString(),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onRefresh, child: Text(context.l10n.refresh)),
          ],
        ),
      ),
    );
  }
}

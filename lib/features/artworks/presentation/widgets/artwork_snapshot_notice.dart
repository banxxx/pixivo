import 'package:material_ui/material_ui.dart';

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
                    '正在显示本地快照',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '保存于 $dateText $timeText · 图片按本地缓存显示',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onRefresh, child: const Text('刷新')),
          ],
        ),
      ),
    );
  }
}

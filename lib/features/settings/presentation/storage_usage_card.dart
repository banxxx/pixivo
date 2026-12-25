import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_surface.dart';
import '../../downloads/presentation/download_labels.dart';

class StorageUsageCard extends StatelessWidget {
  const StorageUsageCard({
    required this.downloadBytesUsed,
    required this.cacheBytes,
    required this.availableBytes,
    super.key,
  });
  final int? downloadBytesUsed, cacheBytes, availableBytes;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final known = downloadBytesUsed != null && cacheBytes != null;
    final total = known ? downloadBytesUsed! + cacheBytes! : null;
    String bytes(int? value) => value == null ? '—' : downloadBytes(value);
    final label = TextStyle(
      fontSize: 11,
      height: 16 / 11,
      color: colors.onSurfaceVariant,
    );
    final large =
        MediaQuery.textScalerOf(context).scale(11) > 14 ||
        MediaQuery.sizeOf(context).width < 360;
    Widget legend(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Flexible(child: Text(text, style: label)),
      ],
    );
    return Tooltip(
      message: s.storageUsageScope,
      triggerMode: TooltipTriggerMode.longPress,
      child: AppSurface.frosted(
        emphasized: true,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, large ? 12 : 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: s.storageUsageScope,
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.storageUsageTitle, style: label),
                          Text(
                            bytes(total),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 30,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            s.storageAvailable(bytes(availableBytes)),
                            style: label,
                          ),
                        ],
                      )
                    : Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.storageUsageTitle, style: label),
                              Text(
                                bytes(total),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 30,
                                  height: 1.2,
                                  fontWeight: FontWeight.w500,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            s.storageAvailable(bytes(availableBytes)),
                            style: label,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 8,
                    child: total == null || total == 0
                        ? ColoredBox(color: colors.surfaceContainerHighest)
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (downloadBytesUsed! > 0)
                                Expanded(
                                  flex: downloadBytesUsed!,
                                  child: ColoredBox(color: colors.primary),
                                ),
                              if (downloadBytesUsed! > 0 && cacheBytes! > 0)
                                const SizedBox(width: 2),
                              if (cacheBytes! > 0)
                                Expanded(
                                  flex: cacheBytes!,
                                  child: const ColoredBox(
                                    color: Color(0xFFB6C2D8),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  legend(
                    colors.primary,
                    s.storageDownloadLegend(bytes(downloadBytesUsed)),
                  ),
                  legend(
                    const Color(0xFFB6C2D8),
                    s.storageCacheLegend(bytes(cacheBytes)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

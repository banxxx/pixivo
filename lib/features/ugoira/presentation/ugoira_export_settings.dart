import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../domain/ugoira.dart';

/// Read-only settings for the supported encoder; preview speed is not exported.
class UgoiraExportSettings extends StatelessWidget {
  const UgoiraExportSettings({required this.clip, super.key});
  final UgoiraClip clip;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final body = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontSize: 12,
      height: 1.6,
      fontWeight: FontWeight.w400,
      color: const Color(0xff656d78),
    );
    Widget row(String key, String label, String value) => Container(
      key: ValueKey('ugoira-export-$key'),
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            key: ValueKey('ugoira-export-$key-label'),
            style: body.copyWith(
              fontWeight: FontWeight.w500,
              color: const Color(0xff17181a),
            ),
          ),
          const SizedBox(height: 2),
          Text(value, key: ValueKey('ugoira-export-$key-value'), style: body),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.ugoiraFormatTitle,
          key: const ValueKey('ugoira-export-format-title'),
          style: body,
        ),
        const SizedBox(height: 10),
        Container(
          key: const ValueKey('ugoira-export-formats'),
          constraints: const BoxConstraints(minHeight: 28),
          alignment: Alignment.centerLeft,
          child: Container(
            key: const ValueKey('ugoira-export-gif'),
            padding: const EdgeInsets.fromLTRB(12, 3, 12, 5),
            decoration: BoxDecoration(
              color: const Color(0xffeaf0ff),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'GIF',
              style: body.copyWith(
                fontSize: 11,
                height: 16 / 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xff2f6bff),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        row('dimension', s.ugoiraDimensionTitle, s.ugoiraDimensionHint),
        const SizedBox(height: 10),
        row(
          'duration',
          s.ugoiraDurationTitle,
          s.ugoiraExportDuration(
            '${clip.frames.length}',
            (clip.metadata.durationMs / 1000).toStringAsFixed(2),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          key: const ValueKey('ugoira-export-encoding'),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                key: ValueKey('ugoira-export-info'),
                size: 16,
                color: Color(0xff656d78),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.ugoiraTimingHint,
                  key: const ValueKey('ugoira-export-timing'),
                  style: body.copyWith(fontSize: 10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.ugoiraForegroundHint,
          key: const ValueKey('ugoira-export-foreground'),
          style: body,
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

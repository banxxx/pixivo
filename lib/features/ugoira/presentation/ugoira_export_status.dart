import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../domain/ugoira.dart';

TextStyle ugoiraStatusText(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!.copyWith(
      fontSize: 12,
      height: 19 / 12,
      fontWeight: FontWeight.w400,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

/// Compact status copy grows with text scale inside the sheet's scroll body.
class UgoiraExportNotice extends StatelessWidget {
  const UgoiraExportNotice({
    required this.name,
    required this.message,
    required this.icon,
    this.danger = false,
    super.key,
  });
  final String name, message;
  final Widget icon;
  final bool danger;

  @override
  Widget build(BuildContext context) => Padding(
    key: ValueKey(name),
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: SizedBox.square(
            key: ValueKey('$name-icon'),
            dimension: 16,
            child: icon,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            key: ValueKey('$name-text'),
            style: ugoiraStatusText(context).copyWith(
              fontSize: 10,
              height: 1.6,
              color: danger ? CollectionStyle.warning(context) : null,
            ),
          ),
        ),
      ],
    ),
  );
}

class UgoiraExportProgress extends StatelessWidget {
  const UgoiraExportProgress({required this.progress, super.key});
  final UgoiraProgress progress;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final label = progress.completed == 0
        ? s.ugoiraExportPreparing
        : progress.fraction == null
        ? s.ugoiraExportProcessed('${progress.completed}')
        : s.ugoiraExportFrameProgress(
            '${progress.completed}',
            '${progress.total}',
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          key: const ValueKey('ugoira-export-progress-label'),
          style: ugoiraStatusText(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            key: const ValueKey('ugoira-export-progress-track'),
            value: progress.fraction,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            stopIndicatorRadius: 0,
            trackGap: 0,
            color: AppActionColors.of(context).onSoft,
            backgroundColor: CollectionStyle.raised(context),
            semanticsLabel: s.ugoiraExportingTitle,
            semanticsValue: progress.fraction == null ? label : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.ugoiraKeepOpen,
          key: const ValueKey('ugoira-export-keep-open'),
          style: ugoiraStatusText(context),
        ),
        const SizedBox(height: 10),
        UgoiraExportNotice(
          name: 'ugoira-export-after-hint',
          message: s.ugoiraAfterExportHint,
          icon: Icon(
            Icons.info_outline,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

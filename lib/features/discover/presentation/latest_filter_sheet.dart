import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_chip_label.dart';
import '../../../shared/widgets/app_filter_sheet.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/latest_filters.dart';

class LatestFilterSheet extends ConsumerStatefulWidget {
  const LatestFilterSheet({required this.initial, super.key});
  final LatestFilters initial;
  @override
  ConsumerState<LatestFilterSheet> createState() => _LatestFilterSheetState();
}

class _LatestFilterSheetState extends ConsumerState<LatestFilterSheet> {
  late LatestFilters draft = widget.initial;
  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (previous, next) {
      if (previous != next && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    });
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T value,
      ValueChanged<T> change,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            height: 18 / 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final entry in values)
              AppFilterOption(
                buttonKey: ValueKey('latest-filter-$name-${entry.$1}'),
                label: entry.$2,
                selected: value == entry.$1,
                onTap: () => setState(() => change(entry.$1)),
              ),
          ],
        ),
      ],
    );
    return AppFilterSheet(
      id: 'latest-filter',
      title: l.latestFilterTitle,
      contentHeight: MediaQuery.textScalerOf(context).scale(14) > 21
          ? 500
          : 410,
      onReset: () => setState(() => draft = LatestFilters(kind: draft.kind)),
      onApply: () => Navigator.pop(context, draft),
      applyLabel: l.latestApply,
      applyIcon: AppGlyph.sliders,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section(
            'period',
            l.latestTimeRange,
            [
              (LatestPeriod.all, l.all),
              (LatestPeriod.day, l.latestDay),
              (LatestPeriod.threeDays, l.latestThreeDays),
              (LatestPeriod.week, l.latestWeek),
            ],
            draft.period,
            (v) => draft = draft.copyWith(period: v),
          ),
          section(
            'ai',
            l.latestAiWorks,
            [
              (LatestAi.all, l.all),
              (LatestAi.nonAi, l.latestNonAi),
              (LatestAi.generated, l.latestOnlyAi),
            ],
            draft.ai,
            (v) => draft = draft.copyWith(ai: v),
          ),
          section(
            'restricted',
            l.latestContentRating,
            [(false, l.latestHideRestricted), (true, l.latestShowRestricted)],
            draft.showRestricted,
            (v) => draft = draft.copyWith(showRestricted: v),
          ),
          Text(
            l.latestRestrictedHint,
            style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
          ),
          Row(
            children: [
              const AppGlyphIcon(AppGlyph.layers, size: 14),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l.latestMultiPage,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              AppSwitch(
                key: const ValueKey('latest-filter-multiple'),
                value: draft.multiplePagesOnly,
                semanticLabel: l.latestMultiPage,
                onChanged: (v) => setState(
                  () => draft = draft.copyWith(multiplePagesOnly: v),
                ),
              ),
            ],
          ),
          Text(
            l.latestFilterNote,
            style: TextStyle(
              fontSize: 10,
              height: 15 / 10,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

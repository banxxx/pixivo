import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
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
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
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
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final entry in values)
                Semantics(
                  selected: entry.$1 == value,
                  inMutuallyExclusiveGroup: true,
                  child: InkWell(
                    key: ValueKey('latest-filter-$name-${entry.$1}'),
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => change(entry.$1)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: entry.$1 == value
                                ? colors.primary.withValues(alpha: .1)
                                : colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 11,
                                height: 16 / 11,
                                color: entry.$1 == value
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: entry.$1 == value
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    return AppFrostedModalSurface(
      sheet: true,
      child: SizedBox(
        key: const ValueKey('latest-filter-sheet'),
        height: 500 + MediaQuery.paddingOf(context).bottom,
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final title = Text(
                    l.latestFilterTitle,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                  final reset = TextButton(
                    key: const ValueKey('latest-filter-reset'),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onSurfaceVariant,
                      textStyle: Theme.of(context).textTheme.labelSmall!
                          .copyWith(fontSize: 12),
                    ).withoutPressOverlay(),
                    onPressed: () =>
                        setState(() => draft = LatestFilters(kind: draft.kind)),
                    child: Text(l.latestReset),
                  );
                  final close = IconButton(
                    key: const ValueKey('latest-filter-close'),
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    padding: const EdgeInsets.all(6),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: .8),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: AppGlyphIcon(AppGlyph.close, size: 18),
                      ),
                    ),
                  );
                  final wideTitle =
                      MediaQuery.textScalerOf(context).scale(24) * 4;
                  if (wideTitle + 130 > constraints.maxWidth) {
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: title),
                            close,
                          ],
                        ),
                        Align(alignment: Alignment.centerRight, child: reset),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: title),
                      reset,
                      close,
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('latest-filter-body'),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                      [
                        (false, l.latestHideRestricted),
                        (true, l.latestShowRestricted),
                      ],
                      draft.showRestricted,
                      (v) => draft = draft.copyWith(showRestricted: v),
                    ),
                    Text(
                      l.latestRestrictedHint,
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.onSurfaceVariant,
                      ),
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
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: AppButton(
                        variant: AppButtonVariant.secondary,
                        onPressed: () => Navigator.pop(context),
                        child: Text(l.cancel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        key: const ValueKey('latest-filter-apply'),
                        onPressed: () => Navigator.pop(context, draft),
                        child: Text(l.latestApply),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

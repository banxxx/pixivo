import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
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
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final actions = AppActionColors.of(context);
    final colors = theme.colorScheme.copyWith(
      primary: actions.fill,
      onPrimary: actions.onFill,
      onSurface: dark ? AppColors.commentDarkText : null,
      onSurfaceVariant: dark ? AppColors.commentDarkTextSecondary : null,
      surfaceContainerLow: dark ? AppColors.commentDarkSurface : null,
      surfaceContainerHighest: dark ? AppColors.commentDarkBorder : null,
      outlineVariant: dark ? AppColors.commentDarkBorder : null,
    );
    final chips = theme.copyWith(
      colorScheme: colors.copyWith(
        primary: actions.onSoft,
        primaryContainer: actions.soft,
      ),
    );
    final selectedBorder = !dark
        ? null
        : actions.soft == AppColors.darkAccentSoft
        ? const Color(0xFF6E91CC)
        : actions.onSoft.withValues(alpha: .75);
    final hintStyle = TextStyle(
      fontSize: 10,
      height: 1.4,
      color: colors.onSurfaceVariant,
    );
    const emphasis = FontWeight(440);
    final scale = MediaQuery.textScalerOf(context);
    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T value,
      ValueChanged<T> change, {
      String? hint,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A 24px pill already has 12px above and below within its hit area.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                height: scale.scale(12) > 12 ? 1.5 : 14 / 12,
                fontWeight: emphasis,
                color: colors.onSurface,
              ),
            ),
            if (hint != null) Text(hint, style: hintStyle),
          ],
        ),
        Theme(
          data: chips,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final entry in values)
                AppFilterOption(
                  buttonKey: ValueKey('latest-filter-$name-${entry.$1}'),
                  label: entry.$2,
                  selected: value == entry.$1,
                  selectedBorder: selectedBorder,
                  selectedWeight: emphasis,
                  trailingGap: 2,
                  onTap: () => setState(() => change(entry.$1)),
                ),
            ],
          ),
        ),
      ],
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: colors,
        textTheme: theme.textTheme.apply(bodyColor: colors.onSurface),
      ),
      child: AppFilterSheet(
        id: 'latest-filter',
        title: l.latestFilterTitle,
        elevatedFrost: true,
        closeSurface: dark ? null : colors.surface,
        titleWeight: emphasis,
        contentHeight: scale.scale(14) > 21 ? 500 : 410,
        onReset: () => setState(() => draft = LatestFilters(kind: draft.kind)),
        onApply: () => Navigator.pop(context, draft),
        applyLabel: l.latestApply,
        applyIcon: AppGlyph.slidersHorizontal,
        applyLabelStyle: const TextStyle(
          fontWeight: emphasis,
          letterSpacing: 0,
        ),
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
              hint: l.latestRestrictedHint,
            ),
            Row(
              children: [
                AppGlyphIcon(
                  AppGlyph.layersOutline,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    l.latestMultiPage,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                AppSwitch(
                  key: const ValueKey('latest-filter-multiple'),
                  trackPadding: const EdgeInsetsDirectional.fromSTEB(
                    4,
                    2,
                    0,
                    2,
                  ),
                  inactiveBorder: dark ? AppColors.commentDarkTextMuted : null,
                  value: draft.multiplePagesOnly,
                  semanticLabel: l.latestMultiPage,
                  onChanged: (v) => setState(
                    () => draft = draft.copyWith(multiplePagesOnly: v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: AppGlyphIcon(
                    AppGlyph.infoOutline,
                    size: 12,
                    color: dark
                        ? AppColors.commentDarkTextMuted
                        : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(child: Text(l.latestFilterNote, style: hintStyle)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

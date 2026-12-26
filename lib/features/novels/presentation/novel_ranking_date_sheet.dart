import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../discover/presentation/ranking_calendar.dart';
import '../../discover/presentation/ranking_colors.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../discover/application/ranking_date.dart';
import '../application/novel_ranking_providers.dart';

typedef NovelRankingDateChoice = ({String? date});

class NovelRankingDateSheet extends ConsumerStatefulWidget {
  const NovelRankingDateSheet({required this.scope, this.date, super.key});
  final Object scope;
  final String? date;
  @override
  ConsumerState<NovelRankingDateSheet> createState() =>
      _NovelRankingDateSheetState();
}

class _NovelRankingDateSheetState extends ConsumerState<NovelRankingDateSheet> {
  late String? _date = widget.date;
  late DateTime _month = () {
    final day =
        parseRankingDate(_date ?? '') ??
        rankingCalendarToday(ref.read(rankingClockProvider)());
    return DateTime.utc(day.year, day.month);
  }();
  @override
  Widget build(BuildContext context) {
    if (widget.scope != ref.watch(novelRankingScopeProvider)) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) {
          Navigator.of(context).removeRoute(route!);
        }
      });
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final today = rankingCalendarToday(ref.read(rankingClockProvider)());
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final cells = rankingMonthCells(_month);
    final valid =
        _date == null ||
        checkedNovelRankingDate(_date, ref.read(rankingClockProvider)()) ==
            _date;
    final colors = rankingColors(context);
    final safe = MediaQuery.paddingOf(context).bottom;
    void submit() {
      if (_date != null &&
          checkedNovelRankingDate(_date, ref.read(rankingClockProvider)()) !=
              _date) {
        return;
      }
      Navigator.pop(context, (date: _date));
    }

    Widget arrow({required bool previous}) {
      final next = DateTime.utc(
        _month.year,
        _month.month + (previous ? -1 : 1),
      );
      final enabled = next.year >= 2007 && !next.isAfter(today);
      return IconButton(
        key: ValueKey(previous ? 'nr-month-prev' : 'nr-month-next'),
        tooltip: previous ? l.novelRankPreviousMonth : l.novelRankNextMonth,
        onPressed: enabled ? () => setState(() => _month = next) : null,
        padding: const EdgeInsets.only(bottom: 4),
        color: colors.onSurfaceVariant,
        disabledColor: colors.rankingMuted,
        icon: AppGlyphIcon(
          previous ? AppGlyph.chevronLeft : AppGlyph.chevronRight,
          size: previous ? 22 : 18,
        ),
      );
    }

    final labelStyle = TextStyle(
      fontSize: 12,
      height: 17 / 12,
      fontWeight: const FontWeight(460),
      color: colors.onSurface,
    );
    return AppFrostedModalSurface(
      key: const ValueKey('nr-date-sheet'),
      sheet: true,
      elevatedFrost: true,
      child: SizedBox(
        height: large
            ? MediaQuery.sizeOf(context).height * .88
            : (cells.length > 35 ? 518.0 : 470.0) + safe,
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
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.novelRankChooseDate,
                      style: TextStyle(
                        fontSize: 24,
                        height: 35 / 24,
                        fontWeight: const FontWeight(450),
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  AppSheetCloseButton(
                    elevatedFrost: true,
                    buttonKey: const ValueKey('nr-date-close'),
                    tooltip: l.close,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        arrow(previous: true),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              l.novelRankMonthHeading(
                                _month.year,
                                _month.month,
                              ),
                              key: const ValueKey('nr-month'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                height: 22 / 15,
                                fontWeight: const FontWeight(470),
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        arrow(previous: false),
                      ],
                    ),
                    RankingCalendar(
                      novels: true,
                      month: _month,
                      today: today,
                      selected: parseRankingDate(_date ?? ''),
                      onSelected: (day) =>
                          setState(() => _date = formatRankingDate(day)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                l.novelRankDateHint,
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.4,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          TextButton(
                            key: const ValueKey('nr-date-latest'),
                            onPressed: () => setState(() => _date = null),
                            style: TextButton.styleFrom(
                              alignment: Alignment.topCenter,
                              padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
                              minimumSize: Size(60, large ? 48 : 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: colors.primary,
                            ),
                            child: Text(
                              l.novelRankLatest,
                              style: const TextStyle(fontSize: 10, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, safe),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: TextButton(
                      key: const ValueKey('nr-date-cancel'),
                      onPressed: () => Navigator.pop(context),
                      style: appSheetButtonStyle(context, secondary: true)
                          .copyWith(
                            backgroundColor: WidgetStatePropertyAll(
                              colors.surfaceContainerLow,
                            ),
                          ),
                      child: Text(l.cancel, style: labelStyle),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('nr-date-apply'),
                      onPressed: valid ? submit : null,
                      style: appSheetButtonStyle(context).copyWith(
                        backgroundColor: WidgetStatePropertyAll(
                          colors.rankingAction,
                        ),
                      ),
                      child: Text(
                        l.novelRankView,
                        style: labelStyle.copyWith(
                          color: colors.onRankingAction,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

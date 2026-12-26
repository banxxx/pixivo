import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/ranking_date.dart';
import 'ranking_colors.dart';

/// Monday-first month shared by artwork and novel rankings.
class RankingCalendar extends StatelessWidget {
  const RankingCalendar({
    required this.month,
    required this.today,
    required this.selected,
    required this.onSelected,
    this.novels = false,
    super.key,
  });
  final DateTime month, today;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;
  final bool novels;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final colors = rankingColors(context);
    final l = context.l10n;
    final cells = rankingMonthCells(month);
    return LayoutBuilder(
      builder: (context, constraints) {
        // A 52 × 48 target contains a centered 46 × 44 tile at 390px.
        final width = math.max(
          math.max(48.0, 32 * scale) * 7,
          constraints.maxWidth - 6,
        );
        final rowHeight = math.max(48.0, 28 * scale);
        final weekdays = l.novelRankWeekdays.split(' ');
        final blue = novels || colors.brightness == Brightness.dark;
        final selection = blue ? colors.rankingAction : colors.onSurface;
        final onSelection = blue ? colors.onRankingAction : colors.surface;

        Widget dayCell(DateTime? date) {
          if (date == null) return const SizedBox.shrink();
          final enabled = !date.isAfter(today);
          final active = date == selected;
          final markToday = !novels && date == today;
          final foreground = active
              ? onSelection
              : markToday
              ? colors.primary
              : enabled
              ? colors.onSurface
              : novels
              ? colors.rankingMuted
              : colors.onSurfaceVariant;
          final tap = enabled ? () => onSelected(date) : null;
          final tile = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            child: DecoratedBox(
              key: active
                  ? ValueKey(
                      novels ? 'nr-selected-day' : 'ranking-selected-day',
                    )
                  : null,
              decoration: BoxDecoration(
                color: active ? selection : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${date.day}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      height: 16 / 13,
                      fontWeight: active || markToday
                          ? const FontWeight(440)
                          : FontWeight.w400,
                      color: foreground,
                    ),
                  ),
                  if (markToday) ...[
                    const SizedBox(height: 2),
                    Container(
                      key: const ValueKey('ranking-today-dot'),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: foreground,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
          final value = formatRankingDate(date);
          return Semantics(
            selected: active,
            button: true,
            enabled: enabled,
            label: DateFormat.yMd(l.localeName).format(date),
            excludeSemantics: true,
            onTap: tap,
            child: novels
                ? TextButton(
                    key: ValueKey('nr-day-$value'),
                    onPressed: tap,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.center,
                      minimumSize: const Size(48, 48),
                    ),
                    child: SizedBox.expand(child: tile),
                  )
                : InkWell(
                    key: ValueKey('ranking-day-$value'),
                    onTap: tap,
                    borderRadius: BorderRadius.circular(10),
                    child: tile,
                  ),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  SizedBox(
                    height: math.max(24, 24 * scale),
                    child: Row(
                      children: [
                        for (final weekday in weekdays)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Center(
                                child: Text(
                                  weekday,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 16 / 11,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (var row = 0; row < cells.length ~/ 7; row++)
                    SizedBox(
                      height: rowHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var col = 0; col < 7; col++)
                            Expanded(child: dayCell(cells[row * 7 + col])),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

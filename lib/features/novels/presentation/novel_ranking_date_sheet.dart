import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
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
    return AppFrostedModalSurface(
      key: const ValueKey('nr-date-sheet'),
      sheet: true,
      child: SizedBox(
        height: large ? MediaQuery.sizeOf(context).height * .88 : 504,
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDE0E6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: large ? 64 : 48,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.novelRankChooseDate,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('nr-date-close'),
                      tooltip: l.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(
                      height: large ? 60 : 44,
                      child: Row(
                        children: [
                          IconButton(
                            key: const ValueKey('nr-month-prev'),
                            tooltip: l.novelRankPreviousMonth,
                            onPressed: _month.year == 2007 && _month.month == 1
                                ? null
                                : () => setState(
                                    () => _month = DateTime.utc(
                                      _month.year,
                                      _month.month - 1,
                                    ),
                                  ),
                            icon: const Icon(Icons.chevron_left, size: 20),
                          ),
                          Expanded(
                            child: Text(
                              l.novelRankMonthHeading(
                                _month.year,
                                _month.month,
                              ),
                              key: const ValueKey('nr-month'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('nr-month-next'),
                            tooltip: l.novelRankNextMonth,
                            onPressed:
                                DateTime.utc(
                                  _month.year,
                                  _month.month + 1,
                                ).isAfter(today)
                                ? null
                                : () => setState(
                                    () => _month = DateTime.utc(
                                      _month.year,
                                      _month.month + 1,
                                    ),
                                  ),
                            icon: const Icon(Icons.chevron_right, size: 20),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: large ? 40 : 24,
                      child: Row(
                        children: [
                          for (final day in l.novelRankWeekdays.split(' '))
                            Expanded(
                              child: Text(
                                day,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cells.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 4,
                          mainAxisExtent: large ? 52 : 44,
                        ),
                        itemBuilder: (_, i) {
                          final day = cells[i];
                          if (day == null) return const SizedBox.shrink();
                          final value = formatRankingDate(day),
                              selected = _date == formatRankingDate(day);
                          return TextButton(
                            key: ValueKey('nr-day-$value'),
                            onPressed: day.isAfter(today)
                                ? null
                                : () => setState(() => _date = value),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              backgroundColor: selected
                                  ? const Color(0xFF2F6BFF)
                                  : Colors.transparent,
                              foregroundColor: selected
                                  ? Colors.white
                                  : Theme.of(context).colorScheme.onSurface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ).withoutPressOverlay(),
                            child: Text(
                              '${day.day}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.novelRankDateHint,
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const ValueKey('nr-date-latest'),
                            onPressed: () => setState(() => _date = null),
                            style: TextButton.styleFrom(
                              minimumSize: Size(72, large ? 48 : 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              l.novelRankLatest,
                              style: const TextStyle(fontSize: 10),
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
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: large ? 90 : 92,
                    child: TextButton(
                      key: const ValueKey('nr-date-cancel'),
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        minimumSize: Size.fromHeight(large ? 64 : 48),
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .onSurface,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHigh,
                      ).withoutPressOverlay(),
                      child: Text(
                        l.cancel,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('nr-date-apply'),
                      onPressed: valid
                          ? () {
                              if (_date != null &&
                                  checkedNovelRankingDate(
                                        _date,
                                        ref.read(rankingClockProvider)(),
                                      ) !=
                                      _date) {
                                return;
                              }
                              Navigator.pop(context, (date: _date));
                            }
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: Size.fromHeight(large ? 64 : 48),
                      ),
                      child: Text(
                        l.novelRankView,
                        style: const TextStyle(fontSize: 12),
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

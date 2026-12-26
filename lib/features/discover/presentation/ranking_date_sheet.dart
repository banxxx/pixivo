import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/feed_query.dart';
import '../application/ranking_date.dart';
import 'ranking_calendar.dart';
import 'ranking_colors.dart';
import 'ranking_controls.dart';

class RankingDateSheet extends ConsumerStatefulWidget {
  const RankingDateSheet({
    required this.initialDate,
    required this.today,
    required this.mode,
    this.allowLatest = false,
    super.key,
  });
  final String? initialDate;
  final DateTime today;
  final RankingMode mode;
  final bool allowLatest;

  @override
  ConsumerState<RankingDateSheet> createState() => _RankingDateSheetState();
}

class _RankingDateSheetState extends ConsumerState<RankingDateSheet> {
  late DateTime selected =
      parseRankingDate(widget.initialDate ?? '') ?? widget.today;
  late DateTime month = DateTime.utc(selected.year, selected.month);
  late final input = TextEditingController(text: formatRankingDate(selected));
  final form = GlobalKey<FormState>();
  bool typing = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void choose(DateTime date) => setState(() {
    selected = date;
    input.text = formatRankingDate(date);
  });
  void submit() {
    if (typing && !form.currentState!.validate()) return;
    final date = typing ? parseRankingDate(input.text.trim()) : selected;
    if (date == null || date.isAfter(widget.today)) return;
    Navigator.pop(context, formatRankingDate(date));
  }

  void toggleInput() {
    if (typing) {
      if (!form.currentState!.validate()) return;
      final date = parseRankingDate(input.text.trim())!;
      selected = date;
      month = DateTime.utc(date.year, date.month);
      FocusScope.of(context).unfocus();
    }
    setState(() => typing = !typing);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (previous, next) {
      if (previous != next && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    });
    final daily = widget.mode == RankingMode.day;
    final colors = rankingColors(context);
    final showQueryDates = !ref.watch(demoInteractionsProvider);
    final l = context.l10n;
    final weekly = widget.mode == RankingMode.week;
    final monthly = widget.mode == RankingMode.month;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final sixRows = daily && rankingMonthCells(month).length > 35;
    final prevEnabled = monthly
        ? month.year > 1
        : month.year > 1 || month.month > 1;
    final nextEnabled = monthly
        ? month.year < widget.today.year
        : DateTime.utc(month.year, month.month + 1).isBefore(widget.today) ||
              DateTime.utc(month.year, month.month + 1) == widget.today;
    Widget navigation() {
      final label = Text(
        (monthly ? DateFormat.y(l.localeName) : DateFormat.yMMMM(l.localeName))
            .format(month),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 15,
          height: 22 / 15,
          color: colors.onSurface,
          fontWeight: const FontWeight(470),
        ),
      );
      Widget arrow({required bool previous}) {
        final enabled = previous ? prevEnabled : nextEnabled;
        final step = previous ? -1 : 1;
        return IconButton(
          key: ValueKey(previous ? 'ranking-prev-month' : 'ranking-next-month'),
          tooltip: previous
              ? monthly
                    ? l.rankingPreviousYear
                    : l.rankingPreviousMonth
              : monthly
              ? l.rankingNextYear
              : l.rankingNextMonth,
          onPressed: enabled
              ? () => setState(() {
                  month = monthly
                      ? DateTime.utc(month.year + step, month.month)
                      : DateTime.utc(month.year, month.month + step);
                })
              : null,
          padding: const EdgeInsets.only(bottom: 4),
          color: colors.onSurfaceVariant,
          disabledColor: colors.rankingMuted,
          icon: AppGlyphIcon(
            previous ? AppGlyph.chevronLeft : AppGlyph.chevronRight,
            size: previous ? 22 : 18,
          ),
        );
      }

      return Row(
        children: [
          arrow(previous: true),
          Expanded(
            child: Tooltip(
              message: l.rankingEnterDate,
              triggerMode: TooltipTriggerMode.longPress,
              child: TextButton(
                key: const ValueKey('ranking-date-input-toggle'),
                onPressed: toggleInput,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(bottom: 6),
                ),
                child: label,
              ),
            ),
          ),
          arrow(previous: false),
        ],
      );
    }

    Widget months() => Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      child: Column(
        children: [
          for (var row = 0; row < 4; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  for (var col = 0; col < 3; col++) ...[
                    if (col > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final candidate = DateTime.utc(
                            month.year,
                            row * 3 + col + 1,
                          );
                          final enabled = !candidate.isAfter(widget.today);
                          final active =
                              selected.year == candidate.year &&
                              selected.month == candidate.month;
                          void select() => choose(
                            rankingMonthQueryDate(
                              candidate,
                              selected,
                              widget.today,
                            ),
                          );
                          return Semantics(
                            selected: active,
                            button: true,
                            enabled: enabled,
                            label: DateFormat.yMMMM(l.localeName)
                                .format(candidate),
                            excludeSemantics: true,
                            onTap: enabled ? select : null,
                            child: InkWell(
                              key: ValueKey(
                                'ranking-month-${candidate.year}-${candidate.month}',
                              ),
                              onTap: enabled ? select : null,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                height: math.max(48, 28 * scale),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: active
                                      ? colors.rankingAction
                                      : colors.surfaceContainerLow,
                                ),
                                child: Text(
                                  DateFormat.MMM(l.localeName)
                                      .format(candidate),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 17 / 12,
                                    fontWeight: active
                                        ? const FontWeight(460)
                                        : FontWeight.w400,
                                    color: active
                                        ? colors.onRankingAction
                                        : colors.onSurface.withValues(
                                            alpha: enabled ? 1 : .4,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
    Widget weekRow(RankingWeekChoice week) {
      final active = week.queryDate == selected;
      final current = week.contains(widget.today);
      final range = rankingWeekLabel(week.start, l.localeName);
      final query = formatRankingDate(week.queryDate);
      void select() => choose(week.queryDate);
      return Semantics(
        selected: active,
        button: true,
        excludeSemantics: true,
        label: l.rankingWeekQuery(range, query),
        onTap: select,
        child: InkWell(
          key: ValueKey('ranking-week-${formatRankingDate(week.start)}'),
          onTap: select,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Container(
              key: ValueKey(
                'ranking-week-tile-${formatRankingDate(week.start)}',
              ),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: active
                    ? colors.rankingSelected
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              // Paint the stroke without shifting the range or badge.
              foregroundDecoration:
                  active && colors.brightness == Brightness.dark
                  ? BoxDecoration(
                      border: Border.all(color: const Color(0xFF6E91CC)),
                      borderRadius: BorderRadius.circular(10),
                    )
                  : null,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                spacing: 6,
                children: [
                  Text(
                    range,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      fontWeight: active
                          ? const FontWeight(460)
                          : FontWeight.w400,
                      color: active ? colors.primary : colors.onSurface,
                    ),
                  ),
                  if (showQueryDates)
                    Text(
                      l.rankingQueryDate(query),
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  if (current)
                    Container(
                      key: const ValueKey('ranking-this-week'),
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.rankingAction,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          l.rankingThisWeek,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            height: 13 / 9,
                            fontWeight: const FontWeight(460),
                            color: colors.onRankingAction,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget weeks() => Padding(
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final week in rankingWeekChoices(
            month,
            widget.today,
            selected: selected,
          ))
            weekRow(week),
        ],
      ),
    );
    Widget action({required bool apply}) {
      final label = apply ? l.confirmAction : l.cancel;
      final onPressed = apply ? submit : () => Navigator.pop(context);
      final key = ValueKey(
        apply ? 'ranking-date-apply' : 'ranking-date-cancel',
      );
      final background = apply
          ? colors.rankingAction
          : colors.surfaceContainerLow;
      final foreground = apply
          ? colors.onRankingAction
          : colors.onSurfaceVariant;
      return FilledButton(
        key: key,
        onPressed: onPressed,
        style: appSheetButtonStyle(context, secondary: !apply).copyWith(
          backgroundColor: WidgetStatePropertyAll(background),
          foregroundColor: WidgetStatePropertyAll(foreground),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            height: 19 / 13,
            fontWeight: apply ? const FontWeight(430) : FontWeight.w400,
          ),
        ),
      );
    }

    // C2 reserves five weeks. Months with a sixth row grow when space allows.
    final height = sixRows ? 518.0 : 470.0;
    return AppFrostedModalSurface(
      sheet: true,
      elevatedFrost: true,
      child: SizedBox(
        key: const ValueKey('ranking-date-sheet'),
        height:
            height +
            MediaQuery.paddingOf(context).bottom +
            MediaQuery.viewInsetsOf(context).bottom,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              if (!keyboard)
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
                        monthly
                            ? l.rankingChooseMonth
                            : weekly
                            ? l.rankingChooseWeek
                            : l.rankingPageTitle2,
                        maxLines: keyboard ? 1 : null,
                        overflow: keyboard ? TextOverflow.ellipsis : null,
                        style: TextStyle(
                          fontSize: keyboard ? 18 : 24,
                          height: 35 / 24,
                          color: colors.onSurface,
                          fontWeight: const FontWeight(450),
                        ),
                      ),
                    ),
                    AppSheetCloseButton(
                      elevatedFrost: true,
                      buttonKey: const ValueKey('ranking-date-close'),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('ranking-date-body'),
                  padding: EdgeInsets.symmetric(horizontal: typing ? 16 : 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!typing) navigation(),
                      if (!keyboard && typing)
                        Wrap(
                          alignment: WrapAlignment.end,
                          children: [
                            if (widget.allowLatest)
                              TextButton(
                                key: const ValueKey('ranking-filter-latest'),
                                onPressed: () => Navigator.pop(context, ''),
                                child: Text(l.rankingPageLabel),
                              ),
                            TextButton.icon(
                              key: const ValueKey('ranking-date-input-toggle'),
                              onPressed: toggleInput,
                              icon: AppGlyphIcon(AppGlyph.calendar, size: 16),
                              label: Text(l.rankingUseCalendar),
                            ),
                          ],
                        ),
                      if (typing)
                        Form(
                          key: form,
                          child: TextFormField(
                            key: const ValueKey('ranking-date-input'),
                            controller: input,
                            keyboardType: TextInputType.datetime,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              labelText: l.rankingPageLabelText,
                              hintText: 'YYYY-MM-DD',
                              helperText: keyboard
                                  ? null
                                  : l.rankingPageHelperText,
                              helperMaxLines: 3,
                              errorMaxLines: 3,
                              errorStyle: const TextStyle(
                                fontSize: 11,
                                height: 16 / 11,
                              ),
                            ),
                            validator: (value) {
                              final date = parseRankingDate(
                                value?.trim() ?? '',
                              );
                              return date == null
                                  ? l.rankingPageValidator
                                  : date.isAfter(widget.today)
                                  ? l.rankingPageValidator2
                                  : null;
                            },
                            onFieldSubmitted: (_) => submit(),
                          ),
                        )
                      else if (weekly)
                        weeks()
                      else if (monthly)
                        months()
                      else
                        RankingCalendar(
                          month: month,
                          today: widget.today,
                          selected: selected,
                          onSelected: choose,
                        ),
                      if (!typing)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            6,
                            daily
                                ? 2
                                : weekly
                                ? 3
                                : 0,
                            6,
                            10,
                          ),
                          child: Container(
                            key: const ValueKey('ranking-calendar-note'),
                            alignment: Alignment.center,
                            constraints: const BoxConstraints(minHeight: 20),
                            child: Text(
                              daily
                                  ? l.rankingCalendarNote
                                  : monthly
                                  ? (showQueryDates
                                        ? l.rankingMonthNote(
                                            formatRankingDate(selected),
                                          )
                                        : l.rankingMonthLimit)
                                  : showQueryDates
                                  ? l.rankingWeekNote(
                                      formatRankingDate(selected),
                                    )
                                  : l.rankingWeekLimit,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.4,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: math.max(92, 64 * scale),
                        child: action(apply: false),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: action(apply: true)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

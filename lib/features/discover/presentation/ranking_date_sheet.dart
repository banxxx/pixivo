import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/feed_query.dart';
import '../application/ranking_date.dart';

class RankingDateSheet extends ConsumerStatefulWidget {
  const RankingDateSheet({
    required this.initialDate,
    required this.today,
    required this.mode,
    super.key,
  });
  final String? initialDate;
  final DateTime today;
  final RankingMode mode;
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
    final colors = Theme.of(context).colorScheme, l = context.l10n;
    final weekly = widget.mode == RankingMode.week;
    final monthly = widget.mode == RankingMode.month;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final cells = rankingMonthCells(month);
    final prevEnabled = monthly
        ? month.year > 1
        : month.year > 1 || month.month > 1;
    final nextEnabled = monthly
        ? month.year < widget.today.year
        : DateTime.utc(month.year, month.month + 1).isBefore(widget.today) ||
              DateTime.utc(month.year, month.month + 1) == widget.today;
    String dayLabel(DateTime date) => DateFormat.yMd(l.localeName).format(date);
    Widget navigation() => Row(
      children: [
        IconButton(
          key: const ValueKey('ranking-prev-month'),
          tooltip: monthly ? l.rankingPreviousYear : l.rankingPreviousMonth,
          onPressed: prevEnabled
              ? () => setState(
                  () => month = monthly
                      ? DateTime.utc(month.year - 1, month.month)
                      : DateTime.utc(month.year, month.month - 1),
                )
              : null,
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
        Expanded(
          child: Text(
            (monthly
                    ? DateFormat.y(l.localeName)
                    : DateFormat.yMMMM(l.localeName))
                .format(month),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 22 / 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('ranking-next-month'),
          tooltip: monthly ? l.rankingNextYear : l.rankingNextMonth,
          onPressed: nextEnabled
              ? () => setState(
                  () => month = monthly
                      ? DateTime.utc(month.year + 1, month.month)
                      : DateTime.utc(month.year, month.month + 1),
                )
              : null,
          icon: const AppGlyphIcon(AppGlyph.chevronRight, size: 18),
        ),
      ],
    );
    Widget months() => Padding(
      padding: const EdgeInsets.only(top: 10),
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
                                      ? colors.primary
                                      : colors.surfaceContainerLow,
                                ),
                                child: Text(
                                  DateFormat.MMM(l.localeName)
                                      .format(candidate),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: active
                                        ? colors.onPrimary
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
    Widget calendar() => LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(
          math.max(48.0, 32 * scale) * 7,
          constraints.maxWidth,
        );
        final cellWidth = width / 7;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Row(
                  children: [
                    for (var weekday = 0; weekday < 7; weekday++)
                      SizedBox(
                        width: cellWidth,
                        height: math.max(24, 24 * scale),
                        child: Center(
                          child: Text(
                            DateFormat.E(l.localeName)
                                .format(DateTime.utc(2026, 11, 30 + weekday))
                                .replaceFirst('周', ''),
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                for (var row = 0; row < cells.length ~/ 7; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Builder(
                          builder: (context) {
                            final date = cells[row * 7 + col];
                            if (date == null) {
                              return SizedBox(
                                width: cellWidth,
                                height: math.max(48, 28 * scale),
                              );
                            }
                            final enabled = !date.isAfter(widget.today),
                                active = date == selected,
                                today = date == widget.today;
                            return SizedBox(
                              width: cellWidth,
                              height: math.max(48, 28 * scale),
                              child: Semantics(
                                selected: active,
                                button: true,
                                enabled: enabled,
                                label: dayLabel(date),
                                excludeSemantics: true,
                                onTap: enabled ? () => choose(date) : null,
                                child: InkWell(
                                  key: ValueKey(
                                    'ranking-day-${formatRankingDate(date)}',
                                  ),
                                  onTap: enabled ? () => choose(date) : null,
                                  borderRadius: BorderRadius.circular(10),
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: active
                                            ? colors.onSurface
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${date.day}',
                                              maxLines: 1,
                                              softWrap: false,
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 13,
                                                height: 18 / 13,
                                                fontWeight: active || today
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                                color: active
                                                    ? colors.surface
                                                    : !enabled
                                                    ? colors.onSurfaceVariant
                                                          .withValues(
                                                            alpha: .45,
                                                          )
                                                    : today
                                                    ? colors.primary
                                                    : colors.onSurface,
                                              ),
                                            ),
                                            if (today)
                                              Container(
                                                width: 4,
                                                height: 4,
                                                decoration: BoxDecoration(
                                                  color: active
                                                      ? colors.surface
                                                      : colors.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
    Widget weeks() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final week in rankingWeekChoices(
          month,
          widget.today,
          selected: selected,
        ))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Semantics(
              selected: week.queryDate == selected,
              button: true,
              excludeSemantics: true,
              label: l.rankingWeekQuery(
                '${dayLabel(week.start)} – ${dayLabel(week.end)}',
                dayLabel(week.queryDate),
              ),
              onTap: () => choose(week.queryDate),
              child: InkWell(
                key: ValueKey('ranking-week-${formatRankingDate(week.start)}'),
                onTap: () => choose(week.queryDate),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: week.queryDate == selected
                        ? colors.primary.withValues(alpha: .1)
                        : colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DateFormat.MMMd(l.localeName).format(week.start)} – ${DateFormat.MMMd(l.localeName).format(week.end)}',
                        style: TextStyle(
                          fontSize: 13,
                          height: 19 / 13,
                          color: week.queryDate == selected
                              ? colors.primary
                              : colors.onSurface,
                        ),
                      ),
                      Text(
                        l.rankingQueryDate(formatRankingDate(week.queryDate)),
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
            ),
          ),
      ],
    );
    return AppFrostedModalSurface(
      sheet: true,
      child: SizedBox(
        key: const ValueKey('ranking-date-sheet'),
        height:
            558 +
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
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('ranking-date-close'),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      padding: const EdgeInsets.all(6),
                      icon: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: .6),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .4),
                          ),
                        ),
                        child: const Center(
                          child: AppGlyphIcon(AppGlyph.close, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('ranking-date-body'),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!typing) navigation(),
                      if (!keyboard)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            key: const ValueKey('ranking-date-input-toggle'),
                            onPressed: toggleInput,
                            icon: AppGlyphIcon(
                              typing ? AppGlyph.calendar : AppGlyph.edit,
                              size: 16,
                            ),
                            label: Text(
                              typing
                                  ? l.rankingUseCalendar
                                  : l.rankingEnterDate,
                            ),
                          ),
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
                        calendar(),
                      const SizedBox(height: 8),
                      if (!typing)
                        Text(
                          monthly
                              ? l.rankingMonthNote(formatRankingDate(selected))
                              : weekly
                              ? l.rankingWeekNote(dayLabel(selected))
                              : l.rankingCalendarNote,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            height: 15 / 10,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      const SizedBox(height: 12),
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
                        width: math.max(92, 64 * scale),
                        child: AppButton(
                          variant: AppButtonVariant.secondary,
                          onPressed: () => Navigator.pop(context),
                          child: Text(l.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          key: const ValueKey('ranking-date-apply'),
                          onPressed: submit,
                          child: Text(l.confirmAction),
                        ),
                      ),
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

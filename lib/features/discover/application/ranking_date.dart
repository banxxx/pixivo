import 'package:flutter_riverpod/flutter_riverpod.dart';

final rankingClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Ranking date input uses calendar dates in Japan, independent of the device.
DateTime rankingCalendarToday(DateTime now) {
  final japan = now.toUtc().add(const Duration(hours: 9));
  return DateTime.utc(japan.year, japan.month, japan.day);
}

String formatRankingDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// A month shortcut preserves the day where possible; it does not claim the
/// service uses calendar-month periods. The UI exposes the exact query date.
DateTime rankingMonthQueryDate(
  DateTime month,
  DateTime selected,
  DateTime today,
) {
  final end = DateTime.utc(month.year, month.month + 1, 0);
  final candidate = DateTime.utc(
    month.year,
    month.month,
    selected.day > end.day ? end.day : selected.day,
  );
  return candidate.isAfter(today) ? today : candidate;
}

/// Preserve a selected calendar date for every ranking mode.
DateTime? parseRankingDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
  final date = DateTime.tryParse('${value}T00:00:00Z');
  if (date == null || date.year < 1 || formatRankingDate(date) != value) {
    return null;
  }
  return date;
}

/// Monday-first cells, including empty slots, for a real Gregorian month.
List<DateTime?> rankingMonthCells(DateTime month) {
  final first = DateTime.utc(month.year, month.month);
  final days = DateTime.utc(month.year, month.month + 1, 0).day;
  final leading = first.weekday - DateTime.monday;
  final count = ((leading + days + 6) ~/ 7) * 7;
  return List.unmodifiable([
    for (var cell = 0; cell < count; cell++)
      cell < leading || cell >= leading + days
          ? null
          : DateTime.utc(first.year, first.month, cell - leading + 1),
  ]);
}

final class RankingWeekChoice {
  const RankingWeekChoice(this.start, this.end, this.queryDate);
  final DateTime start, end, queryDate;
  bool contains(DateTime date) => !date.isBefore(start) && !date.isAfter(end);
}

/// Calendar groups help choose a query date; they are not an API period claim.
/// Preserve an already selected day instead of silently normalizing it to Sunday.
List<RankingWeekChoice> rankingWeekChoices(
  DateTime month,
  DateTime today, {
  DateTime? selected,
}) {
  final last = DateTime.utc(month.year, month.month + 1, 0);
  final anchor = last.isAfter(today) ? today : last;
  final monday = anchor.subtract(
    Duration(days: anchor.weekday - DateTime.monday),
  );
  final result = <RankingWeekChoice>[];
  for (var offset = 0; offset < 5; offset++) {
    final start = monday.subtract(Duration(days: offset * 7));
    if (start.year < 1) break;
    final end = start.add(const Duration(days: 6));
    final candidate = end.isAfter(anchor) ? anchor : end;
    final keepSelected =
        selected != null &&
        !selected.isBefore(start) &&
        !selected.isAfter(end) &&
        !selected.isAfter(anchor);
    result.add(
      RankingWeekChoice(start, end, keepSelected ? selected : candidate),
    );
  }
  return List.unmodifiable(result);
}

/// Ranking date input uses calendar dates in Japan, independent of the device.
DateTime rankingCalendarToday(DateTime now) {
  final japan = now.toUtc().add(const Duration(hours: 9));
  return DateTime.utc(japan.year, japan.month, japan.day);
}

String formatRankingDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Preserve a selected calendar date for every ranking mode.
DateTime? parseRankingDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
  final date = DateTime.tryParse('${value}T00:00:00Z');
  if (date == null || date.year < 1 || formatRankingDate(date) != value) {
    return null;
  }
  return date;
}

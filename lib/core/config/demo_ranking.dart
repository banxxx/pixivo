// A fixed issue makes previews and paging reproducible across time zones.
const demoIssueDate = '2026-12-02';
String demoPeriod(String mode, String? date) {
  final day = DateTime.parse('${date ?? demoIssueDate}T00:00:00Z');
  String label(DateTime d) => d.toIso8601String().substring(0, 10);
  if (mode == 'month') {
    return label(day).substring(0, 7);
  }
  if (mode.startsWith('week')) {
    final monday = day.subtract(Duration(days: day.weekday - 1));
    return '${label(monday)} – ${label(monday.add(const Duration(days: 6))).substring(5)}';
  }
  return label(day);
}

List<T> demoRanking<T>(List<T> items, String mode, String? date) {
  if (items.isEmpty) {
    return items;
  }
  final day = DateTime.parse('${date ?? demoIssueDate}T00:00:00Z');
  final days = day.difference(DateTime.utc(2026, 12, 2)).inDays;
  final offset = mode == 'month'
      ? day.month - 12 + (day.year - 2026) * 12 + 2
      : mode.startsWith('week')
      ? ((days + 2) / 7).floor() +
            (mode == 'week'
                ? 1
                : mode == 'weekRookie'
                ? 3
                : 4)
      : days;
  final start = offset % items.length;
  return [...items.skip(start), ...items.take(start)];
}

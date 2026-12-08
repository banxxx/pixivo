import '../domain/history_entry.dart';

enum HistoryRange { today, week, month, all }

enum HistoryDayGroup { today, yesterday, earlier }

/// Calendar days in the device's local zone, including today. Never mutate
/// repository order or use elapsed 24-hour durations across DST boundaries.
List<HistoryEntry> projectHistory(
  Iterable<HistoryEntry> entries,
  HistoryRange range,
  DateTime now,
) {
  final local = now.toLocal();
  final days = switch (range) {
    HistoryRange.today => 1,
    HistoryRange.week => 7,
    HistoryRange.month => 30,
    HistoryRange.all => null,
  };
  final start = days == null
      ? null
      : DateTime(local.year, local.month, local.day - days + 1);
  final result = entries.where((entry) {
    if (start == null) return true;
    return !entry.visitedAt.isBefore(start) && !entry.visitedAt.isAfter(now);
  }).toList();
  result.sort((a, b) {
    final time = b.visitedAt.compareTo(a.visitedAt);
    return time != 0 ? time : a.artwork.id.compareTo(b.artwork.id);
  });
  return List.unmodifiable(result);
}

HistoryDayGroup historyDayGroup(DateTime time, DateTime now) {
  final date = time.toLocal(), current = now.toLocal();
  final today = DateTime(current.year, current.month, current.day);
  final yesterday = DateTime(current.year, current.month, current.day - 1);
  final day = DateTime(date.year, date.month, date.day);
  if (day == today) return HistoryDayGroup.today;
  if (day == yesterday) return HistoryDayGroup.yesterday;
  return HistoryDayGroup.earlier;
}

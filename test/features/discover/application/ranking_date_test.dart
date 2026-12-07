import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/discover/application/ranking_date.dart';

void main() {
  test(
    'month shortcut preserves exact day and clamps leap, month end and today',
    () {
      final today = DateTime.utc(2026, 12, 6);
      expect(
        rankingMonthQueryDate(
          DateTime.utc(2024, 2),
          DateTime.utc(2026, 11, 30),
          today,
        ),
        DateTime.utc(2024, 2, 29),
      );
      expect(
        rankingMonthQueryDate(
          DateTime.utc(2025, 2),
          DateTime.utc(2026, 11, 30),
          today,
        ),
        DateTime.utc(2025, 2, 28),
      );
      expect(
        rankingMonthQueryDate(
          DateTime.utc(2026, 12),
          DateTime.utc(2026, 11, 30),
          today,
        ),
        today,
      );
      expect(
        rankingMonthQueryDate(
          DateTime.utc(2026, 11),
          DateTime.utc(2026, 11, 2),
          today,
        ),
        DateTime.utc(2026, 11, 2),
      );
    },
  );
  test(
    'Monday-first leap month has exactly the real days and blank padding',
    () {
      final cells = rankingMonthCells(DateTime.utc(2024, 2));
      expect(cells.length, 35);
      expect(cells.take(3), everyElement(isNull));
      expect(cells[3], DateTime.utc(2024, 2, 1));
      expect(cells.whereType<DateTime>().length, 29);
      expect(cells[31], DateTime.utc(2024, 2, 29));
      expect(cells.skip(32), everyElement(isNull));
    },
  );
  test('six-row and year-one calendars remain valid', () {
    final cells = rankingMonthCells(DateTime.utc(2026, 8));
    expect(cells.length, 42);
    expect(cells[35], DateTime.utc(2026, 8, 31));
    expect(rankingMonthCells(DateTime.utc(1, 1)).first, DateTime.utc(1, 1, 1));
  });
  test(
    'week navigation preserves the exact selected day across month and year',
    () {
      final selected = DateTime.utc(2025, 12, 31);
      final weeks = rankingWeekChoices(
        DateTime.utc(2026, 1),
        DateTime.utc(2026, 1, 2),
        selected: selected,
      );
      expect(weeks.first.start, DateTime.utc(2025, 12, 29));
      expect(weeks.first.end, DateTime.utc(2026, 1, 4));
      expect(weeks.first.queryDate, selected);
      expect(
        weeks.map((w) => w.queryDate.isAfter(DateTime.utc(2026, 1, 2))),
        everyElement(false),
      );
    },
  );
  test('week choices cap dates at today or the selected month end', () {
    final today = DateTime.utc(2026, 12, 2);
    expect(
      rankingWeekChoices(
        DateTime.utc(2026, 11),
        today,
        selected: today,
      ).first.queryDate,
      DateTime.utc(2026, 11, 30),
    );
    expect(
      rankingWeekChoices(DateTime.utc(2026, 12), today).first.queryDate,
      today,
    );
    expect(
      rankingWeekChoices(DateTime.utc(2026, 11), today).first.queryDate,
      DateTime.utc(2026, 11, 30),
    );
    expect(
      rankingWeekChoices(DateTime.utc(1, 1), DateTime.utc(1, 1, 1)),
      hasLength(1),
    );
  });
  test('Japan date follows UTC offset across month and year boundaries', () {
    expect(
      rankingCalendarToday(DateTime.utc(2026, 11, 30, 14, 59)),
      DateTime.utc(2026, 11, 30),
    );
    expect(
      rankingCalendarToday(DateTime.utc(2026, 11, 30, 15)),
      DateTime.utc(2026, 12, 1),
    );
    expect(
      rankingCalendarToday(DateTime.utc(2026, 12, 31, 15)),
      DateTime.utc(2027, 1, 1),
    );
  });

  test('valid historical and leap dates remain unchanged', () {
    expect(parseRankingDate('2024-02-29'), DateTime.utc(2024, 2, 29));
    expect(parseRankingDate('2008-01-01'), DateTime.utc(2008, 1, 1));
    expect(formatRankingDate(parseRankingDate('2026-11-30')!), '2026-11-30');
  });

  test('overflow dates and incomplete input are rejected', () {
    for (final invalid in [
      '2025-02-29',
      '2026-04-31',
      '2026-13-01',
      '2026-00-01',
      '2026-01-00',
      '0000-01-01',
      '2026-1-01',
      '2026/01/01',
      '',
    ]) {
      expect(parseRankingDate(invalid), isNull, reason: invalid);
    }
  });
}

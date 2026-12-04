import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/discover/application/ranking_date.dart';

void main() {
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

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../app/theme/app_theme.dart';

String seriesCountLabel(BuildContext context, int value) {
  final locale = context.l10n.localeName;
  return (value < 10000
          ? NumberFormat.decimalPattern(locale)
          : NumberFormat.compact(locale: locale))
      .format(value);
}

String seriesDateLabel(BuildContext context, DateTime date) {
  final age = DateTime.now().toUtc().difference(date.toUtc());
  final l = context.l10n;
  if (age.isNegative || age.inDays >= 30) {
    return date.toLocal().toIso8601String().substring(0, 10);
  }
  if (age.inDays > 0) return l.latestDaysAgo(age.inDays);
  if (age.inHours > 0) return l.latestHoursAgo(age.inHours);
  return l.latestJustNow;
}

class ReadingBadge extends StatelessWidget {
  const ReadingBadge(this.label, {this.pill = false, super.key});
  final String label;
  final bool pill;
  @override
  Widget build(BuildContext context) {
    final actions = AppActionColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: pill ? 8 : 5,
        vertical: pill ? 3 : 1,
      ),
      decoration: BoxDecoration(
        color: actions.soft,
        borderRadius: BorderRadius.circular(pill ? 100 : 4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, height: 13 / 9, color: actions.onSoft),
      ),
    );
  }
}

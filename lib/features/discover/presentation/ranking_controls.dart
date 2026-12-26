import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_glyph.dart';

String rankingWeekLabel(DateTime date, String locale) {
  final monday = date.subtract(Duration(days: date.weekday - DateTime.monday));
  final sunday = monday.add(const Duration(days: 6));
  final format = DateFormat.MMMd(locale);
  return '${format.format(monday)} - ${format.format(sunday)}';
}

class RankingDatePill extends StatelessWidget {
  const RankingDatePill({
    required this.label,
    required this.onTap,
    required this.colors,
    this.icon = AppGlyph.calendar,
    this.novels = false,
    super.key,
  });
  final String label;
  final VoidCallback onTap;
  final ColorScheme colors;
  final AppGlyph icon;
  final bool novels;

  @override
  Widget build(BuildContext context) => Align(
    key: ValueKey(novels ? 'nr-date-wrap' : 'ranking-date-row'),
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        key: ValueKey(novels ? 'nr-date' : 'ranking-date'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.only(top: 5, bottom: 10),
          child: Container(
            key: ValueKey(novels ? 'nr-date-pill' : 'ranking-date-pill'),
            padding: EdgeInsets.symmetric(
              horizontal: icon == AppGlyph.calendarRange ? 12.5 : 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                AppGlyphIcon(icon, size: 14, color: colors.onSurfaceVariant),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                AppGlyphIcon(
                  AppGlyph.chevronDown,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class RankingTabs extends StatelessWidget {
  const RankingTabs({
    this.modeNames,
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    required this.colors,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final List<String>? modeNames;
  bool get novels => modeNames != null;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: ValueKey(novels ? 'nr-tabs' : 'ranking-tabs'),
    width: double.infinity,
    height: (MediaQuery.textScalerOf(context).scale(13) * 19 / 13 + 29).clamp(
      48.0,
      double.infinity,
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < labels.length; i++)
            Semantics(
              key: ValueKey(
                novels ? 'nr-tab-state-$i' : 'ranking-tab-state-$i',
              ),
              selected: i == selected,
              inMutuallyExclusiveGroup: true,
              button: true,
              child: InkWell(
                key: ValueKey(
                  novels ? 'nr-mode-${modeNames![i]}' : 'ranking-mode-$i',
                ),
                onTap: () => onSelect(i),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48),
                  child: Padding(
                    // Pen spaces short tab centres 47px apart. Shift the
                    // visual labels within their separate 48px tap targets.
                    padding: EdgeInsets.fromLTRB(
                      11 - i.toDouble(),
                      14,
                      7 + i.toDouble(),
                      0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -0.5),
                          child: Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 13,
                              height: 19 / 13,
                              fontWeight: i == selected
                                  ? const FontWeight(460)
                                  : FontWeight.w400,
                              color: i == selected
                                  ? colors.onSurface
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          key: ValueKey(
                            novels ? 'nr-underline-$i' : 'ranking-underline-$i',
                          ),
                          width: 18,
                          height: 2,
                          decoration: BoxDecoration(
                            color: i == selected
                                ? colors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

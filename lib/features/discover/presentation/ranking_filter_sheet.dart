import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'ranking_colors.dart';
import '../../../shared/widgets/app_chip_label.dart';
import '../../../shared/widgets/app_filter_sheet.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_ranking_providers.dart';
import '../application/ranking_date.dart';
import '../domain/ranking_filters.dart';
import 'ranking_date_sheet.dart';

// The bundled variable font renders heavier at small sizes than Pen's text.
const _emphasis = FontWeight(440);

class RankingFilterSheet extends ConsumerStatefulWidget {
  const RankingFilterSheet({
    required this.initial,
    required this.today,
    super.key,
  });
  final RankingFilters initial;
  final DateTime today;
  @override
  ConsumerState<RankingFilterSheet> createState() => _RankingFilterSheetState();
}

class _RankingFilterSheetState extends ConsumerState<RankingFilterSheet> {
  late RankingFilters draft = widget.initial;
  ModalRoute<String>? _pickerRoute;
  String? _dateError;

  void _setDate(String value) => setState(() {
    draft = draft.copyWith(date: value, clearDate: value.isEmpty);
    _dateError = null;
  });

  Future<void> _pickDate() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final picked = await showAppBottomSheet<String>(
      context: context,
      barrierColor: rankingBarrierColor(context),
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        _pickerRoute = ModalRoute.of<String>(context);
        return RankingDateSheet(
          initialDate: draft.date,
          today: widget.today,
          mode: draft.period,
          allowLatest: true,
        );
      },
    );
    _pickerRoute = null;
    if (mounted &&
        picked != null &&
        ModalRoute.of(context)?.isCurrent == true) {
      _setDate(picked);
    }
  }

  void submit() {
    if (!draft.isSupported || ModalRoute.of(context)?.isCurrent != true) return;
    if (draft.date case final value?) {
      final date = parseRankingDate(value);
      final l = context.l10n;
      if (date == null) {
        setState(() => _dateError = l.rankingPageValidator);
        return;
      }
      if (date.isAfter(widget.today)) {
        setState(() => _dateError = l.rankingPageValidator2);
        return;
      }
      if (draft.type == RankingType.novels && date.year < 2007) {
        setState(() => _dateError = l.rankingFilterNovelDateMinimum);
        return;
      }
    }
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    void dismiss() {
      final route = ModalRoute.of(context);
      final picker = _pickerRoute;
      if (picker != null && picker.isActive) {
        picker.navigator?.removeRoute(picker);
      }
      if (route != null && route.isActive) route.navigator?.removeRoute(route);
    }

    ref.listen(artworkAccountScopeProvider, (a, b) {
      if (a != b) dismiss();
    });
    ref.listen(artworkRepositoryProvider, (a, b) {
      if (a != b) dismiss();
    });
    ref.listen(novelRankingScopeProvider, (a, b) {
      if (a != b) dismiss();
    });
    final l = context.l10n;
    final colors = rankingColors(context);
    final dark = colors.brightness == Brightness.dark;
    final muted = colors.rankingMuted;
    final theme = Theme.of(context);
    final chipTheme = theme.copyWith(
      colorScheme: colors.copyWith(primaryContainer: colors.rankingSelected),
    );
    final today = formatRankingDate(widget.today);
    final yesterday = formatRankingDate(
      widget.today.subtract(const Duration(days: 1)),
    );
    final scale = MediaQuery.textScalerOf(context);
    const heading = TextStyle(fontSize: 12, height: 1.5, fontWeight: _emphasis);
    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T value,
      ValueChanged<T> change, {
      String? hint,
    }) {
      final header = Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: heading),
          if (hint != null)
            Flexible(
              child: Text(
                hint,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
      final options = Theme(
        data: chipTheme,
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final entry in values)
              AppFilterOption(
                buttonKey: ValueKey('ranking-filter-$name-${entry.$1}'),
                label: entry.$2,
                selected: value == entry.$1,
                selectedWeight: _emphasis,
                selectedBorder: dark ? const Color(0xFF6E91CC) : null,
                trailingGap: 2,
                onTap: () => setState(() => change(entry.$1)),
              ),
          ],
        ),
      );
      if (scale.scale(12) > 12) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [header, options],
        );
      }
      // The transparent top of the 48px hit area shares the label's last 4px.
      // This places the 24px pill at y=26 within each 62px section.
      return Stack(
        children: [
          header,
          Padding(padding: const EdgeInsets.only(top: 14), child: options),
        ],
      );
    }

    return Theme(
      data: theme.copyWith(
        colorScheme: colors.copyWith(
          primary: colors.rankingAction,
          onPrimary: colors.onRankingAction,
        ),
      ),
      child: AppFilterSheet(
        elevatedFrost: true,
        id: 'ranking-filter',
        title: l.rankingFilterTitle,
        contentHeight: 470,
        titleWeight: _emphasis,
        applyLabelStyle: const TextStyle(
          fontWeight: FontWeight.w400,
          height: 1.5,
          letterSpacing: 0,
        ),
        closeSurface: dark ? null : colors.surface,
        onReset: () => setState(() {
          draft = const RankingFilters();
          _dateError = null;
        }),
        onApply: draft.isSupported ? submit : null,
        applyLabel: l.rankingFilterApply,
        applyIcon: AppGlyph.trophyOutline,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section(
              'type',
              l.rankingFilterType,
              [
                (RankingType.artworks, l.rankingArtworks),
                (RankingType.manga, l.manga),
                (RankingType.novels, l.rankingNovels),
              ],
              draft.type,
              (v) {
                draft = draft.copyWith(type: v);
                _dateError = null;
              },
            ),
            if (draft.type == RankingType.novels)
              Text(
                l.rankingNovelSeparate,
                style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
              ),
            section(
              'period',
              l.rankingFilterPeriod,
              [
                (RankingMode.day, l.dailyRanking),
                (RankingMode.week, l.weeklyRanking),
                (RankingMode.month, l.monthlyRanking),
              ],
              draft.period,
              (v) => draft = draft.copyWith(period: v),
            ),
            section(
              'category',
              l.rankingFilterCategory,
              [
                (RankingCategory.general, l.rankingGeneral),
                (RankingCategory.male, l.rankingMale),
                (RankingCategory.female, l.rankingFemale),
                (RankingCategory.original, l.rankingOriginal),
                (RankingCategory.newcomer, l.rankingNewcomer),
              ],
              draft.category,
              (v) => draft = draft.copyWith(category: v),
              hint: l.rankingFilterCategoryHint,
            ),
            if (!draft.isSupported)
              Semantics(
                liveRegion: true,
                child: Text(
                  l.rankingFilterUnsupported,
                  key: const ValueKey('ranking-filter-unsupported'),
                  style: TextStyle(fontSize: 12, color: colors.error),
                ),
              ),
            Text(l.rankingFilterDate, style: heading),
            LayoutBuilder(
              builder: (context, constraints) {
                final inline =
                    constraints.maxWidth >= 300 && scale.scale(11) <= 14;
                final field = Semantics(
                  button: true,
                  label: l.rankingFilterDate,
                  child: InkWell(
                    key: const ValueKey('ranking-filter-picker'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Container(
                        key: const ValueKey('ranking-filter-date'),
                        constraints: const BoxConstraints(minHeight: 38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          children: [
                            AppGlyphIcon(
                              AppGlyph.calendarOutline,
                              key: const ValueKey('ranking-filter-calendar'),
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                draft.date?.replaceAll('-', '.') ??
                                    l.rankingPageLabel,
                                style: TextStyle(
                                  fontFamily: draft.date == null
                                      ? null
                                      : 'Inter',
                                  fontSize: 11,
                                  height: 13 / 11,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                            AppGlyphIcon(
                              AppGlyph.chevronDown,
                              size: 12,
                              color: muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                final shortcuts = [
                  _RankingDateShortcut(
                    key: const ValueKey('ranking-filter-today'),
                    label: l.rankingToday,
                    selected: draft.date == today,
                    onPressed: () => _setDate(today),
                  ),
                  _RankingDateShortcut(
                    key: const ValueKey('ranking-filter-yesterday'),
                    label: l.rankingYesterday,
                    selected: draft.date == yesterday,
                    onPressed: () => _setDate(yesterday),
                  ),
                ];
                if (inline) {
                  return Row(
                    children: [
                      Expanded(child: field),
                      const SizedBox(width: 2),
                      shortcuts.first,
                      const SizedBox(width: 2),
                      shortcuts.last,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field,
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 2,
                      children: shortcuts,
                    ),
                  ],
                );
              },
            ),
            if (_dateError case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(fontSize: 12, color: colors.error),
                ),
              ),
            if (draft.type != RankingType.novels) ...[
              Row(
                children: [
                  AppGlyphIcon(
                    AppGlyph.sparklesOutline,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      l.rankingShowAi,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        fontWeight: _emphasis,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(2, 0),
                    child: AppSwitch(
                      key: const ValueKey('ranking-filter-ai'),
                      value: draft.showAi,
                      semanticLabel: l.rankingShowAi,
                      onChanged: (v) =>
                          setState(() => draft = draft.copyWith(showAi: v)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Tooltip(
                message: l.rankingFilterNote,
                triggerMode: TooltipTriggerMode.tap,
                child: Padding(
                  key: const ValueKey('ranking-filter-note'),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      AppGlyphIcon(
                        AppGlyph.infoOutline,
                        size: 11,
                        color: muted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Transform.translate(
                          offset: const Offset(0, 1),
                          child: Text(
                            l.rankingFilterUpdate,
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
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _RankingDateShortcut extends StatelessWidget {
  const _RankingDateShortcut({
    required this.label,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final accent = dark && colors.primary == const Color(0xFF2F68F5)
        ? const Color(0xFF89ACFF)
        : colors.primary;
    final compact = MediaQuery.textScalerOf(context).scale(11) <= 14;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          alignment: Alignment.centerRight,
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: selected ? accent : colors.onSurfaceVariant,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? colors.rankingSelected
                : colors.surfaceContainerLow,
            border: selected && dark
                ? Border.all(
                    color: const Color(0xFF6E91CC),
                    strokeAlign: BorderSide.strokeAlignInside,
                  )
                : null,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Container(
            constraints: const BoxConstraints(minWidth: 42, minHeight: 38),
            padding: compact
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  height: 16 / 11,
                  fontWeight: selected ? _emphasis : FontWeight.w400,
                  color: selected ? accent : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

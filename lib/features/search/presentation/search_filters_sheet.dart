import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_chip_label.dart';
import '../../../shared/widgets/app_filter_sheet.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../application/demo_search_order.dart';
import '../application/search_filters.dart';

typedef SearchFilterChoice = ({SearchFilters filters, DemoSearchOrder? order});

/// The two demo-only options reorder the loaded page locally. Only a date
/// order can be sent to a repository.
enum SearchFilterOrder {
  combined(sample: DemoSearchOrder.combined),
  latest,
  oldest(date: SearchSort.dateAscending),
  popular(sample: DemoSearchOrder.popular);

  const SearchFilterOrder({this.date = SearchSort.dateDescending, this.sample});
  final SearchSort date;
  final DemoSearchOrder? sample;

  String get label => switch (this) {
    combined => defaultAppStrings.searchSortCombined,
    popular => defaultAppStrings.searchSortPopular,
    _ => searchSortLabel(date),
  };
}

String searchTargetLabel(SearchTarget target) => switch (target) {
  SearchTarget.partialMatchForTags => defaultAppStrings.searchTargetPartial,
  SearchTarget.exactMatchForTags => defaultAppStrings.searchTargetExact,
  SearchTarget.titleAndCaption => defaultAppStrings.searchTargetTitle,
};
String searchSortLabel(SearchSort sort) => switch (sort) {
  SearchSort.dateDescending => defaultAppStrings.searchSortLatest,
  SearchSort.dateAscending => defaultAppStrings.searchSortOldest,
};

class SearchFiltersSheet extends ConsumerStatefulWidget {
  const SearchFiltersSheet({required this.filters, super.key});
  final SearchFilters filters;
  @override
  ConsumerState<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends ConsumerState<SearchFiltersSheet> {
  final form = GlobalKey<FormState>();
  late SearchTarget target = widget.filters.target;
  late SearchFilterOrder order = widget.filters.sort == SearchSort.dateAscending
      ? SearchFilterOrder.oldest
      : SearchFilterOrder.latest;
  late SearchAi ai = widget.filters.ai;
  late SearchPeriod period = widget.filters.hasDateRange
      ? SearchPeriod.custom
      : SearchPeriod.all;
  late final start = TextEditingController(
    text: widget.filters.startDate ?? '',
  );
  late final end = TextEditingController(text: widget.filters.endDate ?? '');
  late final minimum = TextEditingController(
    text: widget.filters.minBookmarks?.toString() ?? '',
  );
  late final maximum = TextEditingController(
    text: widget.filters.maxBookmarks?.toString() ?? '',
  );
  @override
  void dispose() {
    start.dispose();
    end.dispose();
    minimum.dispose();
    maximum.dispose();
    super.dispose();
  }

  String? dateError(String? value) {
    final text = value?.trim() ?? '';
    return text.isNotEmpty && parseSearchDate(text) == null
        ? context.l10n.searchFiltersSheetDateError
        : null;
  }

  String? countError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return !RegExp(r'^\d+$').hasMatch(text) || int.tryParse(text) == null
        ? context.l10n.searchCountError
        : null;
  }

  void apply() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, (
      order: order.sample,
      filters: SearchFilters(
        target: target,
        sort: order.date,
        ai: ai,
        startDate: start.text.trim().isEmpty ? null : start.text.trim(),
        endDate: end.text.trim().isEmpty ? null : end.text.trim(),
        minBookmarks: int.tryParse(minimum.text.trim()),
        maxBookmarks: int.tryParse(maximum.text.trim()),
      ),
    ));
  }

  void reset() => setState(() {
    form.currentState?.reset();
    target = SearchTarget.partialMatchForTags;
    order = SearchFilterOrder.latest;
    ai = SearchAi.all;
    period = SearchPeriod.all;
    start.clear();
    end.clear();
    minimum.clear();
    maximum.clear();
  });
  void choosePeriod(SearchPeriod value) {
    setState(() {
      period = value;
      if (value != SearchPeriod.custom) {
        final dates = searchPeriodDates(
          value,
          searchCalendarToday(ref.read(searchClockProvider)()),
        );
        start.text = dates.$1 ?? '';
        end.text = dates.$2 ?? '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    void close() {
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    }

    ref.listen(artworkAccountScopeProvider, (a, b) {
      if (a != b) close();
    });
    ref.listen(artworkRepositoryProvider, (a, b) {
      if (a != b) close();
    });
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final demo = ref.watch(demoInteractionsProvider);
    const heading = TextStyle(
      fontSize: 12,
      height: 17 / 12,
      fontWeight: FontWeight.w500,
    );
    final noteStyle = TextStyle(
      fontSize: 10,
      height: 1.4,
      color: colors.onSurfaceVariant,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide.none,
    );
    Widget countField({
      required String id,
      required String label,
      required TextEditingController controller,
      required FormFieldValidator<String> validator,
      bool last = false,
    }) {
      final compact = MediaQuery.textScalerOf(context).scale(11) <= 14;
      final inset = compact ? 7.0 : 0.0;
      final surface = dark
          ? const Color(0xFF171C24)
          : colors.surfaceContainerLow;
      return Stack(
        children: [
          if (compact)
            Positioned(
              left: 0,
              right: 0,
              top: inset,
              height: 34,
              child: DecoratedBox(
                key: ValueKey('$id-surface'),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(9),
                  border: dark
                      ? Border.all(color: const Color(0xFF71829C))
                      : null,
                ),
              ),
            ),
          TextFormField(
            key: ValueKey(id),
            controller: controller,
            keyboardType: TextInputType.number,
            textInputAction: last ? TextInputAction.done : TextInputAction.next,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(fontSize: 11, height: 13 / 11),
            decoration: InputDecoration(
              labelText: label,
              floatingLabelBehavior: FloatingLabelBehavior.never,
              isDense: true,
              labelStyle: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
              suffixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Text(
                  l.searchCountUnit,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              suffixIconConstraints: const BoxConstraints(),
              filled: !compact,
              fillColor: surface,
              constraints: const BoxConstraints(minHeight: 48),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: compact ? 17 : 12,
              ),
              border: fieldBorder,
              enabledBorder: fieldBorder,
              focusedBorder: fieldBorder.copyWith(
                borderSide: BorderSide(color: colors.primary),
              ),
              errorMaxLines: 3,
            ),
            validator: validator,
            onFieldSubmitted: last ? (_) => apply() : null,
          ),
        ],
      );
    }

    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T selected,
      ValueChanged<T> changed, {
      String? hint,
      bool Function(T)? enabled,
      Object Function(T)? keyValue,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          heightFactor: MediaQuery.textScalerOf(context).scale(12) <= 14
              ? 14 / 17
              : 1,
          alignment: Alignment.topLeft,
          child: Row(
            children: [
              Text(title, style: heading),
              if (hint != null)
                Expanded(
                  child: Text(hint, textAlign: TextAlign.end, style: noteStyle),
                ),
            ],
          ),
        ),
        Wrap(
          runSpacing: 4,
          children: [
            for (final entry in values)
              AppFilterOption(
                trailingGap: 6,
                selectedWeight: FontWeight.w500,
                selectedBorder: dark ? const Color(0xFF6E91CC) : null,
                buttonKey: ValueKey(
                  'search-filter-$name-${keyValue?.call(entry.$1) ?? entry.$1}',
                ),
                label: entry.$2,
                selected: selected == entry.$1,
                onTap: enabled?.call(entry.$1) == false
                    ? null
                    : () => setState(() => changed(entry.$1)),
              ),
          ],
        ),
      ],
    );
    return AppFilterSheet(
      elevatedFrost: true,
      closeSurface: dark ? null : Theme.of(context).colorScheme.surface,
      titleWeight: FontWeight.w500,
      applyLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
      id: 'search-filter',
      title: l.searchFilterTitle,
      contentHeight: 490,
      onReset: reset,
      onApply: apply,
      applyLabel: l.searchFilterApply,
      applyIcon: AppGlyph.slidersHorizontal,
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section(
              'target',
              l.searchFilterTarget,
              [for (final v in SearchTarget.values) (v, searchTargetLabel(v))],
              target,
              (v) => target = v,
            ),
            section<SearchFilterOrder>(
              'sort',
              l.searchFilterSort,
              [for (final v in SearchFilterOrder.values) (v, v.label)],
              order,
              (v) => order = v,
              hint: l.searchPopularMemberHint,
              enabled: (v) => v.sample == null || demo,
              keyValue: (v) => v.sample ?? v.date,
            ),
            section(
              'period',
              l.searchFilterPeriod,
              [
                (SearchPeriod.all, l.searchPeriodAll),
                (SearchPeriod.day, l.searchPeriodDay),
                (SearchPeriod.week, l.searchPeriodWeek),
                (SearchPeriod.month, l.searchPeriodMonth),
                (SearchPeriod.custom, l.searchPeriodCustom),
              ],
              period,
              choosePeriod,
            ),
            if (period == SearchPeriod.custom) ...[
              TextFormField(
                key: const ValueKey('search-start-date'),
                controller: start,
                keyboardType: TextInputType.datetime,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l.searchFiltersSheetLabelText,
                  hintText: 'YYYY-MM-DD',
                  errorMaxLines: 3,
                ),
                validator: dateError,
              ),
              TextFormField(
                key: const ValueKey('search-end-date'),
                controller: end,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: l.searchFiltersSheetLabelText2,
                  hintText: 'YYYY-MM-DD',
                  errorMaxLines: 3,
                ),
                validator: (v) {
                  final e = dateError(v);
                  if (e != null) return e;
                  return start.text.trim().isNotEmpty &&
                          dateError(start.text) == null &&
                          (v?.trim().isNotEmpty ?? false) &&
                          start.text.trim().compareTo(v!.trim()) > 0
                      ? l.searchFiltersSheetEndDateError
                      : null;
                },
              ),
              const SizedBox(height: 10),
            ] else if (start.text.isNotEmpty)
              Text(
                '${start.text} – ${end.text}',
                style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
              ),
            section(
              'ai',
              l.searchFilterAi,
              [
                (SearchAi.all, l.all),
                (SearchAi.nonAi, l.latestNonAi),
                (SearchAi.generated, l.latestOnlyAi),
              ],
              ai,
              (v) => ai = v,
            ),
            Semantics(
              hint: l.searchBookmarkUnknown,
              child: Text(l.searchFilterBookmarks, style: heading),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = [
                  countField(
                    id: 'search-min-bookmarks',
                    label: l.searchMinimum,
                    controller: minimum,
                    validator: countError,
                  ),
                  countField(
                    id: 'search-max-bookmarks',
                    label: l.searchMaximum,
                    controller: maximum,
                    last: true,
                    validator: (v) {
                      final error = countError(v);
                      if (error != null) return error;
                      final lower = int.tryParse(minimum.text.trim());
                      final upper = int.tryParse(v?.trim() ?? '');
                      return lower != null && upper != null && lower > upper
                          ? l.searchCountOrderError
                          : null;
                    },
                  ),
                ];
                if (constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(13) > 20) {
                  return Column(spacing: 8, children: fields);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fields[0]),
                    const SizedBox(
                      width: 22,
                      height: 48,
                      child: Center(
                        child: Text('–', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                    Expanded(child: fields[1]),
                  ],
                );
              },
            ),
            const SizedBox(height: 7),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 22),
              child: Row(
                spacing: 5,
                children: [
                  AppGlyphIcon(
                    AppGlyph.crown,
                    size: 12,
                    color: dark
                        ? const Color(0xFFE6BC6D)
                        : const Color(0xFFB7791F),
                  ),
                  Expanded(child: Text(l.searchPremiumNote, style: noteStyle)),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

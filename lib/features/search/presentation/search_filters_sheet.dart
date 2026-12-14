import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../application/search_filters.dart';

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
  late SearchSort sort = widget.filters.sort;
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
    Navigator.pop(
      context,
      SearchFilters(
        target: target,
        sort: sort,
        ai: ai,
        startDate: start.text.trim().isEmpty ? null : start.text.trim(),
        endDate: end.text.trim().isEmpty ? null : end.text.trim(),
        minBookmarks: int.tryParse(minimum.text.trim()),
        maxBookmarks: int.tryParse(maximum.text.trim()),
      ),
    );
  }

  void reset() => setState(() {
    form.currentState?.reset();
    target = SearchTarget.partialMatchForTags;
    sort = SearchSort.dateDescending;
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
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final safeArea = MediaQuery.paddingOf(context);
    final contentHeight =
        (MediaQuery.sizeOf(context).height - safeArea.vertical - keyboard)
            .clamp(0.0, 490.0)
            .toDouble();
    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T selected,
      ValueChanged<T> changed,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final entry in values)
                Semantics(
                  selected: selected == entry.$1,
                  inMutuallyExclusiveGroup: true,
                  child: InkWell(
                    key: ValueKey('search-filter-$name-${entry.$1}'),
                    onTap: () => setState(() => changed(entry.$1)),
                    borderRadius: BorderRadius.circular(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected == entry.$1
                                ? colors.primary.withValues(alpha: .1)
                                : colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 11,
                                height: 16 / 11,
                                color: selected == entry.$1
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    return AppFrostedModalSurface(
      sheet: true,
      child: SizedBox(
        key: const ValueKey('search-filter-sheet'),
        height: contentHeight + safeArea.bottom + keyboard,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Column(
            children: [
              if (keyboard == 0)
                SizedBox(
                  height: 22,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.searchFilterTitle,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('search-filter-reset'),
                      onPressed: reset,
                      child: Text(l.latestReset),
                    ),
                    IconButton(
                      key: const ValueKey('search-filter-close'),
                      padding: const EdgeInsets.all(6),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: .8),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: AppGlyphIcon(AppGlyph.close, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('search-filter-body'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        section(
                          'target',
                          l.searchFilterTarget,
                          [
                            for (final v in SearchTarget.values)
                              (v, searchTargetLabel(v)),
                          ],
                          target,
                          (v) => target = v,
                        ),
                        section(
                          'sort',
                          l.searchFilterSort,
                          [
                            for (final v in SearchSort.values)
                              (v, searchSortLabel(v)),
                          ],
                          sort,
                          (v) => sort = v,
                        ),
                        Text(
                          ref.watch(demoInteractionsProvider)
                              ? l.sampleFilterOrderHint
                              : l.searchUnsupportedSort,
                          style: TextStyle(
                            fontSize: 10,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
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
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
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
                        Text(
                          l.searchFilterBookmarks,
                          style: const TextStyle(fontSize: 12, height: 1.5),
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final fields = [
                              TextFormField(
                                key: const ValueKey('search-min-bookmarks'),
                                controller: minimum,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: l.searchMinimum,
                                  suffixText: l.searchCountUnit,
                                  filled: true,
                                  fillColor: colors.surfaceContainerLow,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  hintText: '0',
                                  errorMaxLines: 3,
                                ),
                                validator: countError,
                              ),
                              TextFormField(
                                key: const ValueKey('search-max-bookmarks'),
                                controller: maximum,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: l.searchMaximum,
                                  suffixText: l.searchCountUnit,
                                  filled: true,
                                  fillColor: colors.surfaceContainerLow,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  errorMaxLines: 3,
                                ),
                                validator: (v) {
                                  final e = countError(v);
                                  if (e != null) return e;
                                  final a = int.tryParse(minimum.text.trim()),
                                      b = int.tryParse(v?.trim() ?? '');
                                  return a != null && b != null && a > b
                                      ? l.searchCountOrderError
                                      : null;
                                },
                                onFieldSubmitted: (_) => apply(),
                              ),
                            ];
                            if (MediaQuery.textScalerOf(context).scale(13) >
                                20) {
                              return Column(children: fields);
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: fields[0]),
                                const SizedBox(width: 12),
                                Expanded(child: fields[1]),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l.searchLocalNotice,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          l.searchBookmarkUnknown,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 92,
                        child: AppButton(
                          key: const ValueKey('search-filter-cancel'),
                          variant: AppButtonVariant.secondary,
                          onPressed: () => Navigator.pop(context),
                          child: Text(l.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          key: const ValueKey('search-filter-apply'),
                          onPressed: apply,
                          child: Text(l.searchFilterApply),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

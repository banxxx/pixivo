import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_ranking_providers.dart';
import '../application/ranking_date.dart';
import '../domain/ranking_filters.dart';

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
  late final date = TextEditingController(text: draft.date ?? '');
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    date.dispose();
    super.dispose();
  }

  void submit() {
    if (!draft.isSupported || !form.currentState!.validate()) return;
    Navigator.pop(
      context,
      draft.copyWith(
        date: date.text.trim(),
        clearDate: date.text.trim().isEmpty,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void dismiss() {
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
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
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final padding = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        padding.top -
        padding.bottom -
        keyboard;
    final contentHeight = math.min(470.0, math.max(0.0, availableHeight));
    Widget section<T>(
      String name,
      String title,
      List<(T, String)> values,
      T value,
      ValueChanged<T> change,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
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
                  selected: entry.$1 == value,
                  inMutuallyExclusiveGroup: true,
                  child: InkWell(
                    key: ValueKey('ranking-filter-$name-${entry.$1}'),
                    onTap: () => setState(() => change(entry.$1)),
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
                            color: entry.$1 == value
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
                                fontWeight: entry.$1 == value
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: entry.$1 == value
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
        key: const ValueKey('ranking-filter-sheet'),
        height: contentHeight + padding.bottom + keyboard,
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final title = Text(
                      l.rankingFilterTitle,
                      style: TextStyle(
                        fontSize: keyboard > 0 ? 18 : 24,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                    final close = IconButton(
                      padding: const EdgeInsets.all(6),
                      key: const ValueKey('ranking-filter-close'),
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
                    );
                    final reset = TextButton(
                      key: const ValueKey('ranking-filter-reset'),
                      onPressed: () => setState(() {
                        draft = const RankingFilters();
                        form.currentState?.reset();
                        date.clear();
                      }),
                      child: Text(l.latestReset),
                    );
                    if (MediaQuery.textScalerOf(context).scale(24) * 6 + 120 >
                        constraints.maxWidth) {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: title),
                              close,
                            ],
                          ),
                          if (keyboard == 0)
                            Align(
                              alignment: Alignment.centerRight,
                              child: reset,
                            ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: title),
                        reset,
                        close,
                      ],
                    );
                  },
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('ranking-filter-body'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Form(
                    key: form,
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
                          (v) => draft = draft.copyWith(type: v),
                        ),
                        if (draft.type == RankingType.novels)
                          Text(
                            l.rankingNovelSeparate,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 4),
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
                        ),
                        if (!draft.isSupported)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              l.rankingFilterUnsupported,
                              key: const ValueKey('ranking-filter-unsupported'),
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.error,
                              ),
                            ),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final field = TextFormField(
                              key: const ValueKey('ranking-filter-date'),
                              controller: date,
                              keyboardType: TextInputType.datetime,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                labelText: l.rankingFilterDate,
                                hintText: 'YYYY-MM-DD',
                                errorMaxLines: 3,
                                suffixIcon: IconButton(
                                  key: const ValueKey('ranking-filter-latest'),
                                  tooltip: l.rankingPageLabel,
                                  onPressed: () {
                                    date.clear();
                                    form.currentState?.validate();
                                  },
                                  icon: const AppGlyphIcon(
                                    AppGlyph.close,
                                    size: 16,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return null;
                                }
                                final parsed = parseRankingDate(value.trim());
                                return parsed == null
                                    ? l.rankingPageValidator
                                    : parsed.isAfter(widget.today)
                                    ? l.rankingPageValidator2
                                    : draft.type == RankingType.novels &&
                                          parsed.year < 2007
                                    ? l.rankingFilterNovelDateMinimum
                                    : null;
                              },
                              onFieldSubmitted: (_) => submit(),
                            );
                            final inlineShortcuts =
                                constraints.maxWidth >= 340 &&
                                MediaQuery.textScalerOf(context).scale(11) <=
                                    14;
                            final today = TextButton(
                              key: const ValueKey('ranking-filter-today'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => setState(
                                () =>
                                    date.text = formatRankingDate(widget.today),
                              ),
                              child: Text(l.rankingToday, maxLines: 1),
                            );
                            final yesterday = TextButton(
                              key: const ValueKey('ranking-filter-yesterday'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => setState(
                                () => date.text = formatRankingDate(
                                  widget.today.subtract(
                                    const Duration(days: 1),
                                  ),
                                ),
                              ),
                              child: Text(l.rankingYesterday, maxLines: 1),
                            );
                            if (inlineShortcuts) {
                              return Row(
                                children: [
                                  Expanded(child: field),
                                  const SizedBox(width: 4),
                                  today,
                                  yesterday,
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                field,
                                Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 4,
                                  children: [today, yesterday],
                                ),
                              ],
                            );
                          },
                        ),
                        if (draft.type != RankingType.novels) ...[
                          Row(
                            children: [
                              const AppGlyphIcon(AppGlyph.image, size: 14),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  l.rankingShowAi,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              AppSwitch(
                                key: const ValueKey('ranking-filter-ai'),
                                value: draft.showAi,
                                semanticLabel: l.rankingShowAi,
                                onChanged: (v) => setState(
                                  () => draft = draft.copyWith(showAi: v),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            l.rankingFilterNote,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.5,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 92,
                        child: AppButton(
                          variant: AppButtonVariant.secondary,
                          onPressed: () => Navigator.pop(context),
                          child: Text(l.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          key: const ValueKey('ranking-filter-apply'),
                          onPressed: draft.isSupported ? submit : null,
                          child: Text(l.rankingFilterApply),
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

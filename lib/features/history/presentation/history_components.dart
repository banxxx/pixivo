import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../application/history_controller.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/history_action_scope.dart';
import '../application/history_projection.dart';
import '../domain/history_entry.dart';

TextStyle historyText(
  BuildContext context,
  double size, {
  bool secondary = false,
  FontWeight weight = FontWeight.w400,
}) => Theme.of(context).textTheme.bodySmall!.copyWith(
  fontSize: size,
  height: 1.4,
  fontWeight: weight,
  color: secondary
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : Theme.of(context).colorScheme.onSurface,
);

String historyRangeLabel(BuildContext context, HistoryRange range) =>
    switch (range) {
      HistoryRange.today => context.l10n.historyRangeToday,
      HistoryRange.week => context.l10n.historyRangeWeek,
      HistoryRange.month => context.l10n.historyRangeMonth,
      HistoryRange.all => context.l10n.historyRangeAll,
    };

class HistoryScopeGuard extends ConsumerWidget {
  const HistoryScopeGuard({
    required this.scope,
    required this.child,
    super.key,
  });
  final HistoryActionScope scope;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(historyActionScopeProvider);
    if (current != scope) {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
      return const SizedBox.shrink();
    }
    return child;
  }
}

class HistoryResumeCard extends ConsumerWidget {
  const HistoryResumeCard({required this.entry, super.key});
  final HistoryEntry entry;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = entry.artwork;
    final index = ref.watch(samplePagesProvider)[artwork.id];
    final hidden = ref.watch(artworkContentGateProvider(artwork)) != null;
    final actions = AppActionColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
      child: ArtworkActionTheme(
        child: AppSurface.frosted(
          key: const ValueKey('history-resume-card'),
          cornerRadius: 16,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 64,
                    height: 48,
                    child: ArtworkImage(
                      artwork: artwork,
                      compactPlaceholder: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        index == null || hidden
                            ? context.l10n.historyResume
                            : '${context.l10n.samplePage} ${index + 1} / ${artwork.pageCount}',
                        style: historyText(context, 9, secondary: true),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hidden ? context.l10n.historyHidden : artwork.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: historyText(
                          context,
                          11,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const ValueKey('history-resume'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(55, 48),
                  ),
                  onPressed: () => context.push(
                    hidden || index == null
                        ? '/artworks/${Uri.encodeComponent(artwork.id)}'
                        : '/artworks/${Uri.encodeComponent(artwork.id)}/view?page=$index',
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 55),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: actions.fill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_arrow_outlined,
                          size: 13,
                          color: actions.onFill,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          context.l10n.historyContinue,
                          style: historyText(
                            context,
                            10,
                          ).copyWith(color: actions.onFill),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryArtworkRow extends ConsumerWidget {
  const HistoryArtworkRow({
    required this.entry,
    required this.now,
    required this.selecting,
    required this.selected,
    required this.onSelect,
    required this.onStartSelection,
    this.enabled = true,
    super.key,
  });
  final HistoryEntry entry;
  final DateTime now;
  final bool selecting, selected, enabled;
  final VoidCallback onSelect, onStartSelection;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = entry.artwork, s = context.l10n;
    final index = ref.watch(samplePagesProvider)[artwork.id];
    final hidden = ref.watch(artworkContentGateProvider(artwork)) != null;
    final time = entry.visitedAt.toLocal();
    final earlier = historyDayGroup(time, now) == HistoryDayGroup.earlier;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final kind = switch (artwork.kind) {
      ArtworkKind.illustration => s.illustrations,
      ArtworkKind.manga => s.manga,
      ArtworkKind.ugoira => s.detailAnimation,
      ArtworkKind.unknown => '',
    };
    return InkWell(
      key: ValueKey(
        selecting
            ? 'bookmark-select-${artwork.id}'
            : 'history-row-${artwork.id}',
      ),
      onTap: !enabled
          ? null
          : selecting
          ? onSelect
          : () => context.push(
              hidden || index == null
                  ? '/artworks/${Uri.encodeComponent(artwork.id)}'
                  : '/artworks/${Uri.encodeComponent(artwork.id)}/view?page=$index',
            ),
      onLongPress: enabled && !selecting ? onStartSelection : null,
      child: Semantics(
        selected: selecting ? selected : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              Semantics(
                label: s.historyTimeLabel(
                  DateFormat('yyyy-MM-dd HH:mm').format(time),
                ),
                excludeSemantics: true,
                child: SizedBox(
                  width: 24 * scale.clamp(1, 2),
                  child: Text(
                    DateFormat(earlier ? 'MM/dd' : 'HH:mm').format(time),
                    style: historyText(
                      context,
                      9,
                      secondary: true,
                    ).copyWith(fontFamily: 'Inter'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox.square(
                  key: ValueKey('history-cover-${artwork.id}'),
                  dimension: 56,
                  child: ArtworkImage(
                    artwork: artwork,
                    compactPlaceholder: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hidden ? s.historyHidden : artwork.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: historyText(context, 12, weight: FontWeight.w500),
                    ),
                    if (!hidden) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          artwork.artist.name,
                          kind,
                          if (index != null)
                            '${index + 1} / ${artwork.pageCount}',
                        ].where((s) => s.isNotEmpty).join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: historyText(context, 9, secondary: true),
                      ),
                    ],
                  ],
                ),
              ),
              if (selecting)
                SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 20,
                    color: selected ? AppActionColors.of(context).onSoft : null,
                  ),
                )
              else if (!hidden)
                SizedBox(
                  width: 48,
                  child: ArtworkBookmarkControl(
                    artwork: artwork,
                    cardStyle: true,
                    alignment: Alignment.centerRight,
                    cardIconSize: 16,
                    iconPadding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

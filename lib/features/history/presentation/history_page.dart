import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/page_header.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../application/history_action_scope.dart';
import '../application/history_controller.dart';
import '../application/history_projection.dart';
import 'history_components.dart';
import 'history_confirmation.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});
  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final _selected = <String>{};
  bool _selecting = false, _working = false;
  int _failed = 0;
  HistoryRange _range = HistoryRange.week;

  void _endSelection() {
    _selected.clear();
    _selecting = false;
    _failed = 0;
  }

  void _back() {
    if (_selecting) {
      setState(_endSelection);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  bool _current(HistoryActionScope scope) =>
      mounted && scope == ref.read(historyActionScopeProvider);

  Future<void> _remove({bool all = false}) async {
    if (_working) return;
    final scope = ref.read(historyActionScopeProvider);
    final ids = Set<String>.of(_selected);
    setState(() => _working = true);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => HistoryScopeGuard(
        scope: scope,
        child: all
            ? const HistoryConfirmation(browsing: true)
            : AlertDialog(
                scrollable: true,
                title: Text(context.l10n.historyPageTitle),
                content: Text(
                  context.l10n.historyPageContent(ids.length.toString()),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(context.l10n.cancel),
                  ),
                  FilledButton(
                    key: const ValueKey('history-confirm-selected'),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(context.l10n.downloadsPageChild2),
                  ),
                ],
              ),
      ),
    );
    if (!_current(scope)) return;
    if (confirmed != true) {
      setState(() => _working = false);
      return;
    }
    final controller = ref.read(historyControllerProvider.notifier);
    if (all) {
      final success = await controller.clearBrowsingWithResult();
      if (!_current(scope)) return;
      setState(() {
        if (success) _endSelection();
        _working = false;
      });
    } else {
      final result = await controller.removeArtworks(ids);
      if (!_current(scope)) return;
      setState(() {
        _selected.removeAll(result.removed);
        _failed = result.failed.length;
        if (_selected.isEmpty) _endSelection();
        _working = false;
      });
    }
  }

  Future<void> _chooseRange() async {
    final scope = ref.read(historyActionScopeProvider);
    final result = await showAppBottomSheet<HistoryRange>(
      context: context,
      builder: (context) => HistoryScopeGuard(
        scope: scope,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    context.l10n.historyRangeTitle,
                    style: historyText(context, 17, weight: FontWeight.w600),
                  ),
                ),
                for (final range in HistoryRange.values)
                  ListTile(
                    key: ValueKey('history-range-${range.name}'),
                    selected: range == _range,
                    title: Text(historyRangeLabel(context, range)),
                    trailing: range == _range ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(context, range),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (_current(scope) && result != null) {
      setState(() {
        _range = result;
        _endSelection();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(historyActionScopeProvider, (_, _) {
      if (mounted) {
        setState(() {
          _endSelection();
          _range = HistoryRange.week;
          _working = false;
        });
      }
    });
    final scope = ref.watch(historyActionScopeProvider);
    final state = ref.watch(historyControllerProvider);
    final now = ref.watch(historyClockProvider)();
    final entries = projectHistory(state.browsing, _range, now);
    final latest = projectHistory(state.browsing, HistoryRange.all, now);
    final privacy = ref.watch(
      appPreferencesProvider.select((s) => s.value.privacyMode),
    );
    final busy = state.isLoading || state.isSaving || _working;
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) setState(_endSelection);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          titleSpacing: 0,
          leadingWidth: 46,
          leading: IconButton(
            tooltip: s.back,
            onPressed: busy ? null : _back,
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
          title: Text(
            _selecting
                ? s.bookmarksPageTitle2(_selected.length.toString())
                : s.historyPageTitle2,
            style: historyText(context, 17, weight: FontWeight.w600),
          ),
          actions: [
            IconButton(
              key: const ValueKey('history-select'),
              tooltip: _selecting ? s.bookmarksPageChild2 : s.historySelectHint,
              onPressed: busy || entries.isEmpty
                  ? null
                  : () => setState(() {
                      if (_selecting) {
                        _selected.addAll(entries.map((e) => e.artwork.id));
                      } else {
                        _selecting = true;
                      }
                    }),
              icon: const AppGlyphIcon(AppGlyph.listCheck, size: 18),
            ),
            if (_selecting)
              IconButton(
                key: const ValueKey('history-cancel-selection'),
                tooltip: s.cancel,
                onPressed: busy ? null : () => setState(_endSelection),
                icon: const AppGlyphIcon(AppGlyph.close, size: 18),
              )
            else
              IconButton(
                key: const ValueKey('history-clear-all'),
                tooltip: s.historyClearAll,
                onPressed: busy || state.browsing.isEmpty
                    ? null
                    : () => _remove(all: true),
                icon: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: AppGlyphIcon(
                    AppGlyph.trash,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: RefreshIndicator(
            onRefresh: busy
                ? () async {}
                : ref.read(historyControllerProvider.notifier).reload,
            child: CustomScrollView(
              key: ValueKey(('history-scroll', scope, _range)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (state.isLoading || state.isSaving)
                  SliverToBoxAdapter(
                    child: LinearProgressIndicator(
                      semanticsLabel: s.historyPageSemanticsLabel,
                    ),
                  ),
                if (state.error != null || _failed > 0)
                  SliverToBoxAdapter(
                    child: ListTile(
                      title: Text(s.historyPageTitle3),
                      subtitle: Text(
                        _failed > 0
                            ? s.historyRemoveFailed(_failed)
                            : s.historyPageSubtitle,
                      ),
                      trailing: TextButton(
                        key: const ValueKey('history-reload'),
                        onPressed: busy
                            ? null
                            : ref
                                  .read(historyControllerProvider.notifier)
                                  .reload,
                        child: Text(s.reload),
                      ),
                    ),
                  ),
                if ((privacy || !state.preferences.browsingEnabled) &&
                    state.browsing.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Text(
                        privacy ? s.privacyPausedHistory : s.historyPageChild,
                      ),
                    ),
                  ),
                if (latest.isNotEmpty && !_selecting)
                  SliverToBoxAdapter(
                    child: HistoryResumeCard(entry: latest.first),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    key: const ValueKey('history-summary'),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.browsing.isEmpty &&
                                    (state.isLoading || state.error != null)
                                ? s.historyCountUnavailable
                                : s.historyCount(entries.length),
                            style: historyText(context, 11, secondary: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          key: const ValueKey('history-range'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(88, 48),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: busy ? null : _chooseRange,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppGlyphIcon(AppGlyph.calendar, size: 12),
                                const SizedBox(width: 5),
                                Text(
                                  historyRangeLabel(context, _range),
                                  style: historyText(
                                    context,
                                    9,
                                    secondary: true,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const AppGlyphIcon(
                                  AppGlyph.chevronDown,
                                  size: 11,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (entries.isEmpty && !state.isLoading && state.error == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: state.browsing.isNotEmpty
                          ? s.historyRangeEmpty
                          : privacy
                          ? s.privacyPausedHistory
                          : state.preferences.browsingEnabled
                          ? s.historyPageTitle4
                          : s.historyPageTitle5,
                      message: state.browsing.isNotEmpty
                          ? s.historyRangeEmptyHint
                          : state.preferences.browsingEnabled
                          ? s.historyPageMessage
                          : s.historyPageMessage2,
                      icon: Icons.history,
                    ),
                  ),
                for (final group in HistoryDayGroup.values)
                  if (entries.any(
                    (e) => historyDayGroup(e.visitedAt, now) == group,
                  )) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                        child: Text(switch (group) {
                          HistoryDayGroup.today => s.historyRangeToday,
                          HistoryDayGroup.yesterday => s.historyYesterday,
                          HistoryDayGroup.earlier => s.historyEarlier,
                        }, style: historyText(context, 11, secondary: true)),
                      ),
                    ),
                    SliverList.list(
                      children: [
                        for (final entry in entries.where(
                          (e) => historyDayGroup(e.visitedAt, now) == group,
                        ))
                          HistoryArtworkRow(
                            entry: entry,
                            now: now,
                            selecting: _selecting,
                            selected: _selected.contains(entry.artwork.id),
                            enabled: !busy,
                            onSelect: () => setState(() {
                              if (!_selected.remove(entry.artwork.id)) {
                                _selected.add(entry.artwork.id);
                              }
                            }),
                            onStartSelection: () => setState(() {
                              _selecting = true;
                              _selected.add(entry.artwork.id);
                            }),
                          ),
                      ],
                    ),
                  ],
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: _selecting
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: FilledButton.icon(
                    key: const ValueKey('history-remove-selected'),
                    onPressed: busy || _selected.isEmpty ? null : _remove,
                    icon: const AppGlyphIcon(AppGlyph.trash, size: 16),
                    label: Text(s.historyPageLabel),
                  ),
                )
              : InkWell(
                  key: const ValueKey('history-settings'),
                  onTap: () => context.push('/settings/history'),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          AppGlyphIcon(
                            AppGlyph.shieldCheck,
                            size: 12,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              s.historyLocalNotice,
                              style: historyText(context, 9, secondary: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

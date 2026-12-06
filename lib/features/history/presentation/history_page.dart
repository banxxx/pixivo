import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../application/history_controller.dart';
import '../../settings/application/app_preferences_provider.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final _selected = <String>{};
  bool _selecting = false;

  void _endSelection() {
    _selected.clear();
    _selecting = false;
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

  Future<void> _removeSelected() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final ids = Set<String>.of(_selected);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.historyPageTitle),
        content: Text(context.l10n.historyPageContent((ids.length).toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.downloadsPageChild2),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final controller = ref.read(historyControllerProvider.notifier);
    for (final id in ids) {
      if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
      await controller.removeArtwork(id);
      if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
      if (ref.read(historyControllerProvider).error != null) break;
      _selected.remove(id);
    }
    setState(() {
      if (_selected.isEmpty) _endSelection();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (mounted) setState(_endSelection);
    });
    final state = ref.watch(historyControllerProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final entries = state.browsing;
    final privacy = ref.watch(
      appPreferencesProvider.select((s) => s.value.privacyMode),
    );
    final busy = state.isLoading || state.isSaving;
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_endSelection);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          title: Text(
            _selecting
                ? context.l10n.bookmarksPageTitle2(
                    (_selected.length).toString(),
                  )
                : context.l10n.historyPageTitle2,
          ),
          actions: [
            TextButton(
              key: const ValueKey('history-select'),
              onPressed: busy || entries.isEmpty
                  ? null
                  : () => setState(() {
                      if (_selecting) {
                        _selected.addAll(
                          entries.map((entry) => entry.artwork.id),
                        );
                      } else {
                        _selecting = true;
                      }
                    }),
              child: Text(
                _selecting
                    ? context.l10n.bookmarksPageChild2
                    : context.l10n.bookmarksPageChild3,
              ),
            ),
            IconButton(
              tooltip: context.l10n.historyPageTooltip,
              onPressed: () => context.push('/settings/history'),
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: ref.read(historyControllerProvider.notifier).reload,
            child: CustomScrollView(
              key: ValueKey(('history-scroll', scope)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (busy)
                  SliverToBoxAdapter(
                    child: LinearProgressIndicator(
                      semanticsLabel: context.l10n.historyPageSemanticsLabel,
                    ),
                  ),
                if (state.error != null)
                  SliverToBoxAdapter(
                    child: ListTile(
                      title: Text(context.l10n.historyPageTitle3),
                      subtitle: Text(context.l10n.historyPageSubtitle),
                      trailing: TextButton(
                        onPressed: busy
                            ? null
                            : ref
                                  .read(historyControllerProvider.notifier)
                                  .reload,
                        child: Text(context.l10n.reload),
                      ),
                    ),
                  ),
                if ((privacy || !state.preferences.browsingEnabled) &&
                    entries.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Text(
                        privacy
                            ? context.l10n.privacyPausedHistory
                            : context.l10n.historyPageChild,
                      ),
                    ),
                  ),
                if (entries.isEmpty && !state.isLoading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: privacy
                          ? context.l10n.privacyPausedHistory
                          : state.preferences.browsingEnabled
                          ? context.l10n.historyPageTitle4
                          : context.l10n.historyPageTitle5,
                      message: state.preferences.browsingEnabled
                          ? context.l10n.historyPageMessage
                          : context.l10n.historyPageMessage2,
                      icon: Icons.history,
                    ),
                  ),
                for (var index = 0; index < entries.length; index++) ...[
                  if (index == 0 ||
                      _dateLabel(entries[index].visitedAt) !=
                          _dateLabel(entries[index - 1].visitedAt)) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: Text(
                          _dateLabel(entries[index].visitedAt),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                    ArtworkGrid(
                      artworks: entries
                          .skip(index)
                          .takeWhile(
                            (entry) =>
                                _dateLabel(entry.visitedAt) ==
                                _dateLabel(entries[index].visitedAt),
                          )
                          .map((entry) => entry.artwork)
                          .toList(),
                      selectedIds: _selecting ? _selected : null,
                      selectionEnabled: !busy,
                      onSelectionChanged: (id) => setState(() {
                        if (!_selected.remove(id)) _selected.add(id);
                      }),
                    ),
                  ],
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
        bottomNavigationBar: !_selecting
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    key: const ValueKey('history-remove-selected'),
                    onPressed: busy || _selected.isEmpty
                        ? null
                        : _removeSelected,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(context.l10n.historyPageLabel),
                  ),
                ),
              ),
      ),
    );
  }
}

String _dateLabel(DateTime value) {
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

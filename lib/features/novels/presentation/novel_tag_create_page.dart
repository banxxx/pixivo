import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_favorites_providers.dart';
import '../application/novel_providers.dart';
import '../application/novel_tag_job.dart';
import '../domain/novel.dart';
import 'novel_favorites_modals.dart';
import 'novel_favorites_widgets.dart';
import 'novel_tag_components.dart';
import 'novel_widgets.dart';

class NovelTagCreatePage extends ConsumerWidget {
  const NovelTagCreatePage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _Draft(
    key: ValueKey((ref.watch(novelActionScopeProvider), initialVisibility)),
    initial: initialVisibility,
  );
}

class _Draft extends ConsumerStatefulWidget {
  const _Draft({required this.initial, super.key});
  final BookmarkVisibility initial;
  @override
  ConsumerState<_Draft> createState() => _DraftState();
}

class _DraftState extends ConsumerState<_Draft> {
  late final _scope = ref.read(novelActionScopeProvider);
  late BookmarkVisibility _visibility = widget.initial;
  final _name = TextEditingController(), _scroll = ScrollController();
  final _selected = <String>{};
  bool _waiting = false;
  String? _error;
  bool get _valid => mounted && _scope == ref.read(novelActionScopeProvider);
  NovelQuery get _query => NovelQuery(
    kind: NovelFeedKind.bookmarks,
    userId: _scope.user,
    visibility: _visibility,
  );
  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/novels/bookmarks/tags?visibility=${_visibility.name}');
    }
  }

  Future<bool?> _confirm(Widget child, List<Novel> entries) =>
      showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        barrierColor: CollectionStyle.scrim(context),
        builder: (_) =>
            NovelFavoriteGuard(scope: _scope, novels: entries, child: child),
      );
  Future<void> _save(List<Novel> items) async {
    final l = context.l10n, job = ref.read(novelTagJobProvider.notifier);
    if (_waiting || ref.read(novelTagJobProvider).busy) return;
    if (ref.read(novelTagJobProvider).unresolved) {
      context.push('/novels/bookmarks/tags/progress');
      return;
    }
    final name = _name.text.trim();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (name.isEmpty || RegExp(r'\s').hasMatch(name) || _selected.isEmpty) {
      setState(
        () => _error = name.isEmpty
            ? l.ntNameRequired
            : RegExp(r'\s').hasMatch(name)
            ? l.ntNameSpace
            : l.ntSelectRequired,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _waiting = true;
      _error = null;
    });
    final targets = items.where((n) => _selected.contains(n.id)).toList();
    try {
      final checked = await job.prepare(name, _visibility, targets);
      if (!_valid) return;
      if (!checked) {
        setState(() => _error = l.ntPreflightFail);
        return;
      }
      var state = ref.read(novelTagJobProvider);
      if (state.full.isNotEmpty) {
        final full = state.full;
        final yes = await _confirm(
          NovelTagConfirm(
            tag: name,
            count: full.length,
            remaining: state.entries.length - full.length,
            fullNames: [
              for (final n in targets)
                if (full.contains(n.id)) n.title,
            ],
          ),
          targets,
        );
        if (!_valid || yes != true) return;
        job.excludeFull();
        setState(() => _selected.removeAll(full));
        state = ref.read(novelTagJobProvider);
        if (state.entries.isEmpty) return;
      }
      final existing = ref
          .read(novelFavoriteTagsProvider(_visibility))
          .items
          .where((t) => t.name == name)
          .firstOrNull;
      final accepted = await _confirm(
        NovelTagConfirm(
          tag: name,
          count: state.entries.length,
          existing: existing != null,
          existingCount: existing?.count,
        ),
        state.entries,
      );
      if (!mounted || !_valid || accepted != true) return;
      unawaited(job.commit());
      if (!mounted || !_valid) return;
      context.go('/novels/bookmarks/tags/progress');
    } finally {
      if (_valid) setState(() => _waiting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    ref.watch(novelFavoriteTagsProvider(_visibility));
    final p = novelFavoritesFeedProvider(_query),
        s = ref.watch(p),
        controller = ref.read(p.notifier),
        job = ref.watch(novelTagJobProvider);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21,
        locked = _waiting || job.busy;
    final allowed = s.items
        .where((n) => ref.watch(novelGateProvider(n)) == null)
        .map((n) => n.id)
        .toSet();
    _selected.retainAll(allowed);
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: novelTagsHeader(
          context,
          title: l.ntCreateTitle,
          back: locked ? null : _back,
          centered: true,
          actions: [
            TextButton(
              key: const ValueKey('nt-save'),
              onPressed: locked || _scope.user == null
                  ? null
                  : () => _save(s.items),
              child: Text(
                l.tagsSave,
                style: TextStyle(
                  color:
                      !locked &&
                          _error == l.ntNameRequired &&
                          _name.text.trim().isEmpty
                      ? c.onSurfaceVariant
                      : null,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        body: _scope.user == null
            ? NovelFavoriteStatus(
                title: l.nfGuest,
                message: l.nfGuestHint,
                action: l.novelGoLogin,
                onAction: () => context.push(
                  Uri(
                    path: '/login',
                    queryParameters: {
                      'next':
                          '/novels/bookmarks/tags/new?visibility=${_visibility.name}',
                    },
                  ).toString(),
                ),
              )
            : ListView(
                controller: _scroll,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  ConstrainedBox(
                    key: const ValueKey('nt-name-wrap'),
                    constraints: BoxConstraints(minHeight: large ? 190 : 104),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 4,
                        children: [
                          Text(
                            l.ntName,
                            style: TextStyle(
                              fontSize: 10,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                          Stack(
                            alignment: AlignmentDirectional.centerEnd,
                            children: [
                              TextField(
                                key: const ValueKey('nt-name'),
                                controller: _name,
                                enabled: !locked && !job.unresolved,
                                style: const TextStyle(fontSize: 12),
                                onChanged: (_) => setState(() => _error = null),
                                decoration: CollectionStyle.field(
                                  context,
                                  l.ntNameHint,
                                  clearable: true,
                                ),
                              ),
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: _name.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l.clear,
                                        onPressed: locked || job.unresolved
                                            ? null
                                            : () => setState(() {
                                                _name.clear();
                                                _error = null;
                                              }),
                                        icon: Icon(
                                          Icons.highlight_off,
                                          size: 16,
                                          color: c.onSurfaceVariant,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          Text(
                            _error ?? l.ntNameNote,
                            style: TextStyle(
                              fontSize: 9,
                              color: _error == null
                                  ? c.onSurfaceVariant
                                  : CollectionStyle.warning(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  NovelTagRange(
                    creating: true,
                    value: _visibility,
                    onChanged: locked || job.unresolved
                        ? null
                        : (v) => setState(() {
                            _visibility = v;
                            _selected.clear();
                            _error = null;
                          }),
                  ),
                  SizedBox(
                    key: const ValueKey('nt-pick-header'),
                    height: large ? 58 : 34,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              l.ntPickTitle,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          Text(
                            l.ntSelected(_selected.length),
                            style: TextStyle(
                              fontSize: 9,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_waiting && job.busy) const LinearProgressIndicator(),
                  if (job.unresolved)
                    TextButton(
                      key: const ValueKey('nt-resume'),
                      onPressed: () =>
                          context.push('/novels/bookmarks/tags/progress'),
                      child: Text(l.ntPending),
                    ),
                  if (s.isInitialLoading || s.isRefreshing)
                    const Center(child: CircularProgressIndicator()),
                  if (s.initialError != null || s.refreshError != null)
                    NovelError(
                      s.initialError ?? s.refreshError,
                      controller.refresh,
                    ),
                  if (s.hasLoaded &&
                      s.items.isEmpty &&
                      s.nextCursor == null &&
                      !s.isRefreshing &&
                      s.refreshError == null)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l.ntNoCandidates,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  for (final n in s.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          NovelFavoriteRow(
                            novel: n,
                            selected: _selected.contains(n.id),
                            onOpen: null,
                            onEdit: null,
                            onSelect: locked || job.unresolved
                                ? null
                                : () => setState(() {
                                    if (!_selected.remove(n.id)) {
                                      _selected.add(n.id);
                                    }
                                  }),
                          ),
                          if (n != s.items.last)
                            const Divider(height: 1, thickness: 1),
                        ],
                      ),
                    ),
                  NovelFavoriteFooter(
                    state: s,
                    actionKey: const ValueKey('nt-pick-more'),
                    onRefresh: controller.refresh,
                    onLoadMore: controller.loadMore,
                    emptyHint: s.items.isEmpty ? l.favoritesMoreHint : null,
                    locked: locked,
                  ),
                ],
              ),
      ),
    );
  }
}

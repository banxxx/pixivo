import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_favorites_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_detail_modals.dart';
import 'novel_widgets.dart';

class NovelFavoriteGuard extends ConsumerWidget {
  const NovelFavoriteGuard({
    required this.scope,
    required this.child,
    this.novels = const [],
    super.key,
  });
  final NovelActionScope scope;
  final Widget child;
  final List<Novel> novels;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stale =
        scope != ref.watch(novelActionScopeProvider) ||
        novels.any((n) => ref.watch(novelGateProvider(n)) != null);
    if (stale) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || route?.isActive != true) return;
        if (route!.isCurrent) {
          Navigator.pop(context);
        } else {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
    return stale ? const SizedBox.shrink() : child;
  }
}

class NovelFavoriteConfirm extends StatelessWidget {
  const NovelFavoriteConfirm({required this.count, super.key});
  final int count;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget action(bool yes) => SizedBox(
      height: large ? 64 : 48,
      width: double.infinity,
      child: FilledButton(
        key: ValueKey(yes ? 'nf-confirm' : 'nf-confirm-cancel'),
        onPressed: () => Navigator.pop(context, yes),
        style: FilledButton.styleFrom(
          backgroundColor: yes
              ? const Color(0xFFFF4F5D)
              : c.surfaceContainerLow,
          foregroundColor: yes ? Colors.white : c.onSurface,
        ).withoutPressOverlay(),
        child: Text(yes ? l.removeBookmark : l.cancel),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 25),
      child: AppFrostedModalSurface(
        child: SizedBox(
          key: const ValueKey('nf-confirm-dialog'),
          width: 340,
          height: large
              ? math.min(560, MediaQuery.sizeOf(context).height - 80)
              : 300,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEFF1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFFF4F5D),
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.nfConfirmTitle(count.toString()),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.nfConfirmBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.6,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (large) ...[
                  action(false),
                  const SizedBox(height: 12),
                  action(true),
                ] else
                  Row(
                    children: [
                      Expanded(child: action(false)),
                      const SizedBox(width: 12),
                      Expanded(child: action(true)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NovelFavoriteTagSheet extends ConsumerStatefulWidget {
  const NovelFavoriteTagSheet({
    required this.visibility,
    this.selected,
    super.key,
  });
  final BookmarkVisibility visibility;
  final String? selected;
  @override
  ConsumerState<NovelFavoriteTagSheet> createState() =>
      _NovelFavoriteTagSheetState();
}

class _NovelFavoriteTagSheetState extends ConsumerState<NovelFavoriteTagSheet> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final p = novelFavoriteTagsProvider(widget.visibility), s = ref.watch(p);
    final controller = ref.read(p.notifier);
    final tags = s.items
        .where((t) => t.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    return NovelSheetShell(
      key: const ValueKey('nf-tag-sheet'),
      height: 530,
      title: l.nfTagTitle,
      subtitle: l.nfTagScope(
        widget.visibility == BookmarkVisibility.public
            ? l.publicVisibility
            : l.privateVisibility,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('nf-tag-search'),
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: l.nfTagSearch,
              prefixIcon: const Icon(Icons.search, size: 18),
            ),
          ),
          const SizedBox(height: 8),
          if (s.isInitialLoading || s.isRefreshing)
            const LinearProgressIndicator(),
          ListTile(
            key: const ValueKey('nf-tag-all'),
            title: Text(
              l.bookmarkTagsSheetTitle2,
              style: const TextStyle(fontSize: 11),
            ),
            trailing: widget.selected == null
                ? Icon(Icons.check, size: 16, color: c.primary)
                : null,
            onTap: () => Navigator.pop(context, ''),
          ),
          for (final tag in tags)
            ListTile(
              key: ValueKey('nf-tag-${tag.name}'),
              dense: true,
              title: Text(tag.name, style: const TextStyle(fontSize: 11)),
              trailing: tag.name == widget.selected
                  ? Icon(Icons.check, size: 16, color: c.primary)
                  : tag.count == null
                  ? null
                  : Text(
                      '${tag.count}',
                      style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
                    ),
              onTap: () => Navigator.pop(context, tag.name),
            ),
          if (s.initialError != null || s.refreshError != null)
            NovelError(s.initialError ?? s.refreshError, controller.refresh),
          if (s.loadMoreError != null) Text(novelFailureLabel(s.loadMoreError)),
          if (tags.isEmpty && s.hasLoaded)
            Text(l.nfTagNone, style: const TextStyle(fontSize: 12)),
          if (s.canLoadMore)
            TextButton(
              key: const ValueKey('nf-tag-more'),
              onPressed: s.isLoadingMore ? null : controller.loadMore,
              child: Text(l.nfLoadMore),
            ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            key: const ValueKey('nf-manage-tags'),
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.push(
                '/novels/bookmarks/tags?visibility=${widget.visibility.name}',
              );
            },
            child: Text(l.ntManage),
          ),
          Text(
            l.nfTagNote,
            style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

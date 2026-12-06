import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../comments/domain/comment.dart';
import '../../comments/presentation/comments_page.dart';
import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import '../domain/novel.dart';
import 'novel_widgets.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/application/bookmark_preferences.dart';

class NovelDetailPage extends ConsumerWidget {
  const NovelDetailPage({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.novelDetailPageTitle)),
    body: ref
        .watch(novelDetailProvider(id))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              NovelError(error, () => ref.invalidate(novelDetailProvider(id))),
          data: (novel) => NovelGate(
            novel: novel,
            builder: (_) => _Detail(novel: novel),
          ),
        ),
  );
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.novel});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: novel.id,
    ));
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final progress = ref
        .watch(novelReadingProvider)
        .library
        ?.forNovel(novel.id);
    final saved = state.value ?? novel.isBookmarked;
    final preferences = ref.watch(appPreferencesProvider);
    final range = ref.watch(bookmarkPreferencesProvider);
    final bookmarkBusy =
        state.busy ||
        state.uncertain ||
        preferences.restoring ||
        preferences.restoreFailed ||
        range.isRestoring ||
        range.isSaving;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (novel.cover != null)
          Center(
            child: SizedBox(
              width: 140,
              height: 190,
              child: AppImage(uri: novel.cover),
            ),
          ),
        const SizedBox(height: 16),
        Text(novel.title, style: Theme.of(context).textTheme.headlineSmall),
        TextButton(
          onPressed: novel.author.id == null
              ? null
              : () => context.push(
                  '/artists/${Uri.encodeComponent(novel.author.id!)}',
                ),
          child: Text(
            novel.author.name.isEmpty
                ? context.l10n.novelDetailPageChild
                : novel.author.name,
          ),
        ),
        Text(
          '${novel.textLength == null ? context.l10n.novelDetailPageChildren : context.l10n.novelDetailPageChildren2((novel.textLength).toString())}${novel.bookmarkCount == null ? '' : context.l10n.novelDetailPageChildren3((novel.bookmarkCount).toString())}',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('novel-read'),
          onPressed: () => context.push('/novels/${novel.id}/read'),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(
            progress == null
                ? context.l10n.novelDetailPageLabel
                : context.l10n.novelDetailPageLabel2,
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('novel-bookmark'),
              onLongPress: bookmarkBusy
                  ? null
                  : () => editNovelBookmark(context, ref, novel),
              onPressed: bookmarkBusy
                  ? null
                  : () => toggleNovelBookmark(context, ref, novel),
              icon: Icon(
                saved == true ? Icons.favorite : Icons.favorite_border,
              ),
              label: Text(
                state.busy
                    ? context.l10n.novelDetailPageLabel3
                    : saved == true
                    ? context.l10n.removeBookmark
                    : context.l10n.bookmark,
              ),
            ),
            TextButton(
              onPressed: state.busy || state.uncertain
                  ? null
                  : () => editNovelBookmark(context, ref, novel),
              child: Text(context.l10n.novelDetailPageChild2),
            ),
            TextButton(
              onPressed: () => context.push('/novels/${novel.id}/comments'),
              child: Text(context.l10n.artworkDetailPageLabel),
            ),
          ],
        ),
        if (state.failure != null) Text(novelFailureLabel(state.failure)),
        if (state.uncertain)
          TextButton(
            onPressed: state.busy ? null : controller.verify,
            child: Text(context.l10n.novelDetailPageChild3),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final tag in novel.tags) Chip(label: Text(tag))],
        ),
        const SizedBox(height: 16),
        SelectableText(
          novel.caption.isEmpty
              ? context.l10n.novelDetailPageChildren4
              : novel.caption,
        ),
        if (novel.seriesId != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              novel.seriesTitle?.isNotEmpty == true
                  ? novel.seriesTitle!
                  : context.l10n.novelDetailPageTitle2,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/novel-series/${novel.seriesId}'),
          ),
      ],
    );
  }
}

class NovelCommentsPage extends ConsumerWidget {
  const NovelCommentsPage({required this.id, this.parentId, super.key});
  final String id;
  final String? parentId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(novelDetailProvider(id))
      .when(
        loading: () => Scaffold(
          appBar: AppBar(title: Text(context.l10n.novelDetailPageTitle3)),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          appBar: AppBar(title: Text(context.l10n.novelDetailPageTitle3)),
          body: NovelError(
            error,
            () => ref.invalidate(novelDetailProvider(id)),
          ),
        ),
        data: (novel) => ref.watch(novelGateProvider(novel)) == null
            ? CommentsPage(query: CommentQuery.novel(id, parentId: parentId))
            : Scaffold(
                appBar: AppBar(title: Text(context.l10n.novelDetailPageTitle3)),
                body: NovelGate(
                  novel: novel,
                  builder: (_) => CommentsPage(
                    query: CommentQuery.novel(id, parentId: parentId),
                  ),
                ),
              ),
      );
}

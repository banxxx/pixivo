import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';
import 'comment_labels.dart';

class CommentsPage extends ConsumerWidget {
  const CommentsPage({required this.query, super.key});
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _CommentsContent(
    key: ValueKey((query, ref.watch(artworkAccountScopeProvider))),
    query: query,
  );
}

class _CommentsContent extends ConsumerWidget {
  const _CommentsContent({required this.query, super.key});
  final CommentQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(commentsProvider(query));
    final controller = ref.read(commentsProvider(query).notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          query.parentId == null
              ? context.l10n.commentsPageTitle
              : context.l10n.commentsPageTitle2,
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: [
                    if (state.isInitialLoading || state.isRefreshing)
                      LinearProgressIndicator(
                        semanticsLabel: context.l10n.commentsPageSemanticsLabel,
                      ),
                    if (state.initialError != null ||
                        state.refreshError != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          commentFailureLabel(
                            state.initialError ?? state.refreshError,
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: controller.refresh,
                          child: Text(context.l10n.commentsPageChild),
                        ),
                      ),
                    if (state.hasLoaded && state.items.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          context.l10n.commentsPageChild2,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final comment in state.items)
                      _CommentRow(comment: comment, query: query),
                    if (state.loadMoreError != null)
                      Text(commentFailureLabel(state.loadMoreError)),
                    if (state.isLoadingMore)
                      const Center(child: CircularProgressIndicator())
                    else if (state.canLoadMore)
                      TextButton(
                        onPressed: () => controller.loadMore(),
                        child: Text(context.l10n.commentsPageChild3),
                      ),
                    if (state.cursorLoopDetected)
                      TextButton(
                        onPressed: controller.refresh,
                        child: Text(context.l10n.commentsPageChild4),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * .6,
              ),
              child: SingleChildScrollView(
                child: _CommentComposer(query: query),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentRow extends ConsumerWidget {
  const _CommentRow({required this.comment, required this.query});
  final Comment comment;
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = comment.author.name.isEmpty
        ? context.l10n.commentsPageBuild
        : comment.author.name;
    return Padding(
      key: ValueKey('comment-${comment.id}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ArtistAvatar(artist: comment.author, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                if (comment.isUnavailable)
                  Text(context.l10n.commentsPageChildren)
                else if (comment.stamp case final stamp?)
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: stamp.image == null
                        ? Center(
                            child: Text(
                              context.l10n.commentsPageChild5(
                                (stamp.id).toString(),
                              ),
                            ),
                          )
                        : AppImage(uri: stamp.image, fit: BoxFit.contain),
                  )
                else
                  SelectableText(comment.text),
                if (comment.createdAt case final date?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${date.toLocal().year}-${date.toLocal().month.toString().padLeft(2, '0')}-${date.toLocal().day.toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                if (!comment.isUnavailable && query.parentId == null)
                  TextButton(
                    key: ValueKey('comment-replies-${comment.id}'),
                    onPressed: () => context.push(
                      '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}/comments/${Uri.encodeComponent(comment.id)}/replies',
                    ),
                    child: Text(
                      comment.hasReplies
                          ? context.l10n.commentsPageChild6
                          : context.l10n.commentsPageChild7,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentComposer extends ConsumerStatefulWidget {
  const _CommentComposer({required this.query});
  final CommentQuery query;
  @override
  ConsumerState<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<_CommentComposer> {
  late TextEditingController _text;
  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: ref.read(commentSubmissionProvider(widget.query)).draft.text,
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _chooseStamp() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final stamp = await showModalBottomSheet<CommentStamp>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _StampSheet(),
    );
    if (!mounted ||
        stamp == null ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    _text.clear();
    ref
        .read(commentSubmissionProvider(widget.query).notifier)
        .setDraft(CommentDraft(stampId: stamp.id));
  }

  Future<void> _acknowledgeUnknown() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.commentsPageTitle3),
        content: Text(context.l10n.commentsPageContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.commentsPageChild8),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.commentsPageChild9),
          ),
        ],
      ),
    );
    if (mounted &&
        confirmed == true &&
        scope == ref.read(artworkAccountScopeProvider)) {
      ref
          .read(commentSubmissionProvider(widget.query).notifier)
          .acknowledgeUnknownOutcome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = commentSubmissionProvider(widget.query);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final userId = ref.watch(currentUserIdProvider);
    ref.listen(provider, (previous, next) {
      if (previous?.phase != next.phase &&
          next.phase == CommentSubmissionPhase.sent) {
        _text.clear();
      }
    });
    if (userId == null) {
      return SafeArea(
        top: false,
        child: ListTile(
          title: Text(context.l10n.commentsPageTitle4),
          trailing: TextButton(
            onPressed: () => context.push('/settings/account'),
            child: Text(context.l10n.commentsPageChild10),
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.isUncertain) ...[
              Text(context.l10n.commentsPageChildren2),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: controller.checkOutcome,
                    child: Text(context.l10n.commentsPageChild11),
                  ),
                  TextButton(
                    onPressed: _acknowledgeUnknown,
                    child: Text(context.l10n.commentsPageChild12),
                  ),
                ],
              ),
            ] else if (state.failure != null)
              Text(commentFailureLabel(state.failure))
            else if (state.phase == CommentSubmissionPhase.sent)
              Text(context.l10n.commentsPageChildren3)
            else if (state.isBusy)
              Text(context.l10n.commentsPageChildren4),
            if (state.draft.stampId case final stampId?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.l10n.commentsPageTitle5((stampId).toString()),
                ),
                trailing: TextButton(
                  onPressed: state.canEdit
                      ? () => controller.setDraft(const CommentDraft())
                      : null,
                  child: Text(context.l10n.commentsPageChild13),
                ),
              )
            else
              TextField(
                key: const ValueKey('comment-input'),
                controller: _text,
                minLines: 1,
                maxLines: 3,
                enabled: state.canEdit,
                decoration: InputDecoration(
                  hintText: widget.query.parentId == null
                      ? context.l10n.commentsPageHintText
                      : context.l10n.commentsPageHintText2,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (text) =>
                    controller.setDraft(CommentDraft(text: text)),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton(
                  tooltip: context.l10n.commentsPageTooltip,
                  onPressed: state.canEdit ? _chooseStamp : null,
                  icon: const Icon(Icons.emoji_emotions_outlined),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: state.canEdit && state.draft.isValid
                      ? controller.submit
                      : null,
                  child: Text(
                    widget.query.parentId == null
                        ? context.l10n.commentsPageChild14
                        : context.l10n.commentsPageChild15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StampSheet extends ConsumerWidget {
  const _StampSheet();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stamps = ref.watch(commentStampsProvider);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .55,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.commentsPageTooltip,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: stamps.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(commentStampsProvider),
                      child: Text(context.l10n.commentsPageChild16),
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? Center(child: Text(context.l10n.commentsPageChild17))
                      : GridView.extent(
                          maxCrossAxisExtent: 96,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          children: [
                            for (final stamp in items)
                              Semantics(
                                label: context.l10n.commentsPageChild5(
                                  (stamp.id).toString(),
                                ),
                                button: true,
                                child: InkWell(
                                  onTap: () => Navigator.pop(context, stamp),
                                  child: stamp.image == null
                                      ? Center(
                                          child: Text(
                                            context.l10n.commentsPageChild5(
                                              (stamp.id).toString(),
                                            ),
                                          ),
                                        )
                                      : AppImage(
                                          uri: stamp.image,
                                          fit: BoxFit.contain,
                                        ),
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

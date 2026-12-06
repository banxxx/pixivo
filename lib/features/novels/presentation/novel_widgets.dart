import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/application/bookmark_preferences.dart';
import '../../settings/application/interaction_preferences_provider.dart';

String novelFailureLabel(Object? error) => switch (error) {
  AppFailure(kind: AppFailureKind.authenticationRequired) =>
    defaultAppStrings.failureSignIn,
  AppFailure(kind: AppFailureKind.permissionDenied) =>
    defaultAppStrings.mangaLabelsMangaFailureLabel,
  AppFailure(kind: AppFailureKind.notFound) =>
    defaultAppStrings.mangaLabelsMangaFailureLabel2,
  AppFailure(kind: AppFailureKind.rateLimited) =>
    defaultAppStrings.failureRateLimited,
  AppFailure(kind: AppFailureKind.invalidData) =>
    defaultAppStrings.mangaLabelsMangaFailureLabel3,
  AppFailure(kind: AppFailureKind.storage) =>
    defaultAppStrings.mangaLabelsMangaFailureLabel4,
  _ => defaultAppStrings.failureLoading,
};

class NovelError extends StatelessWidget {
  const NovelError(this.error, this.retry, {super.key});
  final Object? error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(novelFailureLabel(error)),
        TextButton(onPressed: retry, child: Text(context.l10n.retry)),
      ],
    ),
  );
}

class NovelGate extends ConsumerWidget {
  const NovelGate({required this.novel, required this.builder, super.key});
  final Novel novel;
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(novelGateProvider(novel));
    if (gate == null) return builder(context);
    if (gate == ArtworkContentGate.restoring) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              gate == ArtworkContentGate.restoreFailed
                  ? context.l10n.artworkContentGuardChildren2
                  : gate == ArtworkContentGate.restricted
                  ? context.l10n.novelWidgetsChildren
                  : context.l10n.novelWidgetsChildren2,
            ),
            if (gate == ArtworkContentGate.restoreFailed)
              TextButton(
                onPressed: () => ref.invalidate(contentControlsProvider),
                child: Text(context.l10n.novelWidgetsChild),
              ),
            if ({
              ArtworkContentGate.sensitive,
              ArtworkContentGate.localRule,
              ArtworkContentGate.ai,
            }.contains(gate))
              TextButton(
                onPressed: () => ref
                    .read(contentControlsProvider.notifier)
                    .reveal('novel:${novel.id}'),
                child: Text(context.l10n.novelWidgetsChild2),
              ),
          ],
        ),
      ),
    );
  }
}

class NovelRow extends ConsumerWidget {
  const NovelRow({
    required this.novel,
    this.selected,
    this.onSelect,
    super.key,
  });
  final Novel novel;
  final bool? selected;
  final VoidCallback? onSelect;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(novelGateProvider(novel));
    final state = ref.watch(
      novelActionProvider((kind: NovelActionKind.bookmark, id: novel.id)),
    );
    return ListTile(
      key: ValueKey('novel-${novel.id}'),
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      leading: selected != null
          ? Checkbox(value: selected, onChanged: (_) => onSelect?.call())
          : SizedBox(
              width: 50,
              height: 68,
              child: gate == null && novel.cover != null
                  ? AppImage(uri: novel.cover)
                  : const Icon(Icons.menu_book_outlined),
            ),
      title: Text(
        gate == null ? novel.title : context.l10n.novelWidgetsTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        gate == null
            ? '${novel.author.name.isEmpty ? context.l10n.novelDetailPageChild : novel.author.name}\n${novel.textLength == null ? context.l10n.novelDetailPageChildren : context.l10n.novelDetailPageChildren2((novel.textLength).toString())}${(state.value ?? novel.isBookmarked) == true ? context.l10n.novelWidgetsSubtitle : ''}'
            : context.l10n.novelWidgetsSubtitle2,
      ),
      trailing: const Icon(Icons.chevron_right),
      isThreeLine: gate == null,
      onTap: () => onSelect != null
          ? onSelect!()
          : context.push('/novels/${Uri.encodeComponent(novel.id)}'),
    );
  }
}

Future<void> toggleNovelBookmark(
  BuildContext context,
  WidgetRef ref,
  Novel novel,
) async {
  final p = ref.read(appPreferencesProvider);
  final range = ref.read(bookmarkPreferencesProvider);
  if (p.restoring || p.restoreFailed || range.isRestoring || range.isSaving) {
    return;
  }
  if (range.failure == BookmarkPreferencesFailure.restore) {
    await editNovelBookmark(context, ref, novel);
    return;
  }
  if (!p.value.interaction.directBookmark) {
    await editNovelBookmark(context, ref, novel);
    return;
  }
  final provider = novelActionProvider((
    kind: NovelActionKind.bookmark,
    id: novel.id,
  ));
  final controller = ref.read(provider.notifier);
  final scope = ref.read(artworkAccountScopeProvider);
  if (ref.read(provider).busy || ref.read(provider).uncertain) return;
  if (ref.read(provider).value == null && !await controller.verify()) return;
  if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
    return;
  }
  if (ref.read(provider).value == true) {
    await controller.set(false);
    return;
  }
  final visibility = ref.read(effectiveBookmarkVisibilityProvider);
  if (visibility == null) {
    await editNovelBookmark(context, ref, novel);
    return;
  }
  final saved = await controller.set(true, visibility: visibility);
  if (context.mounted &&
      scope == ref.read(artworkAccountScopeProvider) &&
      saved) {
    await ref
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(visibility);
  }
}

Future<void> editNovelBookmark(
  BuildContext context,
  WidgetRef ref,
  Novel novel,
) async {
  final provider = novelActionProvider((
    kind: NovelActionKind.bookmark,
    id: novel.id,
  ));
  final controller = ref.read(provider.notifier);
  final scope = ref.read(artworkAccountScopeProvider);
  await controller.verify();
  if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
    return;
  }
  final state = ref.read(provider);
  if (state.detail == null || state.uncertain || state.failure != null) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => NovelBookmarkSheet(novel: novel),
  );
}

class NovelBookmarkSheet extends ConsumerStatefulWidget {
  const NovelBookmarkSheet({required this.novel, super.key});
  final Novel novel;
  @override
  ConsumerState<NovelBookmarkSheet> createState() => _NovelBookmarkSheetState();
}

class _NovelBookmarkSheetState extends ConsumerState<NovelBookmarkSheet> {
  late final TextEditingController _tags;
  late BookmarkVisibility? _visibility;
  bool _saving = false;
  String? _error;
  late final ArtworkAccountScope _scope;
  NovelActionKey get _key =>
      (kind: NovelActionKind.bookmark, id: widget.novel.id);
  @override
  void initState() {
    super.initState();
    _scope = ref.read(artworkAccountScopeProvider);
    final detail = ref.read(novelActionProvider(_key)).detail!;
    _tags = TextEditingController(text: detail.tags.join(' '));
    _visibility =
        detail.visibility ?? ref.read(effectiveBookmarkVisibilityProvider);
  }

  @override
  void dispose() {
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _scope != ref.read(artworkAccountScopeProvider)) return;
    if (_visibility == null) {
      setState(() => _error = context.l10n.bookmarkEditSheetSave);
      return;
    }
    final tags = _tags.text.trim().isEmpty
        ? <String>[]
        : _tags.text.trim().split(RegExp(r'\s+')).toSet().toList();
    if (tags.length > 10) {
      setState(() => _error = context.l10n.novelWidgetsSave);
      return;
    }
    setState(() => _saving = true);
    final result = await ref
        .read(novelActionProvider(_key).notifier)
        .set(true, visibility: _visibility!, tags: tags);
    if (!mounted || _scope != ref.read(artworkAccountScopeProvider)) return;
    if (result) {
      await ref
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(_visibility!);
      if (mounted && _scope == ref.read(artworkAccountScopeProvider)) {
        Navigator.pop(context);
      }
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_scope != ref.watch(artworkAccountScopeProvider)) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Text(context.l10n.novelWidgetsChild3),
      );
    }
    final state = ref.watch(novelActionProvider(_key));
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.novelWidgetsChildren3,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SegmentedButton<BookmarkVisibility>(
              segments: [
                ButtonSegment(
                  value: BookmarkVisibility.public,
                  label: Text(context.l10n.publicVisibility),
                ),
                ButtonSegment(
                  value: BookmarkVisibility.private,
                  label: Text(context.l10n.privateVisibility),
                ),
              ],
              selected: {?_visibility},
              emptySelectionAllowed: _visibility == null,
              onSelectionChanged: _saving || state.busy || state.uncertain
                  ? null
                  : (v) => setState(() => _visibility = v.single),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _tags,
              enabled: !state.busy && !state.uncertain,
              decoration: InputDecoration(
                labelText: context.l10n.bookmarkTagsPageTitle,
                helperText: context.l10n.novelWidgetsHelperText,
              ),
            ),
            if (_error != null) Text(_error!),
            if (state.failure != null) Text(novelFailureLabel(state.failure)),
            if (state.uncertain)
              TextButton(
                onPressed: state.busy
                    ? null
                    : () =>
                          ref.read(novelActionProvider(_key).notifier).verify(),
                child: Text(context.l10n.novelWidgetsChild4),
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving || state.busy || state.uncertain
                  ? null
                  : _save,
              child: Text(
                state.busy
                    ? context.l10n.novelBookmarksPageChild2
                    : context.l10n.bookmarkEditSheetChild,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

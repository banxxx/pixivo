import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/artwork_action_theme.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_image.dart';
import '../application/novel_action_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../../shared/widgets/app_modal.dart';
import 'novel_detail_modals.dart';
import 'novel_bookmark_sheet.dart';
export 'novel_bookmark_sheet.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/application/bookmark_preferences.dart';
import '../../settings/application/interaction_preferences_provider.dart';

String novelFailureLabel(Object? error) =>
    defaultAppStrings.authorizationRejection(error) ??
    switch (error) {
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
  if (ref.read(novelGateProvider(novel)) != null) return;
  if (ref.read(currentUserIdProvider) == null) {
    await requestNovelLogin(context, ref, novel);
    return;
  }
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
  final scope = ref.read(novelActionScopeProvider);
  if (ref.read(provider).busy || ref.read(provider).uncertain) return;
  if (ref.read(provider).value == null && !await controller.verify()) return;
  if (!context.mounted ||
      scope != ref.read(novelActionScopeProvider) ||
      ref.read(novelGateProvider(novel)) != null) {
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
  if (context.mounted && scope == ref.read(novelActionScopeProvider) && saved) {
    await ref
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(visibility);
  }
}

Future<void> editNovelBookmark(
  BuildContext context,
  WidgetRef ref,
  Novel novel, {
  bool fromFavorites = false,
}) async {
  if (ref.read(novelGateProvider(novel)) != null) return;
  if (ref.read(currentUserIdProvider) == null) {
    await requestNovelLogin(context, ref, novel);
    return;
  }
  final provider = novelActionProvider((
    kind: NovelActionKind.bookmark,
    id: novel.id,
  ));
  if (ref.read(provider).busy) return;
  final scope = ref.read(novelActionScopeProvider);
  final controller = ref.read(provider.notifier);
  final retained =
      ref.read(provider).uncertain &&
      ref.read(provider).pendingBookmark != null &&
      ref.read(provider).detail != null;
  final verified = retained || await controller.verify();
  if (!context.mounted ||
      scope != ref.read(novelActionScopeProvider) ||
      ref.read(novelGateProvider(novel)) != null ||
      !verified) {
    return;
  }
  final state = ref.read(provider);
  if (state.detail == null ||
      (!retained && (state.uncertain || state.failure != null))) {
    return;
  }
  await showAppBottomSheet<void>(
    context: context,
    barrierColor: fromFavorites ? null : ArtworkActionTheme.scrim(context),
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => NovelModalGuard(
      novel: novel,
      child: fromFavorites
          ? NovelBookmarkSheet(novel: novel, fromFavorites: true)
          : ArtworkActionTheme(child: NovelBookmarkSheet(novel: novel)),
    ),
  );
}

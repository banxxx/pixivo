import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../content_control/application/content_control_providers.dart';
import '../../application/favorites_scope.dart';
import '../../application/global_tag_actions.dart';
import '../../domain/global_tag_editor.dart';
import 'global_tag_dialog.dart';
import '../../domain/artwork.dart';
import '../../domain/bookmark_tag.dart';
import '../../domain/bookmark_visibility.dart';
import 'favorites_components.dart';

String tagVisibilityLabel(BuildContext c, BookmarkVisibility v) =>
    v == BookmarkVisibility.public
    ? c.l10n.publicVisibility
    : c.l10n.privateVisibility;

class TagVisibilityTabs extends StatelessWidget {
  const TagVisibilityTabs({
    required this.value,
    required this.onChanged,
    super.key,
  });
  final BookmarkVisibility value;
  final ValueChanged<BookmarkVisibility>? onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Wrap(
      spacing: 16,
      children: [
        for (final v in BookmarkVisibility.values)
          TextButton(
            key: ValueKey('tag-visibility-${v.name}'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
            ),
            onPressed: onChanged == null ? null : () => onChanged!(v),
            child: Semantics(
              selected: value == v,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (v == BookmarkVisibility.private) ...[
                        const AppGlyphIcon(AppGlyph.lock, size: 12),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        tagVisibilityLabel(context, v),
                        style: favoritesText(
                          context,
                          13,
                          secondary: value != v,
                          weight: value == v
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 18,
                    height: 2,
                    color: value == v
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

Future<bool> showBookmarkTagActions(
  BuildContext context,
  WidgetRef ref,
  FavoritesScope scope,
  BookmarkTag tag,
  BookmarkVisibility visibility,
) async {
  final provider = globalTagActionsProvider(TagCollection.artworks);
  final actions = ref.read(provider);
  final canEdit = actions != null && actions.pendingFor(visibility) == null;
  final result = await showAppBottomSheet<TagOperation>(
    context: context,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (context) => FavoritesScopeGuard(
      scope: scope,
      child: AppFrostedModalSurface(
        sheet: true,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('tag-actions'),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tag.name,
                  style: favoritesText(context, 18, weight: FontWeight.w600),
                ),
                Text(
                  tag.count == null
                      ? tagVisibilityLabel(context, visibility)
                      : context.l10n.tagsRowCount(
                          tag.count!,
                          tagVisibilityLabel(context, visibility),
                        ),
                  style: favoritesText(context, 11, secondary: true),
                ),
                const SizedBox(height: 12),
                ListTile(
                  key: const ValueKey('tag-rename'),
                  enabled: canEdit,
                  onTap: !canEdit
                      ? null
                      : () => Navigator.pop(context, TagOperation.rename),
                  leading: const AppGlyphIcon(AppGlyph.edit),
                  title: Text(context.l10n.tagsRename),
                ),
                ListTile(
                  key: const ValueKey('tag-delete'),
                  enabled: canEdit,
                  onTap: !canEdit
                      ? null
                      : () => Navigator.pop(context, TagOperation.delete),
                  leading: const AppGlyphIcon(AppGlyph.trash),
                  title: Text(context.l10n.tagsDelete),
                ),
                Text(
                  actions == null
                      ? context.l10n.tagsGlobalUnavailable
                      : !canEdit
                      ? context.l10n.tagDemoUnknown
                      : context.l10n.tagDemoScope,
                  style: favoritesText(context, 11, secondary: true),
                ),
                TextButton(
                  key: const ValueKey('tag-actions-close'),
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  if (!context.mounted ||
      result == null ||
      actions == null ||
      !identical(actions, ref.read(provider)) ||
      scope != ref.read(favoritesScopeProvider) ||
      ModalRoute.isCurrentOf(context) != true) {
    return false;
  }
  return showGlobalTagDialog(context, actions, (
    visibility: visibility,
    source: tag.name,
    replacement: result == TagOperation.rename ? tag.name : null,
  ));
}

class BookmarkTagConfirm extends StatelessWidget {
  const BookmarkTagConfirm({
    required this.name,
    required this.visibility,
    required this.count,
    this.existing,
    super.key,
  });
  final String name;
  final BookmarkVisibility visibility;
  final int count;
  final BookmarkTag? existing;
  @override
  Widget build(BuildContext context) => _TagDialog(
    key: const ValueKey('tag-confirm-dialog'),
    title: existing == null
        ? context.l10n.bookmarkTagCreatePageTitle2
        : context.l10n.bookmarkTagCreatePageTitle,
    message: existing == null
        ? context.l10n.bookmarkTagCreatePageContent(name, '$count')
        : context.l10n.tagsDuplicateBody(
            name,
            tagVisibilityLabel(context, visibility),
            count,
          ),
    label: existing == null
        ? context.l10n.bookmarkTagCreatePageChild2
        : context.l10n.tagsJoinExisting,
    actionKey: 'tag-confirm-add',
    extra: existing == null
        ? null
        : Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer
                  .withValues(alpha: .3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              existing!.count == null
                  ? name
                  : context.l10n.tagsRowCount(existing!.count!, name),
              style: favoritesText(context, 12),
            ),
          ),
  );
}

class BookmarkTagLimit extends ConsumerWidget {
  const BookmarkTagLimit({
    required this.works,
    required this.remaining,
    super.key,
  });
  final List<Artwork> works;
  final int remaining;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _TagDialog(
    key: const ValueKey('tag-limit-dialog'),
    danger: true,
    title: context.l10n.tagsLimitTitle,
    message: context.l10n.tagsLimitBody(works.length),
    label: context.l10n.tagsUnselectFull,
    actionKey: 'tag-unselect-full',
    extra: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final work in works)
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer
                  .withValues(alpha: .3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${ref.watch(artworkContentGateProvider(work)) == null ? work.title : context.l10n.tagsHiddenWork} · 10/10',
              style: favoritesText(context, 12),
            ),
          ),
        Text(
          context.l10n.tagsAfterUnselect(remaining),
          style: favoritesText(context, 11, secondary: true),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _TagDialog extends StatelessWidget {
  const _TagDialog({
    required this.title,
    required this.message,
    required this.label,
    required this.actionKey,
    this.extra,
    this.danger = false,
    super.key,
  });
  final String title, message, label, actionKey;
  final Widget? extra;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget button(bool yes) => SizedBox(
      width: double.infinity,
      child: yes
          ? FilledButton(
              key: ValueKey(actionKey),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                textStyle: favoritesText(context, 13, weight: FontWeight.w600),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(label, textAlign: TextAlign.center),
            )
          : TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 320),
      child: AppFrostedModalSurface(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (danger ? c.errorContainer : c.primaryContainer)
                        .withValues(alpha: .4),
                  ),
                  child: AppGlyphIcon(
                    danger ? AppGlyph.circleAlert : AppGlyph.tag,
                    size: 24,
                    color: danger ? c.error : c.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: favoritesText(context, 20, weight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: favoritesText(context, 13, secondary: true),
                textAlign: TextAlign.center,
              ),
              if (extra != null) ...[const SizedBox(height: 12), extra!],
              const SizedBox(height: 12),
              if (MediaQuery.textScalerOf(context).scale(14) > 21)
                Column(
                  children: [
                    button(false),
                    const SizedBox(height: 8),
                    button(true),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: button(false)),
                    const SizedBox(width: 12),
                    Expanded(child: button(true)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

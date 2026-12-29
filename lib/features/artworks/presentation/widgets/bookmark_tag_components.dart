import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../shared/theme/collection_style.dart';
import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_sheet_close_button.dart';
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
  final palette = AppActionColors.of(context);
  final result = await showAppBottomSheet<TagOperation>(
    context: context,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: CollectionStyle.scrim(context),
    builder: (context) => FavoritesScopeGuard(
      scope: scope,
      child: AppFrostedModalSurface(
        sheet: true,
        elevatedFrost: true,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('tag-actions'),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tag.name, style: favoritesText(context, 17)),
                          Text(
                            tag.count == null
                                ? tagVisibilityLabel(context, visibility)
                                : context.l10n.tagsRowCount(
                                    tag.count!,
                                    tagVisibilityLabel(context, visibility),
                                  ),
                            style: favoritesText(context, 10, secondary: true),
                          ),
                        ],
                      ),
                    ),
                    AppSheetCloseButton(
                      tooltip: context.l10n.close,
                      elevatedFrost: true,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Material(
                  color: CollectionStyle.panel(context),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final op in TagOperation.values)
                        ListTile(
                          key: ValueKey(
                            op == TagOperation.rename
                                ? 'tag-rename'
                                : 'tag-delete',
                          ),
                          enabled: canEdit,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          minTileHeight: 52,
                          horizontalTitleGap: 10,
                          minLeadingWidth: 34,
                          onTap: !canEdit
                              ? null
                              : () => Navigator.pop(context, op),
                          leading: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: !canEdit
                                  ? CollectionStyle.raised(context)
                                  : op == TagOperation.rename
                                  ? palette.soft
                                  : CollectionStyle.warningSurface(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: AppGlyphIcon(
                              op == TagOperation.rename
                                  ? AppGlyph.edit
                                  : AppGlyph.trashOutline,
                              size: 17,
                              color: !canEdit
                                  ? null
                                  : op == TagOperation.rename
                                  ? palette.onSoft
                                  : CollectionStyle.warning(context),
                            ),
                          ),
                          title: Text(
                            op == TagOperation.rename
                                ? context.l10n.tagsRename
                                : context.l10n.tagsDelete,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: canEdit && op == TagOperation.delete
                                  ? CollectionStyle.warning(context)
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  actions == null
                      ? context.l10n.tagsGlobalUnavailable
                      : !canEdit
                      ? context.l10n.tagDemoUnknown
                      : context.l10n.tagDemoScope,
                  style: favoritesText(context, 9, secondary: true),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: CollectionStyle.button(context, secondary: true),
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
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppActionColors.of(context).soft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tag,
                  size: 16,
                  color: AppActionColors.of(context).onSoft,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(name, style: favoritesText(context, 11))),
                if (existing!.count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.tagsRowCount(
                      existing!.count!,
                      tagVisibilityLabel(context, visibility),
                    ),
                    style: favoritesText(context, 9, secondary: true),
                  ),
                ],
              ],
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
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: CollectionStyle.warningSurface(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.sell_outlined,
                  size: 16,
                  color: CollectionStyle.warning(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              ref.watch(artworkContentGateProvider(work)) ==
                                  null
                              ? work.title
                              : context.l10n.tagsHiddenWork,
                        ),
                        TextSpan(
                          text: ' · 10/10',
                          style: favoritesText(
                            context,
                            9,
                          ).copyWith(color: CollectionStyle.warning(context)),
                        ),
                      ],
                    ),
                    style: favoritesText(context, 11),
                  ),
                ),
              ],
            ),
          ),
        Text(
          context.l10n.tagsAfterUnselect(remaining),
          style: favoritesText(context, 9, secondary: true),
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
    final actions = AppActionColors.of(context);
    Widget button(bool yes) => SizedBox(
      width: double.infinity,
      child: FilledButton(
        key: yes ? ValueKey(actionKey) : null,
        style: CollectionStyle.button(context, secondary: !yes),
        onPressed: () => Navigator.pop(context, yes),
        child: Text(
          yes ? label : context.l10n.cancel,
          textAlign: TextAlign.center,
        ),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 320),
      child: AppFrostedModalSurface(
        elevatedFrost: true,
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
                    color: danger
                        ? CollectionStyle.warningSurface(context)
                        : actions.soft,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    danger ? Icons.priority_high : Icons.sell_outlined,
                    size: 22,
                    color: danger
                        ? CollectionStyle.warning(context)
                        : actions.onSoft,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: favoritesText(context, 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: favoritesText(
                  context,
                  11,
                  secondary: true,
                ).copyWith(height: 17 / 11),
                textAlign: TextAlign.center,
              ),
              if (extra != null) ...[const SizedBox(height: 10), extra!],
              const SizedBox(height: 10),
              CollectionDialogActions(
                cancel: button(false),
                confirm: button(true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

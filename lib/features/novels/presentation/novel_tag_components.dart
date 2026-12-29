import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface_shadow.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/global_tag_editor.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import 'novel_detail_modals.dart';

String novelTagRangeLabel(BuildContext c, BookmarkVisibility v) =>
    v == BookmarkVisibility.public
    ? c.l10n.publicVisibility
    : c.l10n.privateVisibility;

AppBar novelTagsHeader(
  BuildContext c, {
  required String title,
  required VoidCallback? back,
  List<Widget> actions = const [],
  bool centered = false,
}) => AppBar(
  toolbarHeight: 52,
  leadingWidth: centered && MediaQuery.textScalerOf(c).scale(14) > 21 ? 84 : 48,
  titleSpacing: 0,
  centerTitle: centered,
  leading: centered
      ? TextButton(
          key: const ValueKey('nt-back'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: back,
          child: Text(
            c.l10n.cancel,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          ),
        )
      : IconButton(
          key: const ValueKey('nt-back'),
          onPressed: back,
          tooltip: c.l10n.back,
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
  title: Text(
    title,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: centered ? 15 : 17, fontWeight: FontWeight.w400),
  ),
  actions: actions,
);

class NovelTagRange extends StatelessWidget {
  const NovelTagRange({
    required this.value,
    this.onChanged,
    this.forFavorites = false,
    this.creating = false,
    super.key,
  });
  final bool forFavorites, creating;
  final BookmarkVisibility value;
  final ValueChanged<BookmarkVisibility>? onChanged;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox(
      key: forFavorites ? null : const ValueKey('nt-range'),
      width: double.infinity,
      height: MediaQuery.textScalerOf(context).scale(14) > 21 ? 64 : 48,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const SizedBox(width: 16),
            for (final v in BookmarkVisibility.values)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: MediaQuery.textScalerOf(context).scale(13) > 20 ? 12 : 0,
                ),
                child: Semantics(
                  selected: value == v,
                  child: TextButton(
                    key: ValueKey(
                      '${forFavorites ? 'nf' : 'nt'}-range-${v.name}',
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: AlignmentDirectional.centerStart,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onChanged == null ? null : () => onChanged!(v),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (v == BookmarkVisibility.private &&
                                (creating || forFavorites && v != value)) ...[
                              AppGlyphIcon(
                                AppGlyph.lockOutline,
                                size: 12,
                                color: c.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              novelTagRangeLabel(context, v),
                              style: TextStyle(
                                fontSize: 13,
                                color: value == v
                                    ? c.onSurface
                                    : c.onSurfaceVariant,
                                fontWeight: value == v
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 18,
                          height: 2,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: value == v
                                ? AppActionColors.of(context).onSoft
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class NovelTagBanner extends StatelessWidget {
  const NovelTagBanner({
    this.uncertain = false,
    this.onPending,
    this.demo = false,
    super.key,
  });
  final bool demo;
  final bool uncertain;
  final VoidCallback? onPending;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('nt-banner'),
      constraints: BoxConstraints(minHeight: uncertain ? 64 : 44),
      margin: EdgeInsets.symmetric(horizontal: uncertain ? 0 : 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: uncertain || CollectionStyle.dark(context)
            ? CollectionStyle.panel(context)
            : c.surface,
        borderRadius: BorderRadius.circular(uncertain ? 10 : 16),
        border: !uncertain && CollectionStyle.dark(context)
            ? Border.all(color: AppColors.commentDarkBorder)
            : null,
      ),
      foregroundDecoration: uncertain ? null : AppSurfaceShadow.card(context),
      child: Row(
        children: [
          if (uncertain)
            Icon(Icons.help_outline, size: 16, color: c.onSurfaceVariant)
          else
            AppGlyphIcon(
              AppGlyph.shieldCheck,
              size: 16,
              color: AppActionColors.of(context).onSoft,
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  uncertain
                      ? l.ntUncertain
                      : demo
                      ? l.tagDemoScope
                      : l.ntSync,
                  style: const TextStyle(fontSize: 10),
                ),
                if (!uncertain)
                  Text(
                    l.ntSeparate,
                    style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          if (onPending != null)
            TextButton(
              key: const ValueKey('nt-pending'),
              onPressed: onPending,
              child: Text(l.ntPending, style: const TextStyle(fontSize: 10)),
            ),
        ],
      ),
    );
  }
}

class NovelTagListRow extends StatelessWidget {
  const NovelTagListRow({
    required this.tag,
    required this.visibility,
    required this.onOpen,
    required this.onMenu,
    super.key,
  });
  final BookmarkTag tag;
  final BookmarkVisibility visibility;
  final VoidCallback onOpen, onMenu;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return InkWell(
      key: ValueKey('nt-tag-${tag.name}'),
      onTap: onOpen,
      onLongPress: onMenu,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppActionColors.of(context).soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.tag,
                  size: 17,
                  color: AppActionColors.of(context).onSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag.name,
                      style: const TextStyle(fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tag.count == null
                          ? novelTagRangeLabel(context, visibility)
                          : '${context.l10n.novelSeriesCount(tag.count.toString())} · ${novelTagRangeLabel(context, visibility)}',
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              AppGlyphIcon(
                AppGlyph.chevronRight,
                size: 13,
                color: c.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NovelTagActions extends StatelessWidget {
  final bool demo;
  final bool pending;
  const NovelTagActions({
    this.demo = false,
    this.pending = false,
    required this.tag,
    required this.visibility,
    super.key,
  });
  final BookmarkTag tag;
  final BookmarkVisibility visibility;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final active = demo && !pending;
    final c = Theme.of(context).colorScheme;
    Widget badge(bool danger) => Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: !active
            ? CollectionStyle.raised(context)
            : danger
            ? CollectionStyle.warningSurface(context)
            : AppActionColors.of(context).soft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: AppGlyphIcon(
        danger ? AppGlyph.trashOutline : AppGlyph.edit,
        size: 17,
        color: !active
            ? c.onSurface.withValues(alpha: .38)
            : danger
            ? CollectionStyle.warning(context)
            : AppActionColors.of(context).onSoft,
      ),
    );
    return NovelSheetShell(
      collection: true,
      compactTitle: true,
      key: const ValueKey('nt-actions'),
      height: 316,
      title: tag.name,
      subtitle: tag.count == null
          ? novelTagRangeLabel(context, visibility)
          : '${l.novelSeriesCount(tag.count.toString())} · ${novelTagRangeLabel(context, visibility)}',
      body: Column(
        children: [
          Material(
            color: CollectionStyle.panel(context),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  minTileHeight: 52,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  horizontalTitleGap: 10,
                  key: const ValueKey('nt-rename'),
                  enabled: demo && !pending,
                  onTap: demo && !pending
                      ? () => Navigator.pop(context, TagOperation.rename)
                      : null,
                  leading: badge(false),
                  title: Text(
                    l.tagsRename,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                ListTile(
                  minTileHeight: 52,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  horizontalTitleGap: 10,
                  key: const ValueKey('nt-delete'),
                  enabled: demo && !pending,
                  onTap: demo && !pending
                      ? () => Navigator.pop(context, TagOperation.delete)
                      : null,
                  leading: badge(true),
                  title: Text(
                    l.tagsDelete,
                    style: TextStyle(
                      fontSize: 13,
                      color: active ? CollectionStyle.warning(context) : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              !demo
                  ? l.ntUnavailable
                  : pending
                  ? l.tagDemoUnknown
                  : l.tagDemoScope,
              style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
            ),
          ),
        ],
      ),
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: CollectionStyle.button(context, secondary: true, size: 12),
          key: const ValueKey('nt-menu-close'),
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ),
    );
  }
}

class NovelTagConfirm extends StatelessWidget {
  const NovelTagConfirm({
    required this.tag,
    required this.count,
    this.existingCount,
    this.remaining = 0,
    this.existing = false,
    this.fullNames = const [],
    super.key,
  });
  final String tag;
  final int count;
  final int? existingCount;
  final int remaining;
  final bool existing;
  final List<String> fullNames;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n,
        c = Theme.of(context).colorScheme,
        full = fullNames.isNotEmpty,
        large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget action(bool yes) => SizedBox(
      height: large ? 64 : 48,
      width: double.infinity,
      child: FilledButton(
        key: ValueKey(yes ? 'nt-confirm' : 'nt-confirm-cancel'),
        onPressed: () => Navigator.pop(context, yes),
        style: CollectionStyle.button(context, secondary: !yes, size: 12),
        child: Text(
          yes
              ? (full
                    ? l.ntExcludeFull
                    : existing
                    ? l.tagsJoinExisting
                    : l.ntConfirmAdd)
              : full
              ? l.back
              : l.cancel,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 35),
      child: AppFrostedModalSurface(
        elevatedFrost: true,
        child: SizedBox(
          key: ValueKey(full ? 'nt-limit-dialog' : 'nt-confirm-dialog'),
          width: 320,
          height: large
              ? math.min(560, MediaQuery.sizeOf(context).height - 80)
              : full
              ? 310
              : 282,
          child: Padding(
            padding: const EdgeInsets.all(20),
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
                            color: full
                                ? CollectionStyle.warningSurface(context)
                                : AppActionColors.of(context).soft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            full ? Icons.priority_high : Icons.sell_outlined,
                            size: 24,
                            color: full
                                ? CollectionStyle.warning(context)
                                : AppActionColors.of(context).onSoft,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          full
                              ? l.ntFullTitle
                              : existing
                              ? l.ntConfirmExisting
                              : l.ntConfirmNew,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          full
                              ? l.ntFullBody(count.toString())
                              : l.ntConfirmBody(count.toString(), tag),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.5,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: full
                                ? CollectionStyle.warningSurface(context)
                                : AppActionColors.of(context).soft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                full ? Icons.sell_outlined : Icons.tag,
                                size: 16,
                                color: full
                                    ? CollectionStyle.warning(context)
                                    : AppActionColors.of(context).onSoft,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  full ? fullNames.join('、') : tag,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (full)
                                Text(
                                  '10/10',
                                  style: TextStyle(
                                    color: CollectionStyle.warning(context),
                                    fontSize: 9,
                                  ),
                                )
                              else if (existingCount != null)
                                Text(
                                  l.novelSeriesCount(existingCount.toString()),
                                  style: TextStyle(
                                    color: c.onSurfaceVariant,
                                    fontSize: 9,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (full && remaining > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            l.ntAfterExclude(remaining),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9,
                              height: 1.4,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (large) ...[
                  action(false),
                  const SizedBox(height: 10),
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

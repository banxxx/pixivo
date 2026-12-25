import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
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
  leadingWidth: 48,
  titleSpacing: 0,
  centerTitle: centered,
  leading: IconButton(
    key: const ValueKey('nt-back'),
    onPressed: back,
    tooltip: c.l10n.back,
    icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
  ),
  title: Text(
    title,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
  ),
  actions: actions,
);

class NovelTagRange extends StatelessWidget {
  const NovelTagRange({required this.value, this.onChanged, super.key});
  final BookmarkVisibility value;
  final ValueChanged<BookmarkVisibility>? onChanged;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox(
      key: const ValueKey('nt-range'),
      width: double.infinity,
      height: MediaQuery.textScalerOf(context).scale(14) > 21 ? 64 : 44,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const SizedBox(width: 16),
            for (final v in BookmarkVisibility.values)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: TextButton(
                  key: ValueKey('nt-range-${v.name}'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 44),
                  ),
                  onPressed: onChanged == null ? null : () => onChanged!(v),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        novelTagRangeLabel(context, v),
                        style: TextStyle(
                          fontSize: 13,
                          color: value == v ? c.onSurface : c.onSurfaceVariant,
                          fontWeight: value == v
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 18,
                        height: 2,
                        color: value == v ? c.primary : Colors.transparent,
                      ),
                    ],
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
      constraints: BoxConstraints(minHeight: uncertain ? 64 : 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          AppGlyphIcon(
            uncertain ? AppGlyph.info : AppGlyph.shieldCheck,
            size: 18,
            color: c.primary,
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
                  style: const TextStyle(fontSize: 11),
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
                  color: c.primaryContainer.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.tag, size: 20, color: c.primary),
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
                          : context.l10n.tagsRowCount(
                              tag.count!,
                              novelTagRangeLabel(context, visibility),
                            ),
                      style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 16),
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
    return NovelSheetShell(
      key: const ValueKey('nt-actions'),
      height: 316,
      title: tag.name,
      subtitle: novelTagRangeLabel(context, visibility),
      body: Column(
        children: [
          ListTile(
            key: const ValueKey('nt-rename'),
            enabled: demo && !pending,
            onTap: demo && !pending
                ? () => Navigator.pop(context, TagOperation.rename)
                : null,
            leading: const AppGlyphIcon(AppGlyph.edit, size: 18),
            title: Text(l.tagsRename),
          ),
          ListTile(
            key: const ValueKey('nt-delete'),
            enabled: demo && !pending,
            onTap: demo && !pending
                ? () => Navigator.pop(context, TagOperation.delete)
                : null,
            leading: const AppGlyphIcon(AppGlyph.trash, size: 18),
            title: Text(l.tagsDelete),
          ),
          Text(
            !demo
                ? l.ntUnavailable
                : pending
                ? l.tagDemoUnknown
                : l.tagDemoScope,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
      footer: TextButton(
        key: const ValueKey('nt-menu-close'),
        onPressed: () => Navigator.pop(context),
        child: Text(l.cancel),
      ),
    );
  }
}

class NovelTagConfirm extends StatelessWidget {
  const NovelTagConfirm({
    required this.tag,
    required this.count,
    this.existing = false,
    this.fullNames = const [],
    super.key,
  });
  final String tag;
  final int count;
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
        style: FilledButton.styleFrom(
          backgroundColor: yes ? c.primary : c.surfaceContainerLow,
          foregroundColor: yes ? c.onPrimary : c.onSurface,
        ).withoutPressOverlay(),
        child: Text(
          yes ? (full ? l.ntExcludeFull : l.ntConfirmAdd) : l.cancel,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 35),
      child: AppFrostedModalSurface(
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
                            color: full ? c.errorContainer : c.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            full ? Icons.priority_high : Icons.sell_outlined,
                            size: 24,
                            color: full ? c.error : c.primary,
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: full ? c.errorContainer : c.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            full ? fullNames.join('、') : tag,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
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

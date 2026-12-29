import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/demo_social.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/tag_providers.dart';

enum TagMenuAction { share, copy, visibility, open, reloadRules, report }

/// A pending menu or confirmation cannot survive a change of its owner.
class TagActionScopeGuard extends ConsumerWidget {
  const TagActionScopeGuard({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      final route = ModalRoute.of(context), navigator = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) {
          navigator.removeRoute(route!);
        }
      });
    }

    ref.listen(artworkAccountScopeProvider, (_, _) => close());
    ref.listen(contentControlsRepositoryProvider, (_, _) => close());
    ref.listen(tagActionsProvider, (_, _) => close());
    return child;
  }
}

class TagActionsSheet extends ConsumerWidget {
  const TagActionsSheet({required this.tag, super.key});
  final String tag;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final report = ref.watch(demoSocialOwnerProvider) != null;
    final controls = ref.watch(contentControlsProvider);
    final hidden = controls.value.rules.contains(
      HiddenContentRule(kind: HiddenContentKind.tag, value: tag),
    );
    void select(TagMenuAction action) => Navigator.pop(context, action);
    Widget row(
      String key,
      Widget icon,
      String title,
      String subtitle,
      TagMenuAction? action, {
      VoidCallback? onLongPress,
    }) => InkWell(
      key: ValueKey(key),
      onTap: action == null ? null : () => select(action),
      onLongPress: onLongPress,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(9),
              ),
              child: IconTheme(
                data: IconThemeData(
                  size: 18,
                  color: action == null
                      ? colors.outline
                      : colors.onSurfaceVariant,
                ),
                child: icon,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      fontWeight: FontWeight.w500,
                      color: action == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    const rowGap = SizedBox(height: 11.5);
    return TagActionScopeGuard(
      child: AppFrostedModalSurface(
        key: const ValueKey('tag-more-sheet'),
        sheet: true,
        elevatedFrost: true,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 12, bottom: .5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 11),
                row(
                  'tag-menu-share',
                  const AppGlyphIcon(AppGlyph.shareOutline),
                  l.tagShare,
                  l.tagShareHint,
                  TagMenuAction.share,
                  onLongPress: () => select(TagMenuAction.copy),
                ),
                rowGap,
                row(
                  'tag-menu-report',
                  const AppGlyphIcon(AppGlyph.flag),
                  l.tagReport,
                  report ? l.sampleReportHint : l.tagReportUnavailable,
                  report ? TagMenuAction.report : null,
                ),
                rowGap,
                row(
                  'tag-menu-visibility',
                  const AppGlyphIcon(AppGlyph.eyeOffOutline),
                  controls.restoreFailed
                      ? l.tagReloadRules
                      : hidden
                      ? l.tagUnhide
                      : l.tagHide,
                  controls.restoreFailed ? l.tagRulesFailed : l.tagHideHint,
                  controls.restoreFailed
                      ? TagMenuAction.reloadRules
                      : controls.isRestoring || controls.isSaving
                      ? null
                      : TagMenuAction.visibility,
                ),
                rowGap,
                row(
                  'tag-menu-open',
                  const AppGlyphIcon(AppGlyph.link),
                  l.tagOpen,
                  l.tagOpenHint,
                  TagMenuAction.open,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

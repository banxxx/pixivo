import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_surface_shadow.dart';
import '../application/download_manager.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
import 'download_labels.dart';

enum DownloadTab { active, completed, failed }

DownloadTab downloadTabFor(DownloadJob job) {
  if (job.isCompleted) return DownloadTab.completed;
  if (job.hasActivePages || job.isPaused) return DownloadTab.active;
  return DownloadTab.failed;
}

TextStyle downloadText(
  BuildContext context,
  double size, {
  bool secondary = false,
  FontWeight weight = FontWeight.w400,
  Color? color,
}) => Theme.of(context).textTheme.bodySmall!.copyWith(
  fontSize: size,
  height: 1.4,
  fontWeight: weight,
  color:
      color ??
      (secondary
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : Theme.of(context).colorScheme.onSurface),
);

class DownloadTextAction extends StatelessWidget {
  const DownloadTextAction({
    required this.label,
    required this.onPressed,
    this.danger = false,
    this.icon,
    this.semanticLabel,
    this.muted = false,
    this.alignEnd = false,
    this.size = 11,
    this.alignTop = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool danger, muted, alignEnd, alignTop;
  final Widget? icon;
  final String? semanticLabel;
  final double size;
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: EdgeInsets.fromLTRB(
        alignEnd ? 0 : 2,
        alignTop ? 5 : 0,
        alignEnd ? 0 : 2,
        0,
      ),
      alignment: alignTop
          ? Alignment.topRight
          : alignEnd
          ? Alignment.centerRight
          : Alignment.center,
      textStyle: downloadText(context, size),
      foregroundColor: danger
          ? DownloadStyle.warning(context)
          : muted
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : AppActionColors.of(context).onSoft,
    ).withoutPressOverlay(),
    onPressed: onPressed,
    child: icon == null
        ? Text(
            label,
            semanticsLabel: semanticLabel,
            textAlign: TextAlign.center,
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon!,
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  semanticsLabel: semanticLabel,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
  );
}

class DownloadStorageCard extends StatelessWidget {
  const DownloadStorageCard({
    required this.state,
    required this.onCleanup,
    super.key,
  });
  final DownloadState state;
  final VoidCallback? onCleanup;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, actions = AppActionColors.of(context);
    final available = state.usageKnown ? state.usage.availableBytes : null;
    final share = state.usageKnown
        ? downloadStorageShare(state.usage.usedBytes, available)
        : null;
    final usedLabel = s.downloadsPageChildren(
      state.usageKnown ? downloadBytes(state.usage.usedBytes) : '—',
    );
    final availableLabel = available == null
        ? s.downloadsPageChildren2
        : s.downloadsPageChildren3(downloadBytes(available));
    return Padding(
      key: const ValueKey('downloads-storage-wrap'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: AppSurface.frosted(
        cornerRadius: 16,
        child: ConstrainedBox(
          key: const ValueKey('downloads-storage-card'),
          constraints: const BoxConstraints(minHeight: 66),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: actions.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: DownloadSymbolIcon(
                      DownloadSymbol.drive,
                      color: actions.onSoft,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Stack(
                    alignment: Alignment.topRight,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 52),
                              child: Text(
                                s.downloadManageStorage,
                                style: downloadText(context, 12),
                              ),
                            ),
                            const SizedBox(height: 5),
                            ExcludeSemantics(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: ColoredBox(
                                  color: DownloadStyle.track(context),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: share ?? 0,
                                      child: ColoredBox(
                                        key: const ValueKey(
                                          'downloads-storage-used',
                                        ),
                                        color: actions.fill,
                                        child: const SizedBox(height: 4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  usedLabel,
                                  style: downloadText(
                                    context,
                                    9,
                                    secondary: true,
                                  ),
                                ),
                                Text(
                                  availableLabel,
                                  style: downloadText(
                                    context,
                                    9,
                                    secondary: true,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      DownloadTextAction(
                        label: s.downloadsPageChild4,
                        size: 10,
                        alignEnd: true,
                        alignTop: true,
                        onPressed: onCleanup,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DownloadTabs extends StatelessWidget {
  const DownloadTabs({
    required this.selected,
    required this.jobs,
    required this.onChanged,
    super.key,
  });
  final DownloadTab selected;
  final List<DownloadJob> jobs;
  final ValueChanged<DownloadTab>? onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('downloads-tabs'),
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Row(
      children: [
        for (final tab in DownloadTab.values)
          Semantics(
            selected: selected == tab,
            child: TextButton(
              key: ValueKey('downloads-tab-${tab.name}'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: onChanged == null ? null : () => onChanged!(tab),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        switch (tab) {
                          DownloadTab.active =>
                            context.l10n.downloadLabelsDownloadStatusLabel3,
                          DownloadTab.completed => context.l10n.completed,
                          DownloadTab.failed =>
                            context.l10n.downloadsPageTabLabel,
                        },
                        style: downloadText(
                          context,
                          13,
                          secondary: selected != tab,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${jobs.where((j) => downloadTabFor(j) == tab).length}',
                        style: downloadText(
                          context,
                          9,
                          secondary: selected != tab,
                          color: selected == tab
                              ? AppActionColors.of(context).onSoft
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: 18,
                    height: 2,
                    color: selected == tab
                        ? AppActionColors.of(context).onSoft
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

class DownloadGroupLabel extends StatelessWidget {
  const DownloadGroupLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
    child: Text(label, style: downloadText(context, 10, secondary: true)),
  );
}

class DownloadSheetFrame extends StatelessWidget {
  const DownloadSheetFrame({
    required this.title,
    required this.children,
    this.onClose,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => ArtworkActionTheme(
    child: AppFrostedModalSurface(
      sheet: true,
      elevatedFrost: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          MediaQuery.paddingOf(context).bottom.clamp(16.0, double.infinity) +
              MediaQuery.viewInsetsOf(context).bottom,
        ),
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
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(title, style: downloadText(context, 24))),
                AppSheetCloseButton(
                  tooltip: context.l10n.close,
                  onPressed: onClose ?? () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class DownloadInsetPanel extends StatelessWidget {
  const DownloadInsetPanel({
    required this.child,
    this.showShadow = false,
    super.key,
  });
  final Widget child;
  final bool showShadow;
  @override
  Widget build(BuildContext context) {
    final panel = Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      color: DownloadStyle.panel(context),
      child: child,
    );
    if (!showShadow) return panel;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: AppSurfaceShadow.card(context),
      child: panel,
    );
  }
}

class DownloadEditActions extends StatelessWidget {
  const DownloadEditActions({
    required this.selectedCount,
    required this.onExport,
    required this.onDelete,
    super.key,
  });
  final int selectedCount;
  final VoidCallback? onExport, onDelete;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: downloadText(context, 11),
    );
    final buttons = [
      FilledButton.tonalIcon(
        key: const ValueKey('downloads-export-selected'),
        style: style.copyWith(
          backgroundColor: WidgetStatePropertyAll(
            colors.brightness == Brightness.light
                ? const Color(0xFFF6F7F9)
                : colors.surfaceContainerLow,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? colors.onSurface.withValues(alpha: .38)
                : colors.onSurface,
          ),
        ),
        onPressed: onExport,
        icon: const AppGlyphIcon(AppGlyph.imagePlus, size: 16),
        label: Text(context.l10n.downloadsPageTitle3),
      ),
      FilledButton(
        key: const ValueKey('downloads-delete-selected'),
        style: style.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? null : Colors.white,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? null
                : DownloadStyle.danger(context),
          ),
        ),
        onPressed: onDelete,
        child: Text(context.l10n.downloadsPageLabel('$selectedCount')),
      ),
    ];
    final large =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(11) > 15;
    return large
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [buttons[0], const SizedBox(height: 8), buttons[1]],
          )
        : Row(
            children: [
              Expanded(child: buttons[0]),
              const SizedBox(width: 10),
              Expanded(child: buttons[1]),
            ],
          );
  }
}

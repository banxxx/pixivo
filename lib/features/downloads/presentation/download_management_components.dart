import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/download_manager.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';

enum DownloadTab { active, completed, failed }

Color downloadDangerColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFFF4D4F)
    : Theme.of(context).colorScheme.error;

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
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool danger;
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      textStyle: downloadText(context, 11),
      foregroundColor: danger ? Theme.of(context).colorScheme.error : null,
    ).withoutPressOverlay(),
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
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
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final available = state.usageKnown ? state.usage.availableBytes : null;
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
                    color: colors.primary.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: AppGlyphIcon(
                      AppGlyph.database,
                      color: colors.primary,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.downloadManageStorage,
                        style: downloadText(context, 12),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            s.downloadsPageChildren(
                              state.usageKnown
                                  ? downloadBytes(state.usage.usedBytes)
                                  : '—',
                            ),
                            style: downloadText(context, 9, secondary: true),
                          ),
                          Text(
                            available == null
                                ? s.downloadsPageChildren2
                                : s.downloadsPageChildren3(
                                    downloadBytes(available),
                                  ),
                            style: downloadText(context, 9, secondary: true),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                DownloadTextAction(
                  label: s.downloadsPageChild4,
                  onPressed: onCleanup,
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
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        for (final tab in DownloadTab.values)
          Semantics(
            selected: selected == tab,
            child: TextButton(
              key: ValueKey('downloads-tab-${tab.name}'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 8),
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
                              ? Theme.of(context).colorScheme.primary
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

class DownloadGroupLabel extends StatelessWidget {
  const DownloadGroupLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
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
  Widget build(BuildContext context) => AppFrostedModalSurface(
    sheet: true,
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: downloadText(context, 24, weight: FontWeight.w600),
                ),
              ),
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
  );
}

class DownloadInsetPanel extends StatelessWidget {
  const DownloadInsetPanel({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    color: Theme.of(context).brightness == Brightness.light
        ? const Color(0xFFF6F7F9)
        : Theme.of(context).colorScheme.surfaceContainerLow,
    child: child,
  );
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
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? null
                : downloadDangerColor(context),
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

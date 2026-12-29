import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/images/image_source.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/image_source_controller.dart';
import '../application/image_probe_controller.dart';
import '../domain/image_source_probe.dart';
import 'image_source_editor_page.dart';

class NetworkSourceRow extends ConsumerWidget {
  const NetworkSourceRow({required this.source, super.key});
  final ImageSource source;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final state = ref.watch(imageSourceControllerProvider);
    final probe = ref.watch(imageProbeControllerProvider);
    final selected = state.ready && state.selection.selectedId == source.id;
    final preferred = state.ready && state.selection.preferredId == source.id;
    final actual = state.result?.actualId == source.id;
    final failed =
        state.result?.attempted.contains(source.id) == true && !actual;
    final custom = source.kind == ImageSourceKind.custom;
    final enabled = state.ready && !state.busy && source.selectable;
    final result = probe.result(source.id);
    final checked = switch (result.status) {
      ImageProbeStatus.untested => s.networkUntested,
      ImageProbeStatus.checking => s.networkChecking,
      ImageProbeStatus.available =>
        result.elapsed == null
            ? s.networkAvailableWithoutTime
            : s.networkAvailable(result.elapsed!.inMilliseconds),
      ImageProbeStatus.timeout => s.networkTimedOut,
      ImageProbeStatus.failed => s.networkUnavailable,
      ImageProbeStatus.incomplete => s.networkIncomplete,
    };
    final fixed = !state.selection.automatic && selected;
    final status = [
      if (!state.selection.automatic && selected)
        s.networkFixedSource
      else if (preferred)
        s.networkPreferred,
      if (actual)
        s.networkActual
      else if (failed)
        state.result!.failures[source.id] == AppFailureKind.timeout
            ? s.networkTimedOut
            : s.networkRouteTemporarilyUnavailable
      else if (custom)
        source.selectable
            ? (source.allowBackup
                  ? s.networkBackupAllowed
                  : s.networkBackupExcluded)
            : s.networkSourceNeedsTest,
      if (!custom && !failed)
        probe.stale
            ? s.networkPreviousStale
            : fixed &&
                  result.status == ImageProbeStatus.available &&
                  result.elapsed != null
            ? '${result.elapsed!.inMilliseconds} ms'
            : checked,
    ].join(' · ');
    void select() =>
        ref.read(imageSourceControllerProvider.notifier).select(source.id);
    return Padding(
      key: ValueKey('network-source-${source.id}'),
      padding: EdgeInsets.fromLTRB(
        20,
        custom ? 10.5 : 8,
        20,
        custom ? 10.5 : 8,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: enabled ? select : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.label,
                    style: const TextStyle(fontSize: 15, height: 22 / 15),
                  ),
                  SizedBox(height: custom ? 3 : 4),
                  if (custom) ...[
                    Text(
                      source.mapping.origin!.host,
                      style: TextStyle(
                        fontSize: 11,
                        height: 17 / 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      height: 18 / 12,
                      color: selected
                          ? AppActionColors.of(context).onSoft
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (custom) const SizedBox(width: 6),
          if (custom)
            Tooltip(
              message: s.networkEditSource,
              child: Transform.translate(
                offset: const Offset(2, 0),
                child: TextButton(
                  onPressed: state.ready && !state.busy
                      ? () =>
                            openImageSourceEditor(context, sourceId: source.id)
                      : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    s.networkEditSource,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(width: custom ? 6 : 8),
          Semantics(
            checked: selected,
            inMutuallyExclusiveGroup: true,
            label: source.label,
            child: Transform.translate(
              offset: const Offset(2, 0),
              child: IconButton(
                key: ValueKey('select-source-${source.id}'),
                onPressed: enabled ? select : null,
                tooltip: s.networkChooseSource(source.label),
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                padding: EdgeInsets.zero,
                icon: selected
                    ? AppGlyphIcon(
                        AppGlyph.circleCheck,
                        size: 22,
                        color: AppActionColors.of(context).onSoft,
                      )
                    : AppGlyphIcon(
                        AppGlyph.radioEmpty,
                        size: 22,
                        color: colors.outline,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NetworkRouteStatus extends ConsumerWidget {
  const NetworkRouteStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final state = ref.watch(imageSourceControllerProvider);
    final controller = ref.read(imageSourceControllerProvider.notifier);
    final registry = ref.watch(imageSourceRegistryProvider);
    final result = state.result;
    if (state.readFailed || state.writeFailed) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              state.readFailed
                  ? s.networkSourceRestoreFailed
                  : s.appearancePreferenceSaveFailed,
            ),
            TextButton(
              onPressed: state.busy
                  ? null
                  : state.readFailed
                  ? () => ref.invalidate(imageSourceControllerProvider)
                  : controller.retrySave,
              child: Text(s.retry),
            ),
          ],
        ),
      );
    }
    if (!state.ready || state.busy) return const LinearProgressIndicator();
    if (registry.source(state.selection.selectedId)?.selectable != true ||
        result?.failed == true) {
      return Padding(
        key: const ValueKey('network-route-error'),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.networkNoSource,
              style: TextStyle(
                fontSize: 15,
                height: 23 / 15,
                color: colors.brightness == Brightness.light
                    ? const Color(0xFFFF4D4F)
                    : colors.error,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.networkNoSourceNote,
              style: TextStyle(
                fontSize: 12,
                height: 18 / 12,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              key: const ValueKey('network-reload-images'),
              onPressed: controller.reloadImages,
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                textStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontSize: 13,
                  height: 19 / 13,
                  fontWeight: FontWeight.w400,
                ),
                backgroundColor: colors.brightness == Brightness.light
                    ? const Color(0xFFF5F6F8)
                    : colors.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(s.networkReloadImages),
            ),
          ],
        ),
      );
    }
    if (result?.actualId != null &&
        result!.actualId != state.selection.preferredId &&
        state.selection.automatic) {
      final actual =
          registry.source(result.actualId!)?.label ?? s.networkUnknownSource;
      final preferred =
          registry.source(state.selection.preferredId)?.label ??
          s.networkUnknownSource;
      return Padding(
        key: const ValueKey('network-route-switched'),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlyphIcon(
              AppGlyph.infoOutline,
              size: 18,
              color: AppActionColors.of(context).onSoft,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.networkSourceSwitched(actual, preferred),
                style: TextStyle(
                  fontSize: 12,
                  height: 18 / 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

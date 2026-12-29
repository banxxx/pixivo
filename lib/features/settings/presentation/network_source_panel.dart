import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../core/images/image_source.dart';
import '../application/image_source_controller.dart';
import 'network_source_rows.dart';
import 'image_source_editor_page.dart';
import '../application/image_probe_controller.dart';
import '../domain/image_source_probe.dart';
import 'privacy_settings_components.dart';
import 'settings_row.dart';

class NetworkSourcePanel extends ConsumerWidget {
  const NetworkSourcePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final state = ref.watch(imageProbeControllerProvider);
    final controller = ref.read(imageProbeControllerProvider.notifier);
    final routing = ref.watch(imageSourceControllerProvider);
    final sources = ref.watch(imageSourceRegistryProvider);
    final sourceController = ref.read(imageSourceControllerProvider.notifier);
    final customs = sources.sources
        .where((v) => v.kind == ImageSourceKind.custom)
        .toList();
    final configured = state.catalog.sources.isNotEmpty;
    final stale = state.stale;
    final age = state.completedAt == null
        ? 0
        : ref
              .watch(imageProbeClockProvider)()
              .difference(state.completedAt!)
              .inMinutes
              .clamp(0, 9999);
    final interrupted =
        !state.running &&
        state.completedAt == null &&
        state.results.values.any(
          (r) => r.status == ImageProbeStatus.incomplete,
        );
    final colors = Theme.of(context).colorScheme;
    final accent = AppActionColors.of(context).onSoft;
    final muted = TextStyle(
      fontSize: 12,
      height: 18 / 12,
      color: colors.onSurfaceVariant,
    );
    final summary = !configured
        ? s.networkUnconfigured
        : state.running
        ? s.networkProbeProgress(state.completed, state.catalog.sources.length)
        : state.network.offline
        ? (state.completedAt == null ? s.networkOffline : s.networkOfflineStale)
        : stale
        ? s.networkProbeStale
        : state.completedAt != null
        ? age == 0
              ? s.networkProbeFinished(
                  state.available,
                  state.catalog.sources.length,
                )
              : s.networkProbeRecent(
                  age,
                  state.available,
                  state.catalog.sources.length,
                )
        : interrupted
        ? s.networkProbeInterrupted
        : state.network.connection == ProbeConnection.cellular
        ? s.networkCellularManual
        : s.networkManual;
    final note = ref.watch(demoInteractionsProvider)
        ? s.demoMirrorNote
        : !configured
        ? s.networkOfficialOnly
        : state.running
        ? s.networkProbeAdjust
        : state.network.offline
        ? state.completedAt == null
              ? s.networkReconnect
              : s.networkPreviousCheck(age)
        : state.network.automatic
        ? s.networkProbeAuto
        : s.networkProbeTraffic;
    return PrivacySettingsGroup(
      key: const ValueKey('network-source-group'),
      title: s.networkSettingsPageTitle2,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  s.networkBuiltIns,
                  style: muted.copyWith(fontSize: 13, height: 19 / 13),
                ),
              ),
              TextButton(
                key: const ValueKey('network-probe-action'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(88, 48),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: state.running
                    ? controller.cancel
                    : configured &&
                          !state.network.offline &&
                          ref.watch(imageProbeTransportProvider) != null
                    ? controller.start
                    : null,
                child: Text(
                  state.running
                      ? s.networkProbeCancel
                      : state.completedAt == null
                      ? s.networkProbeNow
                      : s.networkProbeAgain,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          key: const ValueKey('network-probe-summary'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  summary,
                  style: muted.copyWith(
                    color:
                        !state.running &&
                            state.completedAt != null &&
                            !stale &&
                            !state.network.offline &&
                            state.available == 0
                        ? colors.brightness == Brightness.light
                              ? const Color(0xFFFF4D4F)
                              : colors.error
                        : state.running ||
                              state.completedAt != null &&
                                  !stale &&
                                  !state.network.offline
                        ? accent
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(note, style: muted),
            ],
          ),
        ),
        for (final source in sources.sources.where(
          (v) => v.kind == ImageSourceKind.official,
        ))
          NetworkSourceRow(source: source),
        for (final source in state.catalog.sources)
          if (sources.source(source.id) case final ImageSource registered)
            NetworkSourceRow(source: registered)
          else
            Padding(
              key: ValueKey('network-source-${source.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          source.label,
                          style: const TextStyle(fontSize: 15, height: 22 / 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stale &&
                                  state.result(source.id).status !=
                                      ImageProbeStatus.untested
                              ? s.networkPreviousStale
                              : switch (state.result(source.id).status) {
                                  ImageProbeStatus.untested =>
                                    s.networkUntested,
                                  ImageProbeStatus.checking =>
                                    s.networkChecking,
                                  ImageProbeStatus.available =>
                                    state.result(source.id).elapsed == null
                                        ? s.networkAvailableWithoutTime
                                        : s.networkAvailable(
                                            state
                                                .result(source.id)
                                                .elapsed!
                                                .inMilliseconds,
                                          ),
                                  ImageProbeStatus.timeout => s.networkTimedOut,
                                  ImageProbeStatus.failed =>
                                    s.networkUnavailable,
                                  ImageProbeStatus.incomplete =>
                                    s.networkIncomplete,
                                },
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: s.networkSelectionPending,
                    triggerMode: TooltipTriggerMode.longPress,
                    child: SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: AppGlyphIcon(
                          AppGlyph.radioEmpty,
                          size: 22,
                          color: colors.outline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10.5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  s.networkCustom,
                  style: muted.copyWith(fontSize: 13, height: 19 / 13),
                ),
              ),
              Text('${customs.length} / 5', style: muted),
            ],
          ),
        ),
        for (final source in customs) NetworkSourceRow(source: source),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: PrivacySettingsRow(
            title: customs.length >= 5
                ? s.networkCustomFull
                : s.networkAddCustom,
            subtitle: customs.length >= 5
                ? s.networkCustomFullNote
                : ref.watch(demoInteractionsProvider)
                ? s.demoCustomMirror
                : s.mirrorAddHint,
            glyph: customs.length >= 5 ? AppGlyph.listCheck : AppGlyph.plus,
            tone: AppIconTone.sky,
            chevron: customs.length < 5,
            paused: customs.length >= 5 || !routing.ready || routing.busy,
            onTap: customs.length >= 5 || !routing.ready || routing.busy
                ? null
                : () => openImageSourceEditor(context),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: PrivacySettingsRow(
            title: s.networkFallback,
            subtitle: routing.selection.automatic
                ? s.networkFallbackEnabled
                : s.networkFallbackFixed,
            glyph: AppGlyph.repeat,
            tone: AppIconTone.sage,
            value: routing.selection.automatic,
            paused: !routing.ready || routing.busy,
            onChanged: routing.ready && !routing.busy
                ? sourceController.setAutomatic
                : null,
          ),
        ),
        const NetworkRouteStatus(),
      ],
    );
  }
}

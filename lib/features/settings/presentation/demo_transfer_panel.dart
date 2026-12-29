import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/images/image_source.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../application/demo_image_transfer.dart';
import '../application/image_source_controller.dart';
import 'privacy_settings_components.dart';

class DemoTransferPanel extends ConsumerWidget {
  const DemoTransferPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final routing = ref.watch(imageSourceControllerProvider);
    final phase = ref.watch(demoImageTransferProvider);
    final demo = ref.read(demoImageTransferProvider.notifier);
    final enabled = routing.ready && !routing.busy;
    final running = phase == DemoDownloadPhase.downloading;
    final failed = phase == DemoDownloadPhase.failed;
    final selection = routing.selection.selectedId;
    final label = routing.registry.source(selection)?.label;
    final colors = Theme.of(context).colorScheme;
    return PrivacySettingsGroup(
      title: s.demoTransferTitle,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.demoChannel,
                style: const TextStyle(fontSize: 15, height: 22 / 15),
              ),
              const SizedBox(height: 6),
              AppSegmentedControl<String>(
                compact: true,
                outlinedSelection: true,
                value: selection,
                options: {
                  for (final source in routing.registry.sources)
                    if (source.kind == ImageSourceKind.builtIn ||
                        source.id == selection)
                      source.id: source.kind == ImageSourceKind.custom
                          ? s.networkCustom
                          : source.label,
                },
                onChanged: enabled
                    ? ref.read(imageSourceControllerProvider.notifier).select
                    : null,
              ),
              const SizedBox(height: 6),
              Semantics(
                liveRegion: true,
                child: Text(
                  switch (phase) {
                    DemoDownloadPhase.idle => s.demoTransferNote,
                    DemoDownloadPhase.downloading =>
                      '$label · ${s.demoTransferring}',
                    DemoDownloadPhase.failed =>
                      '$label · ${s.demoTransferFailed}',
                    DemoDownloadPhase.complete =>
                      '$label · ${s.demoTransferComplete}',
                  },
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: failed ? colors.error : colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (running)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                children: [
                  TextButton(
                    key: const ValueKey('demo-route-failure'),
                    onPressed: enabled && !running
                        ? demo.simulateFailure
                        : null,
                    child: Text(s.demoSimulateFailure),
                  ),
                  FilledButton(
                    key: const ValueKey('demo-download'),
                    onPressed: !enabled || label == null
                        ? null
                        : running
                        ? demo.cancel
                        : demo.download,
                    child: Text(
                      running
                          ? s.cancel
                          : failed
                          ? s.retry
                          : s.demoDownload,
                    ),
                  ),
                ],
              ),
              if (routing.result?.failed == true ||
                  routing.result?.actualId != null)
                Text(
                  routing.result!.failed
                      ? s.demoFixedUnavailable
                      : '${s.networkSettingsPageTitle2} · ${routing.registry.source(routing.result!.actualId!)?.label}',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppActionColors.of(context).onSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

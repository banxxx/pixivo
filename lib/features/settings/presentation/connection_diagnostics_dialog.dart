import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../core/network/pixiv_hosts.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/service_probe_providers.dart';
import '../domain/service_probe.dart';
import 'system_dialog_components.dart';

Future<void> showConnectionDiagnostics(BuildContext context) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => const ConnectionDiagnosticsDialog(),
    );

class ConnectionDiagnosticsDialog extends ConsumerWidget {
  const ConnectionDiagnosticsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.l10n;
    final theme = Theme.of(context);
    final mode = ref.watch(serviceProbeProvider)?.mode;
    final canCheck = mode != null && mode != PixivConnectionMode.invalidProxy;
    final checks = {
      if (canCheck)
        for (final service in PixivService.values)
          service: ref.watch(serviceCheckProvider(service)),
    };
    final checking = checks.values.any((result) => result.isLoading);
    return AlertDialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 360),
      contentPadding: EdgeInsets.zero,
      content: AppFrostedModalSurface(
        elevatedFrost: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SystemDialogTitle(strings.connectionDiagnosticsTitle),
              const SizedBox(height: 16),
              Text(switch (mode) {
                PixivConnectionMode.standard =>
                  strings.connectionDiagnosticsStandard,
                PixivConnectionMode.emulatorProxy =>
                  strings.connectionDiagnosticsUsingProxy,
                PixivConnectionMode.invalidProxy =>
                  strings.connectionDiagnosticsInvalidProxy,
                null => strings.networkIncomplete,
              }),
              if (canCheck) ...[
                const SizedBox(height: 6),
                Text(
                  strings.connectionDiagnosticsDescription,
                  style: theme.textTheme.bodySmall,
                ),
                for (final entry in checks.entries) ...[
                  const SizedBox(height: 14),
                  Text(switch (entry.key) {
                    PixivService.oauth => strings.connectionDiagnosticsOAuth,
                    PixivService.api => strings.connectionDiagnosticsApi,
                    PixivService.images => strings.connectionDiagnosticsImages,
                  }, style: theme.textTheme.titleSmall),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      entry.value.isLoading
                          ? strings.networkChecking
                          : _statusLabel(strings, entry.value.asData?.value),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: entry.value.isLoading
                            ? theme.colorScheme.onSurfaceVariant
                            : entry.value.asData?.value.status ==
                                  ServiceProbeStatus.responded
                            ? AppActionColors.of(context).onSoft
                            : theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (canCheck)
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor:
                              theme.colorScheme.surfaceContainerLow,
                          minimumSize: const Size(96, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: checking
                            ? null
                            : () => ref.invalidate(serviceCheckProvider),
                        child: Text(strings.connectionDiagnosticsRetry),
                      ),
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: AppActionColors.of(context).fill,
                        foregroundColor: AppActionColors.of(context).onFill,
                        minimumSize: const Size(96, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Text(strings.close),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations strings, ServiceProbeResult? result) {
    final status = result?.httpStatus;
    final elapsed = result?.elapsed;
    return switch (result?.status) {
      ServiceProbeStatus.responded when status != null && elapsed != null =>
        strings.connectionDiagnosticsResponded(status, elapsed.inMilliseconds),
      ServiceProbeStatus.serverUnavailable when status != null =>
        strings.connectionDiagnosticsServerUnavailable(status),
      ServiceProbeStatus.proxyAuthentication =>
        strings.connectionDiagnosticsProxyAuthentication,
      ServiceProbeStatus.timeout => strings.connectionDiagnosticsTimeout,
      ServiceProbeStatus.networkFailure =>
        strings.connectionDiagnosticsNetworkFailure,
      ServiceProbeStatus.certificateFailure =>
        strings.connectionDiagnosticsCertificateFailure,
      _ => strings.networkIncomplete,
    };
  }
}

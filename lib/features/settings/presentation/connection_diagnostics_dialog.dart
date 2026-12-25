import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/network/pixiv_hosts.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/service_probe_providers.dart';
import '../domain/service_probe.dart';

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
      scrollable: true,
      title: Text(strings.connectionDiagnosticsTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        if (canCheck)
          TextButton(
            onPressed: checking
                ? null
                : () => ref.invalidate(serviceCheckProvider),
            child: Text(strings.connectionDiagnosticsRetry),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(strings.close),
        ),
      ],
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

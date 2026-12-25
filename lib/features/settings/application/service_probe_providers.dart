import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_hosts.dart';
import '../domain/service_probe.dart';

/// Only the online composition supplies a transport. No probes run at startup.
final serviceProbeProvider = Provider<ServiceProbe?>((_) => null);

final serviceCheckProvider = FutureProvider.autoDispose
    .family<ServiceProbeResult, PixivService>((ref, service) async {
      final probe = ref.watch(serviceProbeProvider);
      if (probe == null || probe.mode == PixivConnectionMode.invalidProxy) {
        return const ServiceProbeResult(ServiceProbeStatus.incomplete);
      }
      final cancellation = CancellationSignal();
      ref.onDispose(cancellation.cancel);
      return probe.check(service, cancellation);
    });

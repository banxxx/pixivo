import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_hosts.dart';

enum PixivService { oauth, api, images }

enum ServiceProbeStatus {
  responded,
  serverUnavailable,
  proxyAuthentication,
  timeout,
  networkFailure,
  certificateFailure,
  incomplete,
}

/// A response proves that the host replied, not that an account is usable.
final class ServiceProbeResult {
  const ServiceProbeResult(this.status, {this.httpStatus, this.elapsed});

  final ServiceProbeStatus status;
  final int? httpStatus;
  final Duration? elapsed;
}

abstract interface class ServiceProbe {
  PixivConnectionMode get mode;
  Future<ServiceProbeResult> check(
    PixivService service,
    CancellationSignal cancellation,
  );
}

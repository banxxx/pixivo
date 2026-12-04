import '../errors/app_failure.dart';
import 'pixiv_endpoint.dart';

/// An allowlist of diagnostic fields, with no URLs, headers or payloads.
final class ApiDiagnostic {
  const ApiDiagnostic({
    required this.endpoint,
    required this.attempt,
    required this.elapsed,
    this.statusCode,
    this.failureKind,
    this.cancelled = false,
  });

  final PixivEndpoint endpoint;
  final int attempt;
  final Duration elapsed;
  final int? statusCode;
  final AppFailureKind? failureKind;
  final bool cancelled;
}

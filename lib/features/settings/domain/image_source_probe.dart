import 'dart:async';

enum ProbeConnection { unknown, offline, wifi, cellular, wired }

/// Ephemeral connection generation; never a Wi-Fi name or personal identifier.
final class ProbeNetwork {
  const ProbeNetwork({
    this.connection = ProbeConnection.unknown,
    this.generation = 0,
    this.metered,
  });
  final ProbeConnection connection;
  final int generation;
  final bool? metered;
  bool get offline => connection == ProbeConnection.offline;
  bool get automatic =>
      metered == false &&
      (connection == ProbeConnection.wifi ||
          connection == ProbeConnection.wired);

  @override
  bool operator ==(Object other) =>
      other is ProbeNetwork &&
      connection == other.connection &&
      generation == other.generation &&
      metered == other.metered;
  @override
  int get hashCode => Object.hash(connection, generation, metered);
}

/// Only explicitly reviewed public image fixtures belong in this catalog.
/// It deliberately accepts no account, history, custom header or credentials.
final class BuiltInImageProbe {
  BuiltInImageProbe({
    required this.id,
    required this.label,
    required this.uri,
  }) {
    if (id.isEmpty || label.isEmpty || !isPublicProbeUri(uri)) {
      throw ArgumentError('A registered public HTTPS image is required.');
    }
  }
  final String id, label;
  final Uri uri;

  static bool isPublicProbeUri(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.contains('.') &&
      uri.port == 443 &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      uri.path.isNotEmpty &&
      uri.path != '/';
}

final class ImageProbeCatalog {
  ImageProbeCatalog({
    required this.revision,
    Iterable<BuiltInImageProbe> sources = const [],
  }) : sources = List.unmodifiable(sources) {
    if (this.sources.length > 3 ||
        this.sources.map((s) => s.id).toSet().length != this.sources.length ||
        this.sources.map((s) => s.uri).toSet().length != this.sources.length) {
      throw ArgumentError(
        'At most three unique built-in fixtures are allowed.',
      );
    }
  }
  final String revision;
  final List<BuiltInImageProbe> sources;
}

enum ImageProbeStatus {
  untested,
  checking,
  available,
  timeout,
  failed,
  incomplete,
}

final class ImageProbeResult {
  const ImageProbeResult(this.status, {this.elapsed});
  final ImageProbeStatus status;
  final Duration? elapsed;
}

final class ImageProbeCancellation {
  final _cancelled = Completer<void>();
  bool get isCancelled => _cancelled.isCompleted;
  Future<void> get whenCancelled => _cancelled.future;
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}

abstract interface class ImageProbeTransport {
  static const maximumBytes = 64 * 1024;
  static const timeout = Duration(seconds: 5);
  Future<ImageProbeResult> probe(
    BuiltInImageProbe source,
    ImageProbeCancellation cancellation,
  );
}

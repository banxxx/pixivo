import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/image_source_probe.dart';

final imageProbeCatalogProvider = Provider<ImageProbeCatalog>(
  (_) => ImageProbeCatalog(revision: 'unconfigured'),
);
final imageProbeTransportProvider = Provider<ImageProbeTransport?>((_) => null);
final imageProbeNetworkProvider = StreamProvider<ProbeNetwork>(
  (_) => Stream.value(const ProbeNetwork()),
);
final imageProbeClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);
final imageProbeControllerProvider =
    NotifierProvider<ImageProbeController, ImageProbeState>(
      ImageProbeController.new,
    );

final class ImageProbeState {
  ImageProbeState({
    required this.catalog,
    this.network = const ProbeNetwork(),
    Map<String, ImageProbeResult> results = const {},
    this.running = false,
    this.stale = false,
    this.completedAt,
  }) : results = Map.unmodifiable(results);
  final ImageProbeCatalog catalog;
  final ProbeNetwork network;
  final Map<String, ImageProbeResult> results;
  final bool running, stale;
  final DateTime? completedAt;
  ImageProbeResult result(String id) =>
      results[id] ?? const ImageProbeResult(ImageProbeStatus.untested);
  int get completed => results.values
      .where(
        (r) =>
            r.status != ImageProbeStatus.untested &&
            r.status != ImageProbeStatus.checking,
      )
      .length;
  int get available => results.values
      .where((r) => r.status == ImageProbeStatus.available)
      .length;
  bool freshAt(DateTime now) =>
      !stale &&
      completedAt != null &&
      !now.isBefore(completedAt!) &&
      now.difference(completedAt!) < const Duration(minutes: 5) &&
      results.length == catalog.sources.length &&
      results.values.every(
        (r) =>
            r.status != ImageProbeStatus.incomplete &&
            r.status != ImageProbeStatus.untested &&
            r.status != ImageProbeStatus.checking,
      );
}

/// No selection or fallback methods: detection can never change image routing.
class ImageProbeController extends Notifier<ImageProbeState> {
  bool _foreground = false;
  ImageProbeCancellation? _batch;
  Timer? _expiry;

  @override
  ImageProbeState build() {
    ref.onDispose(() {
      _batch?.cancel();
      _expiry?.cancel();
    });
    ref.listen(imageProbeNetworkProvider, (_, next) {
      final network = next.asData?.value ?? const ProbeNetwork();
      if (state.network == network) return;
      cancel();
      state = ImageProbeState(
        catalog: state.catalog,
        network: network,
        results: state.results,
        stale: state.results.isNotEmpty,
        completedAt: state.completedAt,
      );
      _maybeAutomatic();
    });
    ref.listen(imageProbeCatalogProvider, (_, next) {
      cancel();
      _expiry?.cancel();
      state = ImageProbeState(catalog: next, network: state.network);
      _maybeAutomatic();
    });
    return ImageProbeState(
      catalog: ref.read(imageProbeCatalogProvider),
      network:
          ref.read(imageProbeNetworkProvider).asData?.value ??
          const ProbeNetwork(),
    );
  }

  void setForeground(bool foreground) {
    if (!ref.mounted || foreground == _foreground) return;
    _foreground = foreground;
    if (foreground) {
      _maybeAutomatic();
    } else {
      cancel();
    }
  }

  void _maybeAutomatic() {
    if (_foreground &&
        state.network.automatic &&
        !state.freshAt(ref.read(imageProbeClockProvider)())) {
      unawaited(start(manual: false));
    }
  }

  void cancel() {
    _batch?.cancel();
    _batch = null;
    if (!ref.mounted || !state.running) return;
    state = ImageProbeState(
      catalog: state.catalog,
      network: state.network,
      results: {
        for (final e in state.results.entries)
          e.key: e.value.status == ImageProbeStatus.checking
              ? const ImageProbeResult(ImageProbeStatus.incomplete)
              : e.value,
      },
      stale: state.stale,
      completedAt: state.completedAt,
    );
  }

  Future<void> start({bool manual = true}) async {
    final transport = ref.read(imageProbeTransportProvider);
    if (!_foreground ||
        state.running ||
        state.network.offline ||
        state.catalog.sources.isEmpty ||
        transport == null ||
        (!manual &&
            (!state.network.automatic ||
                state.freshAt(ref.read(imageProbeClockProvider)())))) {
      return;
    }
    _expiry?.cancel();
    final batch = _batch = ImageProbeCancellation();
    final sources = state.catalog.sources;
    state = ImageProbeState(
      catalog: state.catalog,
      network: state.network,
      running: true,
      results: {
        for (final s in sources)
          s.id: const ImageProbeResult(ImageProbeStatus.checking),
      },
    );
    var next = 0;
    bool current() =>
        ref.mounted && identical(_batch, batch) && !batch.isCancelled;
    Future<void> worker() async {
      while (current() && next < sources.length) {
        final source = sources[next++];
        final cancellation = ImageProbeCancellation();
        final interrupted = batch.whenCancelled.then((_) {
          cancellation.cancel();
          return const ImageProbeResult(ImageProbeStatus.incomplete);
        });
        ImageProbeResult result;
        try {
          result =
              await Future.any([
                transport.probe(source, cancellation),
                interrupted,
              ]).timeout(
                ImageProbeTransport.timeout,
                onTimeout: () {
                  cancellation.cancel();
                  return const ImageProbeResult(ImageProbeStatus.timeout);
                },
              );
        } catch (_) {
          result = const ImageProbeResult(ImageProbeStatus.failed);
        } finally {
          cancellation.cancel();
        }
        if (!current()) return;
        state = ImageProbeState(
          catalog: state.catalog,
          network: state.network,
          running: true,
          results: {...state.results, source.id: result},
        );
      }
    }

    await Future.wait(
      List.generate(sources.length < 2 ? sources.length : 2, (_) => worker()),
    );
    if (!current()) return;
    _batch = null;
    batch.cancel();
    state = ImageProbeState(
      catalog: state.catalog,
      network: state.network,
      results: state.results,
      completedAt: ref.read(imageProbeClockProvider)(),
    );
    _expiry = Timer(const Duration(minutes: 5), () {
      if (!ref.mounted) return;
      state = ImageProbeState(
        catalog: state.catalog,
        network: state.network,
        results: state.results,
        stale: true,
        completedAt: state.completedAt,
      );
    });
  }
}

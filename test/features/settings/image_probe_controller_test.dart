import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';

import '../../support/network_fakes.dart';

void main() {
  const wifi = ProbeNetwork(
    connection: ProbeConnection.wifi,
    generation: 1,
    metered: false,
  );
  const cellular = ProbeNetwork(
    connection: ProbeConnection.cellular,
    generation: 2,
  );
  final now = DateTime.utc(2026, 12, 6);

  test('registry bounds slots, duplicates and public direct image syntax', () {
    for (final uri in [
      'http://a.invalid/image.png',
      'https://user@a.invalid/a.png',
      'https://a.invalid/',
      'https://a.invalid/a.png?key=synthetic',
      'https://a.invalid:444/a.png',
      'https://a.invalid/a.png#fragment',
    ]) {
      expect(
        () => BuiltInImageProbe(id: 'x', label: 'X', uri: Uri.parse(uri)),
        throwsArgumentError,
      );
    }
    final catalog = syntheticProbeCatalog();
    expect(
      () => ImageProbeCatalog(
        revision: 'x',
        sources: [...catalog.sources, catalog.sources.first],
      ),
      throwsArgumentError,
    );
    expect(
      () => ImageProbeCatalog(
        revision: 'x',
        sources: [catalog.sources.first, catalog.sources.first],
      ),
      throwsArgumentError,
    );
  });

  test('automatic detection requires explicitly nonmetered Wi-Fi or wired', () {
    for (final connection in ProbeConnection.values) {
      for (final metered in [true, false, null]) {
        expect(
          ProbeNetwork(connection: connection, metered: metered).automatic,
          metered == false &&
              [
                ProbeConnection.wifi,
                ProbeConnection.wired,
              ].contains(connection),
        );
      }
    }
  });

  testWidgets(
    'two workers, one batch, each source once, cancellation drops late replies',
    (tester) async {
      final f = NetworkFixture()..probes.immediate = false;
      await f.mount(tester);
      final controller = f.container.read(
        imageProbeControllerProvider.notifier,
      );
      expect(f.probes.requests, ['source-1', 'source-2']);
      await controller.start();
      expect(f.probes.requests, hasLength(2));
      f.probes.pending['source-1']!.complete(
        const ImageProbeResult(
          ImageProbeStatus.available,
          elapsed: Duration(milliseconds: 8),
        ),
      );
      await tester.pump();
      expect(f.probes.requests, ['source-1', 'source-2', 'source-3']);
      expect(f.probes.maximumActive, 2);
      controller.cancel();
      final cancelled = f.container.read(imageProbeControllerProvider);
      expect(cancelled.result('source-1').status, ImageProbeStatus.available);
      expect(cancelled.result('source-2').status, ImageProbeStatus.incomplete);
      f.probes.pending['source-2']!.complete(
        const ImageProbeResult(ImageProbeStatus.available),
      );
      f.probes.pending['source-3']!.complete(
        const ImageProbeResult(ImageProbeStatus.available),
      );
      await tester.pump();
      expect(
        f.container
            .read(imageProbeControllerProvider)
            .result('source-2')
            .status,
        ImageProbeStatus.incomplete,
      );
      expect(f.probes.cancellations.every((c) => c.isCancelled), isTrue);
    },
  );

  testWidgets(
    'fresh cache reused across entry, manual bypasses, expiry never busy loops',
    (tester) async {
      final f = NetworkFixture();
      await f.mount(tester);
      final controller = f.container.read(
        imageProbeControllerProvider.notifier,
      );
      expect(f.probes.requests, hasLength(3));
      controller.setForeground(false);
      controller.setForeground(true);
      await tester.pump();
      expect(f.probes.requests, hasLength(3));
      await controller.start();
      expect(f.probes.requests, hasLength(6));
      f.now = f.now.add(const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 5));
      expect(f.container.read(imageProbeControllerProvider).stale, isTrue);
      expect(f.probes.requests, hasLength(6));
      controller.setForeground(false);
      controller.setForeground(true);
      await tester.pump();
      expect(f.probes.requests, hasLength(9));
    },
  );

  testWidgets(
    'mobile and unknown metering are manual, offline preserves stale history',
    (tester) async {
      final f = NetworkFixture(network: cellular);
      await f.mount(tester);
      final controller = f.container.read(
        imageProbeControllerProvider.notifier,
      );
      expect(f.probes.requests, isEmpty);
      await controller.start();
      expect(f.container.read(imageProbeControllerProvider).available, 2);
      f.changeNetwork(
        const ProbeNetwork(connection: ProbeConnection.offline, generation: 3),
      );
      await tester.pump();
      await controller.start();
      expect(f.probes.requests, hasLength(3));
      expect(f.container.read(imageProbeControllerProvider).stale, isTrue);
      expect(f.container.read(imageProbeControllerProvider).available, 2);
      f.changeNetwork(
        const ProbeNetwork(connection: ProbeConnection.wifi, generation: 4),
      );
      await tester.pump();
      expect(f.probes.requests, hasLength(3));
      f.changeNetwork(
        const ProbeNetwork(
          connection: ProbeConnection.wifi,
          generation: 5,
          metered: false,
        ),
      );
      await tester.pump();
      expect(f.probes.requests, hasLength(6));
    },
  );

  testWidgets('background cancels even when client ignores cancellation', (
    tester,
  ) async {
    final f = NetworkFixture()..probes.immediate = false;
    await f.mount(tester);
    f.container
        .read(imageProbeControllerProvider.notifier)
        .setForeground(false);
    await tester.pump();
    expect(f.container.read(imageProbeControllerProvider).running, isFalse);
    expect(f.probes.cancellations.every((c) => c.isCancelled), isTrue);
    await tester.pump(const Duration(seconds: 10));
    expect(f.probes.requests, hasLength(2));
  });

  testWidgets(
    'five second deadline bounds an unresponsive transport per source',
    (tester) async {
      final f = NetworkFixture()..probes.immediate = false;
      await f.mount(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(f.probes.requests, hasLength(3));
      await tester.pump(const Duration(seconds: 5));
      final result = f.container.read(imageProbeControllerProvider);
      expect(result.running, isFalse);
      expect(result.completed, 3);
      expect(
        result.results.values.every(
          (r) => r.status == ImageProbeStatus.timeout,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'network generation and catalog change discard stale in-flight responses',
    (tester) async {
      final f = NetworkFixture()..probes.immediate = false;
      await f.mount(tester);
      final old = f.probes.pending.values.toList();
      f.changeNetwork(cellular);
      await tester.pump();
      for (final p in old) {
        p.complete(const ImageProbeResult(ImageProbeStatus.available));
      }
      await tester.pump();
      expect(f.container.read(imageProbeControllerProvider).available, 0);
      f.catalog = ImageProbeCatalog(revision: 'empty');
      f.container.invalidate(imageProbeCatalogProvider);
      await tester.pump();
      expect(
        f.container.read(imageProbeControllerProvider).catalog.sources,
        isEmpty,
      );
      expect(f.container.read(imageProbeControllerProvider).results, isEmpty);
    },
  );

  test('freshness rejects clock rollback, expired or incomplete results', () {
    final catalog = syntheticProbeCatalog();
    ImageProbeState state(ImageProbeStatus status) => ImageProbeState(
      catalog: catalog,
      network: wifi,
      completedAt: now,
      results: {
        for (final s in catalog.sources) s.id: ImageProbeResult(status),
      },
    );
    expect(state(ImageProbeStatus.available).freshAt(now), isTrue);
    expect(
      state(ImageProbeStatus.available)
          .freshAt(now.subtract(const Duration(seconds: 1))),
      isFalse,
    );
    expect(
      state(ImageProbeStatus.available)
          .freshAt(now.add(const Duration(minutes: 5))),
      isFalse,
    );
    expect(state(ImageProbeStatus.incomplete).freshAt(now), isFalse);
  });

  testWidgets('empty registry and unavailable transport cause zero requests', (
    tester,
  ) async {
    final f = NetworkFixture(configured: false);
    await f.mount(tester);
    await f.container.read(imageProbeControllerProvider.notifier).start();
    expect(f.probes.requests, isEmpty);
    expect(f.container.read(imageProbeControllerProvider).running, isFalse);
  });
}

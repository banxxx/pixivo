import '../../../core/images/image_request_config.dart';
import '../../../core/images/image_source.dart';
import '../domain/image_source_editor.dart';
import '../domain/image_source_probe.dart';
import '../domain/image_source_repository.dart';

/// These entries belong to the settings simulator, never the HTTP route plan.
final class DemoImageSources
    implements
        ImageSourceConfigurationRepository,
        ImageProbeTransport,
        CustomImageTestTransport {
  static final registry = ImageSourceRegistry(
    revision: 'demo-1',
    sources: [
      for (var i = 1; i <= 3; i++)
        ImageSource(
          id: 'sample$i',
          label: '内置镜像 $i',
          kind: ImageSourceKind.builtIn,
          mapping: BaseImageMapping('https://mirror$i.example.invalid'),
          revision: '1',
        ),
    ],
  );
  static final catalog = ImageProbeCatalog(
    revision: registry.revision,
    sources: [
      for (final source in registry.sources)
        BuiltInImageProbe(
          id: source.id,
          label: source.label,
          uri: source.mapping.origin!.resolve('/sample.png'),
        ),
    ],
  );
  static final fixtures = CustomImageFixtures(
    revision: 'demo',
    images: [
      for (final host in const ['i.pximg.net', 's.pximg.net'])
        for (final size in CustomImageFixtureKind.values)
          CustomImageFixture(
            uri: Uri.https(host, '/demo/${size.name}.png'),
            kind: size,
          ),
    ],
  );
  var _configuration = ImageSourceConfiguration(
    selection: const ImageSourceSelection(
      preferredId: 'sample1',
      automatic: true,
    ),
  );
  bool _timeout = true;
  @override
  Future<ImageSourceConfiguration> readConfiguration() async => _configuration;
  @override
  Future<ImageSourceSelection> read() async => _configuration.selection;
  @override
  Future<void> write(ImageSourceSelection selection) => commit(
    ImageSourceConfiguration(
      revision: _configuration.revision + 1,
      sources: _configuration.sources,
      selection: selection,
    ),
    expectedRevision: _configuration.revision,
  );
  @override
  Future<void> commit(
    ImageSourceConfiguration next, {
    required int expectedRevision,
  }) async {
    if (expectedRevision != _configuration.revision ||
        next.revision != expectedRevision + 1 ||
        next.sources.any((source) => source.requestId != null)) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    _configuration = next;
  }

  @override
  Future<ImageProbeResult> probe(
    BuiltInImageProbe source,
    ImageProbeCancellation cancellation,
  ) async {
    final ms = switch (source.id) {
      'sample1' => 180,
      'sample2' => 260,
      _ => 390,
    };
    await Future<void>.delayed(Duration(milliseconds: ms * 3));
    if (cancellation.isCancelled) {
      return const ImageProbeResult(ImageProbeStatus.incomplete);
    }
    if (source.id == 'sample3' && _timeout) {
      _timeout = false;
      return const ImageProbeResult(ImageProbeStatus.timeout);
    }
    return ImageProbeResult(
      ImageProbeStatus.available,
      elapsed: Duration(milliseconds: ms),
    );
  }

  @override
  Future<CustomImageTestResult> test(
    ImageSource source,
    CustomImageFixtures fixtures,
    ImageProbeCancellation cancellation, {
    ImageRequestConfig? request,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return CustomImageTestResult(
      cancellation.isCancelled
          ? CustomImageTestStatus.cancelled
          : request?.protected == true ||
                source.mapping.origin?.host.endsWith('.invalid') != true
          ? CustomImageTestStatus.unavailable
          : CustomImageTestStatus.passed,
    );
  }
}

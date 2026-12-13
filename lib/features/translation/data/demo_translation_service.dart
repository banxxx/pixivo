import '../../../core/network/cancellation_signal.dart';
import '../domain/translation_configuration.dart';

/// In-memory vendor settings. No credential, endpoint or transport is opened.
final class DemoTranslationService implements TranslationPreview {
  var _directory = TranslationDirectory();
  final _attempted = <(String, int, String)>{};
  @override
  Future<TranslationDirectory> read() async => _directory;
  @override
  Future<String?> credential(String reference) async => null;
  @override
  Future<TranslationDirectory> save(
    TranslationDirectory next, {
    required int expectedRevision,
    Map<String, String> credentials = const {},
  }) async {
    if (_directory.revision != expectedRevision ||
        credentials.isNotEmpty ||
        next.vendors.any((v) => !accepts(v))) {
      throw const TranslationException(TranslationFailure.conflict);
    }
    return _directory = TranslationDirectory(
      revision: expectedRevision + 1,
      vendors: next.vendors,
      active: next.active,
    );
  }

  static const _origin = 'https://translation.example.invalid';
  @override
  bool accepts(TranslationVendor v) =>
      v.baseUrl == _origin &&
      !v.requiresKey &&
      v.credentialRef == null &&
      v.name.trim().isNotEmpty &&
      v.name.length <= 80;
  List<TranslationModel> _models(TranslationProtocol protocol) => [
    for (final variant in const ['mini', 'pro'])
      TranslationModel('demo-${protocol.name}-$variant'),
  ];
  @override
  TranslationVendor template(
    String id,
    String name,
    TranslationProtocol protocol,
    int version,
  ) {
    final models = _models(protocol);
    return TranslationVendor(
      id: id,
      name: name,
      protocol: protocol,
      version: version,
      baseUrl: _origin,
      requiresKey: false,
      models: models,
      selectedModel: models.first.id,
    );
  }

  Future<void> _wait(
    TranslationVendor vendor,
    String? key,
    CancellationSignal signal,
  ) async {
    if (!accepts(vendor) || key != null) {
      throw const TranslationException(TranslationFailure.invalid);
    }
    await Future<void>.delayed(const Duration(milliseconds: 650));
    signal.throwIfCancelled();
  }

  @override
  Future<List<TranslationModel>> discover(
    TranslationVendor vendor,
    String? key,
    CancellationSignal cancellation,
  ) async {
    await _wait(vendor, key, cancellation);
    return _models(vendor.protocol);
  }

  @override
  Future<TranslationTestReply> test(
    TranslationVendor vendor,
    String? key,
    CancellationSignal cancellation,
  ) async {
    await _wait(vendor, key, cancellation);
    if (_attempted.add((vendor.id, vendor.version, vendor.selectedModel))) {
      throw const TranslationException(TranslationFailure.timeout);
    }
    return const TranslationTestReply('早上好。', Duration(milliseconds: 650));
  }
}

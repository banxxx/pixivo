import '../../../core/network/cancellation_signal.dart';

enum TranslationProtocol { chatCompletions, responses, anthropic, gemini }

enum TranslationFailure {
  invalid,
  unsupported,
  authentication,
  permission,
  modelMissing,
  rateLimited,
  network,
  timeout,
  emptyReply,
  malformed,
  storage,
  conflict,
  unknown,
  cancelled,
}

final class TranslationException implements Exception {
  const TranslationException(this.failure);
  final TranslationFailure failure;
  @override
  String toString() => 'TranslationException(${failure.name})';
}

final class TranslationModel {
  const TranslationModel(this.id, {this.name = ''});
  final String id, name;
  String get label => name.isEmpty ? id : name;
  static bool validId(String value) =>
      value.isNotEmpty &&
      value.length <= 256 &&
      !RegExp(r'\s|[\x00-\x1f\x7f]').hasMatch(value);
}

/// Public metadata only. Credential values never enter provider state or routes.
final class TranslationVendor {
  TranslationVendor({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.protocol = TranslationProtocol.chatCompletions,
    this.version = 1,
    this.credentialRef,
    this.requiresKey = true,
    Iterable<TranslationModel> models = const [],
    Iterable<String> testedModels = const [],
    this.selectedModel = '',
  }) : models = List.unmodifiable(models),
       testedModels = Set.unmodifiable(testedModels);
  final String id, name, baseUrl, selectedModel;
  final TranslationProtocol protocol;
  final int version;
  final String? credentialRef;
  final bool requiresKey;
  final List<TranslationModel> models;
  final Set<String> testedModels;
  bool get supported => protocol == TranslationProtocol.chatCompletions;
  bool get valid =>
      name.trim().isNotEmpty &&
      name.length <= 80 &&
      validBaseUrl(baseUrl) &&
      supported;
  bool get modelValid => models.any((m) => m.id == selectedModel);
  bool get tested => testedModels.contains(selectedModel) && modelValid;
  static bool validBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        !RegExp(r'\s|[\x00-\x1f\x7f]').hasMatch(value);
  }

  TranslationVendor copyWith({
    String? name,
    String? baseUrl,
    TranslationProtocol? protocol,
    int? version,
    String? credentialRef,
    bool clearCredential = false,
    bool? requiresKey,
    Iterable<TranslationModel>? models,
    Iterable<String>? testedModels,
    String? selectedModel,
  }) => TranslationVendor(
    id: id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    protocol: protocol ?? this.protocol,
    version: version ?? this.version,
    credentialRef: clearCredential ? null : credentialRef ?? this.credentialRef,
    requiresKey: requiresKey ?? this.requiresKey,
    models: models ?? this.models,
    testedModels: testedModels ?? this.testedModels,
    selectedModel: selectedModel ?? this.selectedModel,
  );
}

/// Immutable active snapshot; saving a pending vendor cannot replace it.
final class TranslationDirectory {
  TranslationDirectory({
    this.revision = 0,
    Iterable<TranslationVendor> vendors = const [],
    this.active,
  }) : vendors = List.unmodifiable(vendors);
  final int revision;
  final List<TranslationVendor> vendors;
  final TranslationVendor? active;
  TranslationVendor? vendor(String id) =>
      vendors.where((v) => v.id == id).firstOrNull;
}

final class TranslationTestReply {
  const TranslationTestReply(this.text, this.elapsed);
  final String text;
  final Duration elapsed;
}

final class TranslationTestObservation {
  const TranslationTestObservation(
    this.vendorId,
    this.version,
    this.modelId,
    this.failure,
  );
  final String vendorId, modelId;
  final int version;
  final TranslationFailure? failure;
  bool matches(TranslationVendor v) =>
      vendorId == v.id && version == v.version && modelId == v.selectedModel;
}

abstract interface class TranslationRepository {
  Future<TranslationDirectory> read();
  Future<String?> credential(String reference);

  /// Compare revision, then commit directory and credentials as one envelope.
  Future<TranslationDirectory> save(
    TranslationDirectory next, {
    required int expectedRevision,
    Map<String, String> credentials = const {},
  });
}

abstract interface class TranslationGateway {
  Future<List<TranslationModel>> discover(
    TranslationVendor vendor,
    String? key,
    CancellationSignal cancellation,
  );
  Future<TranslationTestReply> test(
    TranslationVendor vendor,
    String? key,
    CancellationSignal cancellation,
  );
}

/// A separate capability: does not widen TranslationVendor.supported online.
abstract interface class TranslationPreview
    implements TranslationRepository, TranslationGateway {
  bool accepts(TranslationVendor vendor);
  TranslationVendor template(
    String id,
    String name,
    TranslationProtocol protocol,
    int version,
  );
}

/// Fixed, synthetic sample. This contract never accepts manga or reading data.
const translationTestInput = 'Good morning.';

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/translation_configuration.dart';

/// Separate namespace; injected stores are used in every host test.
final class SecureTranslationRepository implements TranslationRepository {
  SecureTranslationRepository({
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
  }) : _native = read == null && write == null,
       _readValue = read ?? (() => _storage.read(key: storageKey)),
       _writeValue =
           write ?? ((value) => _storage.write(key: storageKey, value: value));
  static const storageKey = 'pixivo.translation.configuration.v1';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: 'pixivo.translation',
      resetOnError: false,
    ),
    iOptions: IOSOptions(
      accountName: 'com.poso.pixivo.translation',
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static Future<void> _nativeSerial = Future.value();
  Future<void>? _serial;
  final bool _native;
  final Future<String?> Function() _readValue;
  final Future<void> Function(String) _writeValue;

  Future<
    ({TranslationDirectory directory, Map<String, String> keys, String? raw})
  >
  _read() async {
    try {
      final raw = await _readValue();
      if (raw == null) {
        return (
          directory: TranslationDirectory(),
          keys: <String, String>{},
          raw: raw,
        );
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['schema'] != 1) throw const FormatException();
      final vendors = (data['vendors'] as List)
          .map((v) => _decode(v as Map<String, dynamic>))
          .toList();
      final active = data['active'] == null
          ? null
          : _decode(data['active'] as Map<String, dynamic>);
      final keys = (data['keys'] as Map<String, dynamic>)
          .cast<String, String>();
      final revision = data['revision'] as int;
      if (revision < 0 ||
          vendors.map((v) => v.id).toSet().length != vendors.length ||
          (active != null &&
              (!active.tested || !vendors.any((v) => v.id == active.id)))) {
        throw const FormatException();
      }
      for (final v in [...vendors, ?active]) {
        if (!v.valid ||
            !v.modelValid ||
            (v.requiresKey &&
                (v.credentialRef == null ||
                    !(keys[v.credentialRef]?.isNotEmpty ?? false)))) {
          throw const FormatException();
        }
      }
      return (
        directory: TranslationDirectory(
          revision: revision,
          vendors: vendors,
          active: active,
        ),
        keys: keys,
        raw: raw,
      );
    } catch (_) {
      throw const TranslationException(TranslationFailure.storage);
    }
  }

  @override
  Future<TranslationDirectory> read() async => (await _read()).directory;
  @override
  Future<String?> credential(String reference) async =>
      (await _read()).keys[reference];
  @override
  Future<TranslationDirectory> save(
    TranslationDirectory next, {
    required int expectedRevision,
    Map<String, String> credentials = const {},
  }) {
    final result = Completer<TranslationDirectory>();
    _serial = (_native ? _nativeSerial : (_serial ?? Future.value())).then((
      _,
    ) async {
      try {
        final old = await _read();
        if (old.directory.revision != expectedRevision) {
          throw const TranslationException(TranslationFailure.conflict);
        }
        final keys = {...old.keys};
        for (final entry in credentials.entries) {
          if (keys.containsKey(entry.key) && keys[entry.key] != entry.value) {
            throw const TranslationException(TranslationFailure.conflict);
          }
          keys[entry.key] = entry.value;
        }
        for (final v in [
          ...next.vendors,
          if (next.active != null) next.active!,
        ]) {
          if (!v.valid ||
              !v.modelValid ||
              (v.requiresKey &&
                  !(keys[v.credentialRef]?.isNotEmpty ?? false))) {
            throw const TranslationException(TranslationFailure.invalid);
          }
        }
        if (next.vendors.map((v) => v.id).toSet().length !=
                next.vendors.length ||
            (next.active != null &&
                (!next.active!.tested ||
                    !next.vendors.any((v) => v.id == next.active!.id)))) {
          throw const TranslationException(TranslationFailure.invalid);
        }
        final directory = TranslationDirectory(
          revision: expectedRevision + 1,
          vendors: next.vendors,
          active: next.active,
        );
        final raw = jsonEncode({
          'schema': 1,
          'revision': directory.revision,
          'vendors': directory.vendors.map(_encode).toList(),
          'active': directory.active == null
              ? null
              : _encode(directory.active!),
          'keys': keys,
        });
        try {
          await _writeValue(raw);
        } catch (_) {
          // A write may commit and lose its acknowledgement. Reconcile before retrying.
          String? actual;
          try {
            actual = await _readValue();
          } catch (_) {
            throw const TranslationException(TranslationFailure.unknown);
          }
          if (actual != raw) {
            throw TranslationException(
              actual == old.raw
                  ? TranslationFailure.storage
                  : TranslationFailure.unknown,
            );
          }
        }
        result.complete(directory);
      } catch (error) {
        result.completeError(
          error is TranslationException
              ? error
              : const TranslationException(TranslationFailure.storage),
        );
      }
    });
    if (_native) _nativeSerial = _serial!;
    return result.future;
  }

  static Map<String, Object?> _encode(TranslationVendor v) => {
    'id': v.id,
    'name': v.name,
    'baseUrl': v.baseUrl,
    'protocol': v.protocol.name,
    'version': v.version,
    'credentialRef': v.credentialRef,
    'requiresKey': v.requiresKey,
    'models': v.models.map((m) => {'id': m.id, 'name': m.name}).toList(),
    'tested': v.testedModels.toList(),
    'selected': v.selectedModel,
  };
  static TranslationVendor _decode(Map<String, dynamic> v) {
    final models = (v['models'] as List)
        .map(
          (m) => TranslationModel(m['id'] as String, name: m['name'] as String),
        )
        .toList();
    final tested = (v['tested'] as List).cast<String>();
    if (models.any((m) => !TranslationModel.validId(m.id)) ||
        models.map((m) => m.id).toSet().length != models.length ||
        tested.any((id) => !models.any((m) => m.id == id)) ||
        (v['version'] as int) < 1 ||
        (v['id'] as String).isEmpty) {
      throw const FormatException();
    }
    return TranslationVendor(
      id: v['id'] as String,
      name: v['name'] as String,
      baseUrl: v['baseUrl'] as String,
      protocol: TranslationProtocol.values.byName(v['protocol'] as String),
      version: v['version'] as int,
      credentialRef: v['credentialRef'] as String?,
      requiresKey: v['requiresKey'] as bool,
      models: models,
      testedModels: tested,
      selectedModel: v['selected'] as String,
    );
  }
}

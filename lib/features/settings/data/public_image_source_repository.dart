import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/images/image_source.dart';
import '../domain/image_source_repository.dart';
import 'image_source_selection_repository.dart';

/// Only the public directory is serialized here. Future credential adapters
/// must use a separate secure record and an explicit transactional contract.
final class StoredPublicImageSources
    implements ImageSourceConfigurationRepository {
  StoredPublicImageSources({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'pixivo.public_image_sources.v1';
  static Future<void> _serial = Future.value();

  @override
  Future<ImageSourceConfiguration> readConfiguration() async {
    final raw = await _preferences.getString(key);
    if (raw != null) return decode(raw);
    final legacy = await StoredImageSourceSelection(preferences: _preferences)
        .read();
    return ImageSourceConfiguration(selection: legacy);
  }

  @override
  Future<ImageSourceSelection> read() async =>
      (await readConfiguration()).selection;
  @override
  Future<void> write(ImageSourceSelection selection) async {
    final current = await readConfiguration();
    await commit(
      ImageSourceConfiguration(
        revision: current.revision + 1,
        selection: selection,
        sources: current.sources,
      ),
      expectedRevision: current.revision,
    );
  }

  @override
  Future<void> commit(
    ImageSourceConfiguration next, {
    required int expectedRevision,
  }) {
    final result = Completer<void>();
    _serial = _serial.then((_) async {
      try {
        if (next.sources.any((s) => s.requestId != null)) {
          throw const ImageSourceWriteException(
            ImageSourceWriteFailure.unavailable,
          );
        }
        final current = await readConfiguration();
        if (current.revision != expectedRevision ||
            next.revision != expectedRevision + 1) {
          throw const ImageSourceWriteException(
            ImageSourceWriteFailure.conflict,
          );
        }
        await _preferences.setString(key, encode(next));
        result.complete();
      } catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  static String encode(ImageSourceConfiguration config) => jsonEncode({
    'version': 1,
    'revision': config.revision,
    'selection': jsonDecode(
      StoredImageSourceSelection.encode(config.selection),
    ),
    'sources': [
      for (final source in config.sources)
        {
          'id': source.id,
          'name': source.label,
          'revision': source.revision,
          'verifiedRevision': source.verifiedRevision,
          'backup': source.allowBackup,
          if (source.requestId != null) 'requestId': source.requestId,
          'hosts': source.imageHosts.toList()..sort(),
          'mode': source.mapping is BaseImageMapping ? 'base' : 'template',
          'address': switch (source.mapping) {
            BaseImageMapping(:final base) => base.toString(),
            TemplateImageMapping(:final template) => template,
            _ => throw const FormatException('Invalid public custom mapping'),
          },
        },
    ],
  });
  static ImageSourceConfiguration decode(String encoded) {
    try {
      final raw = jsonDecode(encoded);
      if (raw is! Map<String, dynamic> ||
          raw['version'] != 1 ||
          raw['revision'] is! int ||
          raw['sources'] is! List ||
          (raw['sources'] as List).length > 5) {
        throw const FormatException();
      }
      final sources = <ImageSource>[];
      for (final value in raw['sources'] as List) {
        if (value is! Map ||
            value['id'] is! String ||
            value['name'] is! String ||
            value['revision'] is! String ||
            value['verifiedRevision'] is! String ||
            value['backup'] is! bool ||
            value['hosts'] is! List ||
            value['address'] is! String ||
            !const {'base', 'template'}.contains(value['mode']) ||
            (value['hosts'] as List).isEmpty ||
            (value['hosts'] as List).any(
              (h) => !const {'i.pximg.net', 's.pximg.net'}.contains(h),
            )) {
          throw const FormatException();
        }
        sources.add(
          ImageSource(
            id: value['id'] as String,
            label: value['name'] as String,
            kind: ImageSourceKind.custom,
            revision: value['revision'] as String,
            verifiedRevision: value['verifiedRevision'] as String,
            allowBackup: value['backup'] as bool,
            requestId: value['requestId'] as String?,
            imageHosts: (value['hosts'] as List).cast<String>().toSet(),
            mapping: value['mode'] == 'base'
                ? BaseImageMapping(value['address'] as String)
                : TemplateImageMapping(value['address'] as String),
          ),
        );
      }
      return ImageSourceConfiguration(
        revision: raw['revision'] as int,
        selection: StoredImageSourceSelection.decode(
          jsonEncode(raw['selection']),
        ),
        sources: sources,
      );
    } catch (_) {
      throw const FormatException('Invalid public source configuration');
    }
  }
}

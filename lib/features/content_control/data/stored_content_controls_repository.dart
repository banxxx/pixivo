import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/content_controls.dart';

final class StoredContentControlsRepository
    implements ContentControlsRepository {
  StoredContentControlsRepository(this.storage);
  final LocalStorageSession storage;

  @override
  Future<LocalContentControls> read() async {
    final payload = await storage.readContentControls();
    if (payload == null) return LocalContentControls();
    try {
      final value = jsonDecode(payload);
      if (value is! Map<String, dynamic> ||
          value['version'] != 1 ||
          value['reduceSensitive'] is! bool ||
          value['confirmSensitive'] is! bool ||
          value['hideAi'] is! bool ||
          (value.containsKey('hideBookmarked') &&
              value['hideBookmarked'] is! bool) ||
          value['rules'] is! List) {
        throw const FormatException();
      }
      final rules = <HiddenContentRule>[];
      for (final raw in value['rules'] as List) {
        if (raw is! Map || raw['value'] is! String || raw['label'] is! String) {
          throw const FormatException();
        }
        final kind = HiddenContentKind.values
            .where((kind) => kind.name == raw['kind'])
            .firstOrNull;
        if (kind == null) throw const FormatException();
        rules.add(
          HiddenContentRule(
            kind: kind,
            value: raw['value'] as String,
            label: raw['label'] as String,
          ),
        );
      }
      return LocalContentControls(
        reduceSensitive: value['reduceSensitive'] as bool,
        confirmSensitive: value['confirmSensitive'] as bool,
        hideAi: value['hideAi'] as bool,
        hideBookmarked: value['hideBookmarked'] as bool? ?? false,
        rules: rules,
      );
    } catch (_) {
      // A corrupt policy must not silently become an empty set of rules.
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  Future<void> write(LocalContentControls value) =>
      storage.writeContentControls(
        jsonEncode({
          'version': 1,
          'reduceSensitive': value.reduceSensitive,
          'confirmSensitive': value.confirmSensitive,
          'hideAi': value.hideAi,
          'hideBookmarked': value.hideBookmarked,
          'rules': [
            for (final rule in value.rules)
              {
                'kind': rule.kind.name,
                'value': rule.value,
                'label': rule.label,
              },
          ],
        }),
      );
}

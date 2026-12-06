import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/data/public_image_source_repository.dart';
import 'package:pixivo/features/settings/data/image_source_selection_repository.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';

import '../../support/source_fakes.dart';

class _MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  final reads = <String>[];
  final flags = <String, bool>{};
  @override
  Future<String?> getString(String key) async {
    reads.add(key);
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    if (flags['fail'] == true) throw StateError('synthetic');
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Only public keys');
}

void main() {
  ImageSourceConfiguration config({int revision = 1}) =>
      ImageSourceConfiguration(
        revision: revision,
        sources: syntheticSources(customs: 1).sources
            .where((s) => s.kind == ImageSourceKind.custom)
            .toList(),
        selection: const ImageSourceSelection(
          preferredId: 'custom-1',
          automatic: true,
        ),
      );
  test('public codec roundtrips directory, mapping, verification and policy together', () {
    final value = config();
    final decoded = StoredPublicImageSources.decode(
      StoredPublicImageSources.encode(value),
    );
    expect(decoded.revision, 1);
    expect(decoded.selection.preferredId, 'custom-1');
    expect(
      decoded.sources.single.cacheIdentity,
      value.sources.single.cacheIdentity,
    );
    final raw = StoredPublicImageSources.encode(value);
    expect(raw, isNot(contains('Authorization')));
  });
  test('malformed version, hosts, duplicate or oversized directory is rejected safely', () {
    final encoded = StoredPublicImageSources.encode(config());
    for (final mutate in <void Function(Map<String, dynamic>)>[
      (r) => r['version'] = 2,
      (r) => r['revision'] = -1,
      (r) => r['sources'][0]['hosts'] = ['app-api.pixiv.net'],
      (r) => r['sources'][0]['address'] = 'http://synthetic.invalid',
      (r) => r['sources'] = List.filled(6, r['sources'][0]),
    ]) {
      final value = jsonDecode(encoded) as Map<String, dynamic>;
      mutate(value);
      expect(
        () => StoredPublicImageSources.decode(jsonEncode(value)),
        throwsFormatException,
      );
    }
  });
  test(
    'migration reads only exact public keys and commits a single replacement',
    () async {
      final preferences = _MemoryPreferences();
      preferences.values[StoredImageSourceSelection.key] =
          StoredImageSourceSelection.encode(
            const ImageSourceSelection(preferredId: 'source-2'),
          );
      final repo = StoredPublicImageSources(preferences: preferences);
      expect(
        (await repo.readConfiguration()).selection.preferredId,
        'source-2',
      );
      await repo.commit(config(), expectedRevision: 0);
      expect((await repo.readConfiguration()).sources, hasLength(1));
      expect(preferences.reads.toSet(), {
        StoredPublicImageSources.key,
        StoredImageSourceSelection.key,
      });
      expect(preferences.values.keys.toSet(), {
        StoredPublicImageSources.key,
        StoredImageSourceSelection.key,
      });
    },
  );
  test('same-isolate competing repositories reject stale revision and recover after failed write', () async {
    final preferences = _MemoryPreferences();
    final a = StoredPublicImageSources(preferences: preferences),
        b = StoredPublicImageSources(preferences: preferences);
    final first = a.commit(config(), expectedRevision: 0);
    final second = b.commit(config(), expectedRevision: 0);
    await first;
    await expectLater(
      second,
      throwsA(
        isA<ImageSourceWriteException>().having(
          (e) => e.kind,
          'kind',
          ImageSourceWriteFailure.conflict,
        ),
      ),
    );
    final old = preferences.values[StoredPublicImageSources.key];
    preferences.flags['fail'] = true;
    await expectLater(
      a.commit(config(revision: 2), expectedRevision: 1),
      throwsStateError,
    );
    expect(preferences.values[StoredPublicImageSources.key], old);
    preferences.flags['fail'] = false;
    await a.write(const ImageSourceSelection(preferredId: 'source-1'));
    expect((await b.readConfiguration()).revision, 2);
    expect((await b.readConfiguration()).sources, hasLength(1));
  });
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/data/secure_image_source_repository.dart';
import 'package:pixivo/features/settings/data/public_image_source_repository.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';

import '../../support/editor_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late String? record;
  late bool failBefore, failAfter, failRead;
  late int writes;
  late MemorySourceConfiguration legacy;
  late SecureImageSourceRepository repo;
  final calls = <MethodCall>[];
  final mapping = BaseImageMapping('https://mirror.example.invalid');
  final request = ImageRequestDraft(
    mode: ImageAuthentication.bearer,
    bearer: 'synthetic-credential',
    boundOrigin: 'https://mirror.example.invalid',
    headers: const [ImageRequestHeader('X-Synthetic', 'synthetic-header')],
  ).compile(mapping);
  ImageSource source({
    String id = 'one',
    String ref = 'opaque-1',
    ImageSourceMapping? target,
  }) => ImageSource(
    id: id,
    label: 'Synthetic',
    kind: ImageSourceKind.custom,
    mapping: target ?? mapping,
    revision: '1',
    verifiedRevision: '1',
    requestId: ref,
  );
  ImageSourceConfiguration next({
    int revision = 1,
    List<ImageSource>? sources,
  }) => ImageSourceConfiguration(
    revision: revision,
    sources: sources ?? [source()],
    selection: ImageSourceSelection(
      preferredId: sources?.isEmpty == true ? 'official' : 'one',
    ),
  );
  setUp(() {
    record = null;
    failBefore = false;
    failAfter = false;
    failRead = false;
    writes = 0;
    calls.clear();
    legacy = MemorySourceConfiguration(ImageSourceConfiguration());
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          expect(call.arguments['key'], SecureImageSourceRepository.key);
          expect(
            call.arguments['options']['storageNamespace'],
            'pixivo.mirrors',
          );
          switch (call.method) {
            case 'read':
              if (failRead) throw PlatformException(code: 'synthetic');
              return record;
            case 'write':
              writes++;
              if (failBefore) throw PlatformException(code: 'synthetic');
              record = call.arguments['value'] as String;
              if (failAfter) throw PlatformException(code: 'synthetic');
              return null;
            default:
              throw StateError('Unexpected synthetic platform operation');
          }
        });
    repo = SecureImageSourceRepository(legacy: legacy);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });
  Future<void> save() => repo.commitWithRequests(
    next(),
    expectedRevision: 0,
    requests: {'opaque-1': request},
  );
  test(
    'single secure commit restores directory and credentials across instances',
    () async {
      await save();
      expect(writes, 1);
      expect(legacy.writes, 0);
      final restored = SecureImageSourceRepository(legacy: legacy);
      expect((await restored.read()).preferredId, 'one');
      expect((await restored.readRequest(source()))!.sameAs(request), isTrue);
      expect(
        StoredPublicImageSources.encode(await restored.readConfiguration()),
        isNot(contains('synthetic-credential')),
      );
      expect(record, contains('synthetic-credential'));
    },
  );
  test(
    'failed prepare writes nothing and old configuration survives',
    () async {
      failBefore = true;
      await expectLater(
        save(),
        throwsA(
          isA<ImageSourceWriteException>().having(
            (e) => e.kind,
            'kind',
            ImageSourceWriteFailure.storage,
          ),
        ),
      );
      expect(record, isNull);
      expect((await repo.readConfiguration()).sources, isEmpty);
      failBefore = false;
      await save();
      expect((await repo.readConfiguration()).sources, hasLength(1));
    },
  );
  test('platform error after replacement resolves committed result without rewrite', () async {
    failAfter = true;
    await save();
    expect(writes, 1);
    expect((await repo.readConfiguration()).revision, 1);
  });
  test('unreadable write outcome returns uncertain and recovery reads exact committed state', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.arguments['key'], SecureImageSourceRepository.key);
          if (call.method == 'read') {
            if (record != null) throw PlatformException(code: 'synthetic');
            return null;
          }
          record = call.arguments['value'] as String;
          throw PlatformException(code: 'synthetic');
        });
    await expectLater(
      save(),
      throwsA(
        isA<ImageSourceWriteException>().having(
          (e) => e.kind,
          'kind',
          ImageSourceWriteFailure.uncertain,
        ),
      ),
    );
    expect(record, isNotNull);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'read');
          expect(call.arguments['key'], SecureImageSourceRepository.key);
          return record;
        });
    final recovered = SecureImageSourceRepository(legacy: legacy);
    expect((await recovered.readConfiguration()).revision, 1);
    expect((await recovered.readRequest(source()))!.sameAs(request), isTrue);
  });
  test(
    'remove replaces envelope with tombstone and stale legacy cannot resurrect',
    () async {
      await save();
      await repo.commit(next(revision: 2, sources: []), expectedRevision: 1);
      expect(record, isNot(contains('synthetic-credential')));
      legacy.value = ImageSourceConfiguration(
        sources: [
          ImageSource(
            id: 'legacy',
            label: 'Legacy',
            kind: ImageSourceKind.custom,
            mapping: mapping,
            revision: '1',
            verifiedRevision: '1',
          ),
        ],
      );
      final restored = SecureImageSourceRepository(legacy: legacy);
      expect((await restored.readConfiguration()).sources, isEmpty);
      await expectLater(
        restored.readRequest(source()),
        throwsA(isA<ImageSourceWriteException>()),
      );
    },
  );
  test('failed remove retains source and dedicated record', () async {
    await save();
    final before = record;
    failBefore = true;
    await expectLater(
      repo.commit(next(revision: 2, sources: []), expectedRevision: 1),
      throwsA(isA<ImageSourceWriteException>()),
    );
    expect(record, before);
    expect((await repo.readRequest(source()))!.sameAs(request), isTrue);
  });
  test('stale concurrent commit is rejected before second write', () async {
    final results = await Future.wait([
      save().then((_) => true).catchError((Object _) => false),
      save().then((_) => true).catchError((Object _) => false),
    ]);
    expect(results, [true, false]);
    expect(writes, 1);
  });
  test('dangling references and changed origins reject before write', () async {
    await expectLater(
      repo.commit(next(), expectedRevision: 0),
      throwsA(isA<ImageSourceWriteException>()),
    );
    await expectLater(
      repo.commitWithRequests(
        next(
          sources: [
            source(target: BaseImageMapping('https://other.example.invalid')),
          ],
        ),
        expectedRevision: 0,
        requests: {'opaque-1': request},
      ),
      throwsA(isA<ImageSourceWriteException>()),
    );
    expect(writes, 0);
  });
  test('duplicate target plus same credentials rejects, different credentials may coexist', () async {
    await save();
    await expectLater(
      repo.commitWithRequests(
        next(
          revision: 2,
          sources: [
            source(),
            source(id: 'two', ref: 'opaque-2'),
          ],
        ),
        expectedRevision: 1,
        requests: {'opaque-2': request},
      ),
      throwsA(
        isA<ImageSourceWriteException>().having(
          (e) => e.kind,
          'kind',
          ImageSourceWriteFailure.duplicate,
        ),
      ),
    );
    final different = request.draft
        .copyWith(bearer: 'synthetic-other')
        .compile(mapping);
    await repo.commitWithRequests(
      next(
        revision: 2,
        sources: [
          source(),
          source(id: 'two', ref: 'opaque-2'),
        ],
      ),
      expectedRevision: 1,
      requests: {'opaque-2': different},
    );
    expect((await repo.readConfiguration()).sources, hasLength(2));
  });
  test(
    'malformed secure record cannot silently fall back to public legacy',
    () async {
      record = '{"version":999}';
      await expectLater(
        repo.readConfiguration(),
        throwsA(isA<ImageSourceWriteException>()),
      );
      expect(writes, 0);
    },
  );
  test(
    'missing secure reference and corrupt origin fail closed at restore',
    () async {
      await save();
      final original = record!;
      final data = jsonDecode(original) as Map<String, dynamic>;
      data['requests'] = {};
      record = jsonEncode(data);
      await expectLater(
        repo.readConfiguration(),
        throwsA(isA<ImageSourceWriteException>()),
      );
      final restored = jsonDecode(original) as Map<String, dynamic>;
      restored['requests']['opaque-1']['origin'] =
          'https://other.example.invalid';
      record = jsonEncode(restored);
      await expectLater(
        repo.readConfiguration(),
        throwsA(isA<ImageSourceWriteException>()),
      );
    },
  );
  test('rotation only stores selected mode, inactive drafts and old record disappear', () async {
    await save();
    final basic = request.draft
        .copyWith(
          mode: ImageAuthentication.basic,
          username: 'synthetic-user',
          password: 'synthetic-password',
        )
        .compile(mapping);
    await repo.commitWithRequests(
      next(revision: 2, sources: [source(ref: 'opaque-2')]),
      expectedRevision: 1,
      requests: {'opaque-2': basic},
    );
    expect(record, isNot(contains('synthetic-credential')));
    expect(record, isNot(contains('opaque-1')));
    expect(
      (await repo.readRequest(source(ref: 'opaque-2')))!.draft.mode,
      ImageAuthentication.basic,
    );
  });
}

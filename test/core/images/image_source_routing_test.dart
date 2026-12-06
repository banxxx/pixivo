import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';

import '../../support/source_fakes.dart';
import '../../support/memory_image_cache.dart';

const url = 'https://i.pximg.net/img/synthetic.png';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SyntheticSourceAdapter adapter;
  late List<ImageRouteResult> results;
  PixivImageFileService create({
    ImageSourceRegistry? registry,
    bool automatic = true,
    String preferred = 'source-1',
  }) {
    final service = PixivImageFileService(
      adapter: adapter,
      routePlan: ImageRoutePlan(
        registry ?? syntheticSources(customs: 2),
        ImageSourceSelection(preferredId: preferred, automatic: automatic),
      ),
      onRouteResult: results.add,
    );
    addTearDown(service.close);
    return service;
  }

  Future<List<int>> read(PixivImageFileService s) => s.load(
    url,
    consume: (response) => response.content.expand((v) => v).toList(),
  );
  setUp(() {
    adapter = SyntheticSourceAdapter();
    results = [];
  });

  test(
    'automatic fallback tries each eligible source once and keeps preferred',
    () async {
      adapter.respond = (o) => ResponseBody.fromBytes(
        [1],
        o.uri.host.startsWith('source-3') ? 200 : 503,
        headers: {
          'content-type': ['image/png'],
        },
      );
      final service = create();
      expect(await read(service), [1]);
      expect(adapter.requests.map((r) => r.uri.host), [
        'source-1.example.invalid',
        'source-2.example.invalid',
        'source-3.example.invalid',
      ]);
      expect(results.single.actualId, 'source-3');
      expect(service.routePlan!.selection.preferredId, 'source-1');
      expect(
        adapter.requests.every(
          (r) => r.headers.keys.every(
            (k) => !['authorization', 'cookie'].contains(k.toLowerCase()),
          ),
        ),
        isTrue,
      );
    },
  );
  test('fixed source failure makes no fallback attempt', () async {
    adapter.respond = (_) => ResponseBody.fromBytes([], 503);
    await expectLater(
      read(create(automatic: false)),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.requests, hasLength(1));
    expect(results.single.failed, isTrue);
  });
  test('exhaustion stops and reports safe state with no repeated or custom candidates', () async {
    adapter.respond = (_) => ResponseBody.fromBytes([], 503);
    await expectLater(read(create()), throwsA(isA<AppFailure>()));
    expect(adapter.requests, hasLength(3));
    expect(results.single.attempted, ['source-1', 'source-2', 'source-3']);
  });
  for (final code in [401, 403, 404]) {
    test(
      'official $code does not bypass content restrictions via a mirror',
      () async {
        final registry = ImageSourceRegistry(
          revision: 'v1',
          sources: [
            ...ImageSourceRegistry.official().sources,
            ...syntheticSources().sources,
          ],
        );
        adapter.respond = (_) => ResponseBody.fromBytes([], code);
        await expectLater(
          read(create(registry: registry, preferred: 'official')),
          throwsA(isA<AppFailure>()),
        );
        expect(adapter.requests, hasLength(1));
        expect(results, isEmpty);
      },
    );
  }
  test(
    'mirror-specific auth failure allows an explicitly eligible fallback',
    () async {
      adapter.respond = (r) => ResponseBody.fromBytes(
        [1],
        r.uri.host.startsWith('source-1') ? 403 : 200,
        headers: {
          'content-type': ['image/png'],
        },
      );
      expect(await read(create()), [1]);
      expect(results.single.actualId, 'source-2');
    },
  );
  test('known content failure from consumer is terminal', () async {
    await expectLater(
      create().load<void>(
        url,
        consume: (_) async => throw const AppFailure(
          AppFailureKind.permissionDenied,
          endpoint: 'image-content',
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.requests, hasLength(1));
  });
  test('unregistered redirect origin is never contacted', () async {
    adapter.respond = (r) => r.uri.host.startsWith('source-1')
        ? ResponseBody.fromBytes(
            [],
            302,
            headers: {
              'location': ['https://unregistered.example.invalid/collect'],
            },
          )
        : ResponseBody.fromBytes(
            [2],
            200,
            headers: {
              'content-type': ['image/png'],
            },
          );
    expect(await read(create()), [2]);
    expect(adapter.requests.map((r) => r.uri.host), [
      'source-1.example.invalid',
      'source-2.example.invalid',
    ]);
  });
  test('same-origin redirects are bounded to two', () async {
    adapter.respond = (_) => ResponseBody.fromBytes(
      [],
      302,
      headers: {
        'location': ['/next.png'],
      },
    );
    await expectLater(
      read(create(automatic: false)),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.requests, hasLength(3));
  });
  test('HTML response cannot be marked as a working source', () async {
    adapter.respond = (r) => ResponseBody.fromBytes(
      [1],
      200,
      headers: {
        'content-type': [
          r.uri.host.startsWith('source-1') ? 'text/html' : 'image/png',
        ],
      },
    );
    await read(create());
    expect(results.single.actualId, 'source-2');
  });
  test('partial failure discards file before fallback, cache stores only next body', () async {
    adapter.respond = (r) => r.uri.host.startsWith('source-1')
        ? ResponseBody(
            Stream<Uint8List>.fromIterable([
              Uint8List.fromList([9, 9]),
            ]).asyncExpand((b) async* {
              yield b;
              throw const AppFailure(AppFailureKind.network, endpoint: 'image');
            }),
            200,
            headers: {
              'content-type': ['image/png'],
            },
          )
        : ResponseBody.fromBytes(
            [1, 2, 3],
            200,
            headers: {
              'content-type': ['image/png'],
            },
          );
    final transport = create();
    final repo = MemoryImageCacheRepository(), files = MemoryImageFileSystem();
    final cache = ImageCacheService(
      accountScope: 'synthetic',
      accountEpoch: 1,
      sourceRevision: transport.routePlan!.cacheIdentity,
      fileService: transport,
      repository: repo,
      fileSystem: files,
    );
    await cache.prefetch(Uri.parse(url));
    expect(repo.objects, hasLength(1));
    expect(
      await (await files.createFile(repo.objects.single.relativePath))
          .readAsBytes(),
      [1, 2, 3],
    );
    expect(files.storage.directory('/cache').listSync().length, 1);
    expect(results.single.actualId, 'source-2');
    await cache.dispose();
  });
  test(
    'closing scope cancels late response without fallback or publication',
    () async {
      final pending = Completer<ResponseBody>();
      final started = Completer<void>();
      adapter.respond = (_) {
        started.complete();
        return pending.future;
      };
      final transport = create();
      final request = expectLater(
        read(transport),
        throwsA(isA<RequestCancelled>()),
      );
      await started.future;
      transport.close();
      pending.complete(
        ResponseBody.fromBytes(
          [1],
          200,
          headers: {
            'content-type': ['image/png'],
          },
        ),
      );
      await request;
      expect(adapter.requests, hasLength(1));
      expect(results, isEmpty);
    },
  );
  test(
    'source validators are not sent to another origin or accepted unsolicited',
    () async {
      adapter.respond = (_) => ResponseBody.fromBytes([], 304);
      await expectLater(
        create().load<void>(
          url,
          headers: {'If-None-Match': 'synthetic-validator'},
          consume: (_) async {},
        ),
        throwsA(isA<AppFailure>()),
      );
      expect(
        adapter.requests.every((r) => !r.headers.containsKey('If-None-Match')),
        isTrue,
      );
      expect(results.single.failed, isTrue);
    },
  );
  test(
    'fixed origin retains conditional validation and allows a solicited 304',
    () async {
      adapter.respond = (_) => ResponseBody.fromBytes([], 304);
      final status = await create(automatic: false).load<int>(
        url,
        headers: {'If-None-Match': 'synthetic-validator'},
        consume: (r) async => r.statusCode,
      );
      expect(status, 304);
      expect(
        adapter.requests.single.headers['If-None-Match'],
        'synthetic-validator',
      );
      expect(results.single.actualId, 'source-1');
    },
  );
  test(
    'truncated response is not cached and retries with a clean candidate',
    () async {
      adapter.respond = (r) => ResponseBody.fromBytes(
        [1, 2, 3],
        200,
        headers: {
          'content-type': ['image/png'],
          'content-length': [r.uri.host.startsWith('source-1') ? '5' : '3'],
        },
      );
      final repo = MemoryImageCacheRepository(),
          files = MemoryImageFileSystem();
      final cache = ImageCacheService(
        accountScope: 'synthetic',
        accountEpoch: 1,
        fileService: create(),
        repository: repo,
        fileSystem: files,
      );
      await cache.prefetch(Uri.parse(url));
      expect(repo.objects, hasLength(1));
      expect(repo.objects.single.length, 3);
      expect(results.single.actualId, 'source-2');
      expect(results.single.failures['source-1'], AppFailureKind.invalidData);
      expect(files.storage.directory('/cache').listSync(), hasLength(1));
      await cache.dispose();
    },
  );
  test(
    'fixed transport validates nondefault HTTPS port on every redirect',
    () async {
      final registry = ImageSourceRegistry(
        revision: 'port',
        sources: [
          ImageSource(
            id: 'source-1',
            label: 'port',
            kind: ImageSourceKind.builtIn,
            revision: '1',
            mapping: BaseImageMapping('https://source-1.example.invalid:8443'),
          ),
        ],
      );
      adapter.respond = (_) => ResponseBody.fromBytes(
        [],
        302,
        headers: {
          'location': ['https://source-1.example.invalid:9443/next'],
        },
      );
      await expectLater(
        read(create(registry: registry, automatic: false)),
        throwsA(isA<AppFailure>()),
      );
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.uri.port, 8443);
    },
  );
  test('cache namespace separates account generation, source revision and selection', () async {
    ImageCacheService cache(String account, int epoch, String revision) =>
        ImageCacheService(
          accountScope: account,
          accountEpoch: epoch,
          sourceRevision: revision,
          repository: MemoryImageCacheRepository(),
          fileSystem: MemoryImageFileSystem(),
        );
    final caches = [
      cache('a', 1, 'r1'),
      cache('a', 1, 'r2'),
      cache('b', 1, 'r1'),
      cache('a', 2, 'r1'),
    ];
    expect(caches.map((c) => c.cacheKey(Uri.parse(url))).toSet().length, 4);
    for (final c in caches) {
      await c.dispose();
    }
  });
}

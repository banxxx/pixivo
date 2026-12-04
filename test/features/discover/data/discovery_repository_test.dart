import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artworks/data/mappers/artwork_mapper.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';
import 'package:pixivo/features/discover/data/remote_discovery_repository.dart';

void main() {
  late _SyntheticSessions sessions;
  late _SyntheticAdapter adapter;
  late PixivApiClient client;
  late RemoteDiscoveryRepository repository;

  setUp(() {
    sessions = _SyntheticSessions();
    adapter = _SyntheticAdapter();
    client = PixivApiClient(
      sessions: sessions,
      adapter: adapter,
      baseUri: Uri.https('api.example.invalid'),
    );
    repository = RemoteDiscoveryRepository(
      client: client,
      mapper: ArtworkMapper(allowedImageHosts: {'images.example.invalid'}),
    );
  });

  tearDown(() => client.close());

  test('maps topic fields and cover using the shared artwork mapper', () async {
    final tags = await repository.fetchTrendingTags();
    expect(adapter.requests.single.uri.path, '/v1/trending-tags/illust');
    expect(adapter.requests.single.uri.queryParameters, isEmpty);
    expect(tags.single.name, '星空');
    expect(tags.single.translatedName, 'Starry sky');
    expect(tags.single.artwork!.id, '100000101');
    expect(tags.single.artwork!.artist.name, '合成作者');
    expect(tags.single.artwork!.images.large!.host, 'images.example.invalid');
    expect(() => tags.clear(), throwsUnsupportedError);
  });

  test('passes an explicitly configured compatibility filter', () async {
    await RemoteDiscoveryRepository(
      client: client,
      filter: 'for_ios',
    ).fetchTrendingTags();
    expect(adapter.requests.single.uri.queryParameters, {'filter': 'for_ios'});
  });

  test(
    'retains valid topics when translations or covers are missing or invalid',
    () async {
      adapter.respond = (_) => _response({
        'trend_tags': [
          {'tag': '猫', 'translated_name': ''},
          {'tag': '夜景', 'translated_name': 3, 'illust': 'invalid'},
          {'tag': '風景', 'illust': <String, Object?>{}},
          {
            'tag': '空',
            'illust': {'id': 100000102, 'visible': false},
          },
        ],
      });
      final tags = await repository.fetchTrendingTags();
      expect(tags.map((tag) => tag.name), ['猫', '夜景', '風景', '空']);
      expect(tags.every((tag) => tag.artwork == null), isTrue);
      expect(tags.every((tag) => tag.translatedName == null), isTrue);
    },
  );

  test(
    'keeps first topic order while skipping malformed and repeated entries',
    () async {
      adapter.respond = (_) => _response({
        'trend_tags': [
          null,
          {'tag': '  '},
          {'tag': 123},
          {'tag': '風景', 'translated_name': 'Landscape'},
          {'tag': '猫'},
          {'tag': '風景', 'translated_name': 'duplicate'},
        ],
      });
      final tags = await repository.fetchTrendingTags();
      expect(tags.map((tag) => tag.name), ['風景', '猫']);
      expect(tags.first.translatedName, 'Landscape');
    },
  );

  test('treats an empty topic array as an empty successful result', () async {
    adapter.respond = (_) => _response({'trend_tags': []});
    expect(await repository.fetchTrendingTags(), isEmpty);
  });

  test(
    'reports invalid envelopes and completely malformed nonempty arrays',
    () async {
      for (final body in <Object?>[
        null,
        [],
        <String, Object?>{},
        {'trend_tags': null},
        {'trend_tags': 'wrong'},
        {
          'trend_tags': [
            null,
            {'tag': ' '},
          ],
        },
      ]) {
        adapter.respond = (_) => _response(body);
        await expectLater(
          repository.fetchTrendingTags(),
          throwsA(
            isA<AppFailure>().having(
              (error) => error.kind,
              'kind',
              AppFailureKind.invalidData,
            ),
          ),
        );
      }
    },
  );

  test(
    'requires a session and does not send unauthenticated requests',
    () async {
      sessions.current = null;
      await expectLater(
        repository.fetchTrendingTags(),
        throwsA(
          isA<AppFailure>().having(
            (error) => error.kind,
            'kind',
            AppFailureKind.authenticationRequired,
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test(
    'cancels before sending and while a topic response is pending',
    () async {
      await expectLater(
        repository.fetchTrendingTags(
          cancellation: CancellationSignal()..cancel(),
        ),
        throwsA(isA<RequestCancelled>()),
      );
      expect(adapter.requests, isEmpty);
      final response = Completer<ResponseBody>();
      final started = Completer<void>();
      adapter.respond = (_) {
        started.complete();
        return response.future;
      };
      final cancellation = CancellationSignal();
      final pending = repository.fetchTrendingTags(cancellation: cancellation);
      final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
      await started.future;
      cancellation.cancel();
      response.complete(_response({'trend_tags': []}));
      await assertion;
    },
  );

  test('rejects a response from an account that has been replaced', () async {
    final response = Completer<ResponseBody>();
    final started = Completer<void>();
    adapter.respond = (_) {
      started.complete();
      return response.future;
    };
    final pending = repository.fetchTrendingTags();
    final assertion = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await started.future;
    sessions.current = ApiSession(
      accountScope: 'synthetic-replacement',
      accountEpoch: 2,
      accessToken: 'synthetic-new-token',
    );
    response.complete(_response({'trend_tags': []}));
    await assertion;
  });

  test('demo topics share artwork data and deduplicate consistently', () async {
    final demo = DemoDiscoveryRepository();
    final tags = await demo.fetchTrendingTags();
    expect(tags.map((tag) => tag.name), ['夜景', '人物', '日常', '奇幻', '原创']);
    expect(tags.first.artwork!.id, 'night');
    expect(tags.first.artwork!.images.large!.scheme, 'asset');
    expect(() => tags.clear(), throwsUnsupportedError);
    await expectLater(
      demo.fetchTrendingTags(cancellation: CancellationSignal()..cancel()),
      throwsA(isA<RequestCancelled>()),
    );
  });
}

final class _SyntheticSessions implements ApiSessionSource {
  @override
  ApiSession? current = ApiSession(
    accountScope: 'synthetic-discovery',
    accountEpoch: 1,
    accessToken: 'synthetic-token',
  );
}

final class _SyntheticAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  FutureOr<ResponseBody> Function(RequestOptions) respond = (_) => _response({
    'trend_tags': [
      {
        'tag': '星空',
        'translated_name': 'Starry sky',
        'illust': {
          'id': 100000101,
          'title': '合成星空',
          'user': {'id': 200000101, 'name': '合成作者'},
          'image_urls': {'large': 'https://images.example.invalid/star.webp'},
        },
      },
    ],
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _response(Object? value) => ResponseBody.fromString(
  jsonEncode(value),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

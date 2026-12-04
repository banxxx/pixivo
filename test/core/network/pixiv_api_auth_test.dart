import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_retry_policy.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/core/network/pixiv_endpoint.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';

void main() {
  late _Sessions sessions;
  late _Adapter adapter;

  setUp(() {
    sessions = _Sessions();
    adapter = _Adapter();
  });

  PixivApiClient client({ApiRetryPolicy? retries}) {
    final result = PixivApiClient(
      sessions: sessions,
      adapter: adapter,
      baseUri: Uri.https('api.example.invalid'),
      retryPolicy: retries ?? ApiRetryPolicy(maxRetries: 0),
      wait: (_, _) async {},
    );
    addTearDown(result.close);
    return result;
  }

  test('rotation preserves account lifetime and rejects invalid updates', () {
    final session = sessions.current!;
    session.updateAccessToken('synthetic-rotated');
    expect(session.accountScope, 'synthetic-account');
    expect(session.accountEpoch, 1);
    expect(session.credentialRevision, 1);
    expect(session.authorizationHeader, 'Bearer synthetic-rotated');
    expect(session.toString(), isNot(contains('synthetic')));
    for (final invalid in ['', ' ', 'synthetic\r\ninjected']) {
      expect(() => session.updateAccessToken(invalid), throwsArgumentError);
    }
    expect(session.credentialRevision, 1);
    session.invalidate();
    expect(
      () => session.updateAccessToken('synthetic-late'),
      throwsA(isA<RequestCancelled>()),
    );
  });

  test('repository waits for session initialization before sending', () async {
    final initializing = Completer<ApiSession>();
    sessions.initializing = initializing.future;
    final transport = client();
    final repository = RemoteArtworkRepository(client: transport);
    adapter.respond = (_) => _response(200, {'illusts': [], 'next_url': null});
    final result = repository.fetchFeed(const FeedQuery.recommended());
    await sessions.acquiring.future;
    expect(adapter.requests, isEmpty);
    initializing.complete(sessions.current);
    expect((await result).items, isEmpty);
    expect(adapter.requests, hasLength(1));
  });

  test('one cancelled initialization waiter leaves others active', () async {
    final initializing = Completer<ApiSession>();
    sessions.initializing = initializing.future;
    final transport = client();
    final cancellation = CancellationSignal();
    final cancelled = expectLater(
      transport.acquireSession(cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    final other = transport.acquireSession();
    await sessions.acquiring.future;
    cancellation.cancel();
    await cancelled;
    initializing.complete(sessions.current);
    expect(await other, same(sessions.current));
  });

  test('closing cancels an initialization waiter immediately', () async {
    final initializing = Completer<ApiSession>();
    sessions.initializing = initializing.future;
    final transport = client();
    final pending = expectLater(
      transport.acquireSession(),
      throwsA(isA<RequestCancelled>()),
    );
    await sessions.acquiring.future;
    transport.close();
    await pending;
    initializing.completeError(const AppFailure(AppFailureKind.network));
    await Future<void>.delayed(Duration.zero);
  });

  test('initialization cannot return a replaced account handle', () async {
    final initializing = Completer<ApiSession>();
    sessions.initializing = initializing.future;
    final previous = sessions.current!;
    final transport = client();
    final result = expectLater(
      transport.acquireSession(),
      throwsA(isA<RequestCancelled>()),
    );
    await sessions.acquiring.future;
    sessions.current = _session(epoch: 2);
    initializing.complete(previous);
    await result;
    expect(adapter.requests, isEmpty);
  });

  test('GET refreshes once and replays the complete page URI', () async {
    final transport = client();
    final session = sessions.current!;
    final page = Uri.parse(
      'https://api.example.invalid/v1/illust/recommended'
      '?offset=0&opaque=a%2Bb+z&seed%5B%5D=1&seed%5B%5D=2',
    );
    adapter.respond = (request) => _response(
      request.headers['Authorization'] == 'Bearer synthetic-initial'
          ? 401
          : 200,
    );
    await transport.get(
      PixivEndpoint.recommended,
      session: session,
      pageUri: page,
    );
    expect(sessions.refreshCount, 1);
    expect(sessions.rejectCount, 0);
    expect(sessions.current, same(session));
    expect(session.accountEpoch, 1);
    expect(adapter.requests.map((request) => request.uri), [page, page]);
    expect(
      adapter.requests.last.headers['Authorization'],
      'Bearer synthetic-1',
    );
  });

  test('concurrent 401 responses share one credential rotation', () async {
    sessions.refreshGate = Completer<void>();
    final transport = client();
    final oldRequests = Completer<void>();
    var oldCount = 0;
    adapter.respond = (request) {
      if (request.headers['Authorization'] == 'Bearer synthetic-initial') {
        oldCount++;
        if (oldCount == 2) oldRequests.complete();
        return _response(401);
      }
      return _response(200);
    };
    final first = transport.get(
      PixivEndpoint.detail,
      session: sessions.current!,
    );
    final second = transport.get(
      PixivEndpoint.search,
      session: sessions.current!,
    );
    await oldRequests.future;
    await sessions.refreshStarted.future;
    sessions.refreshGate!.complete();
    await Future.wait([first, second]);
    expect(sessions.refreshCount, 1);
    expect(adapter.requests, hasLength(4));
  });

  test(
    'a late 401 from an old revision uses the already rotated token',
    () async {
      final transport = client();
      final delayed = Completer<ResponseBody>();
      final oldRequests = Completer<void>();
      var oldCount = 0;
      adapter.respond = (request) {
        if (request.headers['Authorization'] == 'Bearer synthetic-initial') {
          oldCount++;
          if (oldCount == 2) oldRequests.complete();
          if (request.uri.queryParameters['illust_id'] == 'late') {
            return delayed.future;
          }
          return _response(401);
        }
        return _response(200);
      };
      final late = transport.get(
        PixivEndpoint.detail,
        session: sessions.current!,
        query: {'illust_id': 'late'},
      );
      final first = transport.get(
        PixivEndpoint.detail,
        session: sessions.current!,
        query: {'illust_id': 'first'},
      );
      await oldRequests.future;
      await first;
      delayed.complete(_response(401));
      await late;
      expect(sessions.refreshCount, 1);
      expect(sessions.requestedRevisions, [0, 0]);
    },
  );

  test('a second 401 rejects the session without a third query', () async {
    final transport = client();
    adapter.respond = (_) => _response(401);
    final session = sessions.current!;
    await expectLater(
      transport.get(PixivEndpoint.detail, session: session),
      throwsA(_failure(AppFailureKind.authenticationRequired)),
    );
    expect(adapter.requests, hasLength(2));
    expect(sessions.refreshCount, 1);
    expect(sessions.rejectCount, 1);
    expect(sessions.current, isNull);
    expect(session.cancellation.isCancelled, isTrue);
  });

  test('permission failure leaves authentication unchanged', () async {
    final transport = client();
    adapter.respond = (_) => _response(403);
    await expectLater(
      transport.get(PixivEndpoint.detail, session: sessions.current!),
      throwsA(_failure(AppFailureKind.permissionDenied)),
    );
    expect(sessions.refreshCount, 0);
    expect(sessions.rejectCount, 0);
    expect(adapter.requests, hasLength(1));
  });

  test('POST 401 is returned without replay or global rejection', () async {
    final transport = client();
    adapter.respond = (_) => _response(401);
    final session = sessions.current!;
    await expectLater(
      transport.post(
        PixivEndpoint.addBookmark,
        session: session,
        form: {'illust_id': '100000001', 'restrict': 'public'},
      ),
      throwsA(_failure(AppFailureKind.authenticationRequired)),
    );
    expect(adapter.requests, hasLength(1));
    expect(sessions.refreshCount, 0);
    expect(sessions.rejectCount, 0);
    expect(sessions.current, same(session));
  });

  test('temporary refresh failure is returned without replay', () async {
    final transport = client();
    sessions.refreshFailure = const AppFailure(AppFailureKind.network);
    adapter.respond = (_) => _response(401);
    final session = sessions.current!;
    await expectLater(
      transport.get(PixivEndpoint.detail, session: session),
      throwsA(_failure(AppFailureKind.network)),
    );
    expect(adapter.requests, hasLength(1));
    expect(sessions.current, same(session));
    expect(session.credentialRevision, 0);
  });

  test('cancelling a refresh waiter preserves the other caller', () async {
    sessions.refreshGate = Completer<void>();
    final transport = client();
    adapter.respond = (request) => _response(
      request.headers['Authorization'] == 'Bearer synthetic-initial'
          ? 401
          : 200,
    );
    final cancellation = CancellationSignal();
    final cancelled = expectLater(
      transport.get(
        PixivEndpoint.detail,
        session: sessions.current!,
        cancellation: cancellation,
      ),
      throwsA(isA<RequestCancelled>()),
    );
    final other = transport.get(
      PixivEndpoint.search,
      session: sessions.current!,
    );
    await sessions.refreshStarted.future;
    cancellation.cancel();
    await cancelled;
    sessions.refreshGate!.complete();
    await other;
    expect(sessions.refreshCount, 1);
    expect(adapter.requests, hasLength(3));
  });

  test('logout cancels a blocked refresh wait without sending again', () async {
    sessions.refreshGate = Completer<void>();
    final transport = client();
    adapter.respond = (_) => _response(401);
    final session = sessions.current!;
    final cancelled = expectLater(
      transport.get(PixivEndpoint.detail, session: session),
      throwsA(isA<RequestCancelled>()),
    );
    await sessions.refreshStarted.future;
    sessions.current = null;
    session.invalidate();
    await cancelled;
    sessions.refreshGate!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(adapter.requests, hasLength(1));
    expect(sessions.current, isNull);
  });

  test(
    'closing cancels a blocked refresh wait without owning the refresh',
    () async {
      sessions.refreshGate = Completer<void>();
      final transport = client();
      adapter.respond = (_) => _response(401);
      final cancelled = expectLater(
        transport.get(PixivEndpoint.detail, session: sessions.current!),
        throwsA(isA<RequestCancelled>()),
      );
      await sessions.refreshStarted.future;
      transport.close();
      await cancelled;
      sessions.refreshGate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(adapter.requests, hasLength(1));
      expect(sessions.current!.credentialRevision, 1);
    },
  );

  test(
    'transient retry budget is shared across authentication replay',
    () async {
      final transport = client(retries: ApiRetryPolicy(maxRetries: 2));
      final statuses = [503, 401, 503, 503];
      adapter.respond = (_) => _response(statuses[adapter.requests.length - 1]);
      await expectLater(
        transport.get(PixivEndpoint.detail, session: sessions.current!),
        throwsA(_failure(AppFailureKind.serviceUnavailable)),
      );
      expect(adapter.requests, hasLength(4));
      expect(sessions.refreshCount, 1);
    },
  );

  test(
    'redirects retain the credential associated with their revision',
    () async {
      final transport = client();
      final session = sessions.current!;
      adapter.respond = (_) {
        switch (adapter.requests.length) {
          case 1:
            session.updateAccessToken('synthetic-external-rotation');
            return _response(302, {}, {
              'location': ['/v1/illust/detail?illust_id=redirected'],
            });
          case 2:
            return _response(401);
          default:
            return _response(200);
        }
      };
      await transport.get(
        PixivEndpoint.detail,
        session: session,
        query: {'illust_id': 'initial'},
      );
      expect(
        adapter.requests.map((request) => request.headers['Authorization']),
        [
          'Bearer synthetic-initial',
          'Bearer synthetic-initial',
          'Bearer synthetic-external-rotation',
        ],
      );
      expect(sessions.refreshCount, 0);
      expect(sessions.requestedRevisions, [0]);
      expect(adapter.requests.last.uri.queryParameters['illust_id'], 'initial');
    },
  );

  test('a repository cursor survives normal credential rotation', () async {
    final transport = client();
    final repository = RemoteArtworkRepository(client: transport);
    const nextUrl =
        'https://api.example.invalid/v1/illust/recommended?offset=4';
    adapter.respond = (request) {
      if (request.uri.hasQuery &&
          request.uri.queryParameters['offset'] == '4') {
        if (request.headers['Authorization'] == 'Bearer synthetic-initial') {
          return _response(401);
        }
        return _response(200, {'illusts': [], 'next_url': null});
      }
      return _response(200, {'illusts': [], 'next_url': nextUrl});
    };
    const query = FeedQuery.recommended();
    final first = await repository.fetchFeed(query);
    expect(first.nextCursor, isNotNull);
    final second = await repository.fetchFeed(query, cursor: first.nextCursor);
    expect(second.items, isEmpty);
    expect(second.nextCursor, isNull);
    expect(sessions.current!.accountEpoch, 1);
    expect(sessions.current!.credentialRevision, 1);
    expect(adapter.requests.last.uri.toString(), nextUrl);
  });
}

Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

ApiSession _session({int epoch = 1}) => ApiSession(
  accountScope: 'synthetic-account',
  accountEpoch: epoch,
  accessToken: 'synthetic-initial',
);

final class _Sessions implements RefreshingApiSessionSource {
  @override
  ApiSession? current = _session();

  Future<ApiSession>? initializing;
  final acquiring = Completer<void>();
  Completer<void>? refreshGate;
  final refreshStarted = Completer<void>();
  Future<void>? _refreshing;
  AppFailure? refreshFailure;
  int refreshCount = 0;
  int rejectCount = 0;
  final requestedRevisions = <int>[];

  @override
  Future<ApiSession> ensureSession() async {
    if (!acquiring.isCompleted) acquiring.complete();
    return await initializing ?? current!;
  }

  @override
  Future<void> refresh(ApiSession session, {required int rejectedRevision}) {
    requestedRevisions.add(rejectedRevision);
    if (session.credentialRevision != rejectedRevision) {
      return Future<void>.value();
    }
    return _refreshing ??= _rotate(session)
        .whenComplete(() => _refreshing = null);
  }

  Future<void> _rotate(ApiSession session) async {
    refreshCount++;
    if (!refreshStarted.isCompleted) refreshStarted.complete();
    await refreshGate?.future;
    if (!identical(current, session)) throw const RequestCancelled();
    final failure = refreshFailure;
    if (failure != null) throw failure;
    session.updateAccessToken('synthetic-$refreshCount');
  }

  @override
  Future<void> reject(
    ApiSession session, {
    required int rejectedRevision,
  }) async {
    if (session.credentialRevision != rejectedRevision) return;
    rejectCount++;
    current = null;
    session.invalidate();
  }
}

ResponseBody _response(
  int status, [
  Map<String, Object?> data = const {},
  Map<String, List<String>> headers = const {},
]) => ResponseBody.fromString(
  jsonEncode(data),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
    ...headers,
  },
);

final class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions) respond = (_) =>
      _response(200);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) await requestStream.drain<void>();
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

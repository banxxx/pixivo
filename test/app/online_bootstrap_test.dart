import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/snapshot_artwork_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_repository.dart';
import 'package:pixivo/features/auth/data/pixiv_oauth_client.dart';
import 'package:pixivo/features/auth/domain/auth_browser.dart';

import '../support/auth_fakes.dart';

void main() {
  testWidgets(
    'online composition authorizes, browses remote works and clears them on logout',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const configuration = PixivAuthConfiguration(
        clientId: 'synthetic-client-id',
        clientSecret: 'synthetic-client-secret',
        userAgent: 'SyntheticPixivo/1.0',
      );
      final browser = _SyntheticBrowser();
      final storage = MemorySessionStore();
      final oauth = _SyntheticAdapter((request) {
        expect(request.method, 'POST');
        expect(request.uri, configuration.tokenEndpoint);
        return {
          'access_token': 'synthetic-online-access',
          'refresh_token': 'synthetic-online-refresh',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': {'id': 200000001},
        };
      });
      final metadata = _SyntheticAdapter((request) {
        expect(
          request.headers['Authorization'],
          'Bearer synthetic-online-access',
        );
        const artwork = {
          'id': 100000001,
          'title': '在线装配合成作品',
          'type': 'illust',
          'is_bookmarked': false,
          'user': {'id': 300000001, 'name': '合成作者'},
        };
        return switch (request.uri.path) {
          '/v1/illust/recommended' => {
            'illusts': [artwork],
            'next_url': null,
          },
          '/v1/illust/detail' => {'illust': artwork},
          '/v2/illust/related' => {'illusts': [], 'next_url': null},
          '/v1/user/detail' => {
            'user': {'id': 200000001, 'name': '合成观看者', 'is_followed': false},
            'profile': {
              'total_illusts': 0,
              'total_manga': 0,
              'total_illust_bookmarks_public': 0,
            },
          },
          _ => throw StateError('Unexpected synthetic API endpoint.'),
        };
      });
      final container = ProviderContainer(
        overrides: [
          ...onlineAppOverrides,
          pixivAuthConfigurationProvider.overrideWithValue(configuration),
          authBrowserProvider.overrideWithValue(browser),
          sessionStoreProvider.overrideWithValue(storage),
          pixivOAuthClientProvider.overrideWith((ref) {
            final client = PixivOAuthClient(
              configuration: ref.watch(pixivAuthConfigurationProvider),
              adapter: oauth,
            );
            ref.onDispose(client.close);
            return client;
          }),
          pixivApiClientProvider.overrideWith((ref) {
            final client = PixivApiClient(
              sessions: ref.watch(apiSessionSourceProvider),
              baseUri: Uri.https('api.example.invalid'),
              adapter: metadata,
            );
            ref.onDispose(client.close);
            return client;
          }),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(browser.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PixivoApp(),
        ),
      );
      await _pumpUntil(
        tester,
        () =>
            find
                .byKey(const ValueKey('welcome-sign-in'))
                .evaluate()
                .isNotEmpty &&
            !container.read(authStateProvider).isBusy,
      );
      expect(metadata.requests, isEmpty);
      expect(oauth.requests, isEmpty);
      expect(
        container.read(authRepositoryProvider),
        isA<PixivAuthRepository>(),
      );
      expect(
        container.read(artworkRepositoryProvider),
        isA<SnapshotArtworkRepository>(),
      );

      await tester.tap(find.byKey(const ValueKey('welcome-sign-in')));
      await _pumpUntil(
        tester,
        () => container.read(authStateProvider).phase == AuthPhase.signedIn,
      );
      await tester.pumpAndSettle();
      expect(browser.requests, hasLength(1));
      expect(
        browser.requests.single.queryParameters['code_challenge_method'],
        'S256',
      );
      expect(browser.callbackScheme, 'pixiv');
      expect(oauth.requests, hasLength(1));
      expect(storage.writes, hasLength(1));
      expect(storage.value?.accessToken, 'synthetic-online-access');
      expect(storage.value?.refreshToken, 'synthetic-online-refresh');
      expect(storage.value?.accountId, '200000001');

      await _pumpUntil(
        tester,
        () => find.text('在线装配合成作品').evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      expect(find.text('登录后查看作品'), findsNothing);
      await tester.tap(find.text('在线装配合成作品'));
      await _pumpUntil(
        tester,
        () => find.byTooltip('看图设置').evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      expect(
        metadata.requests.map((request) => request.uri.path),
        containsAll([
          '/v1/illust/recommended',
          '/v1/illust/detail',
          '/v2/illust/related',
        ]),
      );
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
      await tester.pumpAndSettle();
      expect(find.text('合成观看者'), findsOneWidget);
      await tester.tap(find.byTooltip('设置'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('账号与安全'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('退出登录'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await _pumpUntil(
        tester,
        () => container.read(authStateProvider).phase == AuthPhase.signedOut,
      );
      expect(storage.value, isNull);
      expect(container.read(authSessionManagerProvider)?.current, isNull);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('浏览推荐'), findsOneWidget);
      await tester.tap(find.text('浏览推荐'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-navigation-0')));
      await _pumpUntil(
        tester,
        () => find.text('登录后查看作品').evaluate().isNotEmpty,
      );
      expect(find.text('在线装配合成作品'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() ready) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 20));
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
  }
  fail('The synthetic online flow did not reach its next visible state.');
}

final class _SyntheticBrowser implements AuthBrowser {
  final requests = <Uri>[];
  String? callbackScheme;

  @override
  Future<Uri?> authorize(
    Uri authorizationUri, {
    required String callbackScheme,
    required CancellationSignal cancellation,
  }) async {
    cancellation.throwIfCancelled();
    requests.add(authorizationUri);
    this.callbackScheme = callbackScheme;
    return Uri.parse('pixiv://account/login?code=synthetic-code');
  }

  @override
  void dispose() {}
}

final class _SyntheticAdapter implements HttpClientAdapter {
  _SyntheticAdapter(this.respond);
  final Map<String, Object?> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(respond(options)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

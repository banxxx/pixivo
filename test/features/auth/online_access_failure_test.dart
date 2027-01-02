import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';
import 'package:pixivo/features/artists/presentation/artist_failure_message.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_feed_view.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';
import 'package:pixivo/features/auth/data/pixiv_oauth_client.dart';
import 'package:pixivo/features/comments/presentation/comment_labels.dart';
import 'package:pixivo/features/manga/presentation/manga_labels.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/novels/presentation/novel_widgets.dart';
import 'package:pixivo/features/search/presentation/search_failure.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/shared/widgets/reading_recovery.dart';

import '../../support/auth_fakes.dart';

void main() {
  final l = defaultAppStrings;
  const missing = AppFailure(
    AppFailureKind.permissionDenied,
    authReason: AuthFailureReason.client,
  );
  const refused = AppFailure(
    AppFailureKind.permissionDenied,
    authReason: AuthFailureReason.http,
    httpStatus: 403,
  );
  const restricted = AppFailure(AppFailureKind.permissionDenied);

  test(
    'a restored session needs client configuration before a feed GET',
    () async {
      final now = DateTime.utc(2026, 12, 4);
      final adapter = _ForbiddenAdapter();
      final oauth = PixivOAuthClient(
        configuration: const PixivAuthConfiguration(
          clientId: '',
          clientSecret: '',
        ),
        adapter: adapter,
      );
      addTearDown(oauth.close);
      final store = MemorySessionStore(
        value: syntheticSessionRecord(expiresAt: now),
      );
      final sessions = AuthSessionManager(
        store: store,
        now: () => now,
        repository: SyntheticAuthRepository(
          authorizationAvailable: false,
          onRefresh: (previous, signal) =>
              oauth.refresh(previous, cancellation: signal),
        ),
      );
      addTearDown(sessions.dispose);
      final api = PixivApiClient(sessions: sessions, adapter: adapter);
      addTearDown(api.close);
      final source = RemoteArtworkRepository(client: api);
      await expectLater(
        source.fetchFeed(const FeedQuery.recommended()),
        throwsA(
          isA<AppFailure>().having(
            l.authorizationRejection,
            'message',
            l.authClientRejected,
          ),
        ),
      );
      expect(sessions.state.authFailureCode, 'REFRESH-CLIENT');
      expect(store.value, isNotNull);
      expect(adapter.calls, 0);
    },
  );

  test('a 403 from the feed itself stays a content denial', () async {
    final adapter = _ForbiddenAdapter();
    final sessions = AuthSessionManager(
      store: MemorySessionStore(value: syntheticSessionRecord()),
      now: () => DateTime.utc(2026, 12, 4),
      repository: SyntheticAuthRepository(),
    );
    addTearDown(sessions.dispose);
    final api = PixivApiClient(sessions: sessions, adapter: adapter);
    addTearDown(api.close);
    await expectLater(
      RemoteArtworkRepository(client: api)
          .fetchFeed(const FeedQuery.recommended()),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.isContentUnavailable, 'content', true)
            .having((e) => e.kind, 'kind', AppFailureKind.permissionDenied),
      ),
    );
    expect(adapter.calls, 1);
  });

  for (final (error, text) in [
    (missing, l.authClientRejected),
    (refused, l.authRequestRejected),
    (restricted, l.mangaLabelsMangaFailureLabel),
  ]) {
    testWidgets('feed, search and readers distinguish ${error.authReason}', (
      tester,
    ) async {
      expect(mangaFailureLabel(error), text);
      expect(novelFailureLabel(error), text);
      for (final widget in [
        CustomScrollView(
          slivers: [
            ArtworkFeedSliver(
              state: ArtworkFeedState(initialError: error),
              onRefresh: () async {},
              onLoadMore: ({bool automatic = false}) async {},
            ),
          ],
        ),
        SearchFailure(error: error, onRetry: () {}, title: 'Search'),
        ReadingRecovery(error: error, onRetry: () {}),
        if (error != restricted) ...[
          ArtistFailureMessage(error: error, onRetry: () {}),
          NovelDetailFailure(error: error, retry: () {}, id: '101'),
        ],
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(home: Scaffold(body: widget)),
          ),
        );
        expect(
          find.text(text),
          findsOneWidget,
          reason: widget.runtimeType.toString(),
        );
        expect(tester.takeException(), isNull);
      }
      if (error != restricted) expect(commentFailureLabel(error), text);
    });
  }
}

final class _ForbiddenAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString('{}', 403);
  }

  @override
  void close({bool force = false}) {}
}

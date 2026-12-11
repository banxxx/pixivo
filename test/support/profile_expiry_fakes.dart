import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/auth/presentation/login_recovery_feedback_host.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/settings/presentation/interaction_feedback_host.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'auth_fakes.dart';
import 'content_fakes.dart';
import 'download_management_fakes.dart';
import 'history_design_fakes.dart';
import 'image_loading.dart';
import 'main_discovery_fakes.dart';
import 'viewer_fakes.dart';

const profileExpiryIdentity = 'synthetic-account';

class ProfileExpiryArtists implements ArtistRepository {
  final calls = <String>[], cancellations = <CancellationSignal?>[];
  Completer<ArtistDetail>? pending;
  AppFailure? failure;
  ArtistDetail detail(String id) => ArtistDetail(
    artist: Artist(id: id, name: '合成个人资料'),
    publicBookmarkCount: 18,
    followingCount: 8,
  );
  @override
  Future<ArtistDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    calls.add(id);
    cancellations.add(cancellation);
    if (failure case final error?) throw error;
    return pending == null ? detail(id) : pending!.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected synthetic artist operation');
}

/// Real account lifecycle and router. Data, files and platform actions are
/// synthetic in-memory implementations; images are bundled assets only.
class ProfileExpiryFixture {
  ProfileExpiryFixture({
    bool signedIn = false,
    MemorySessionStore? store,
    SyntheticAuthRepository? repository,
  }) : store =
           store ??
           MemorySessionStore(
             accounts: SessionCollection(
               accounts: [
                 StoredAccount(
                   id: profileExpiryIdentity,
                   session: signedIn ? syntheticSessionRecord() : null,
                 ),
               ],
               activeId: profileExpiryIdentity,
             ),
           ),
       repository = repository ?? SyntheticAuthRepository();
  final MemorySessionStore store;
  final SyntheticAuthRepository repository;
  final artists = ProfileExpiryArtists();
  final images = ViewerImages();
  final localHistory = HistoryDesignRepository(count: 1);
  final privateHistory = HistoryDesignRepository(count: 0)
    ..browsing.add(historyEntry(91));
  final localDownloads = ManagementFixture();
  final privateDownloads = ManagementFixture();
  late AuthSessionManager manager;
  late ProviderContainer container;
  late GoRouter router;
  String get route => router.state.uri.path;

  Future<void> mount(
    WidgetTester t, {
    bool dark = false,
    bool large = false,
    bool reduce = false,
    GlobalKey? captureKey,
    bool settle = true,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    manager = AuthSessionManager(
      repository: repository,
      store: store,
      now: () => DateTime.utc(2026, 12, 4),
    );
    await manager.initialize();
    localDownloads.seed([
      managementJob('local', DownloadPageStatus.completed, title: '合成本机文件'),
    ]);
    privateDownloads.seed([
      managementJob('private', DownloadPageStatus.completed, title: '合成账号文件'),
    ]);
    container = ProviderContainer(
      overrides: [
        appDataModeProvider.overrideWithValue(AppDataMode.online),
        authSessionManagerProvider.overrideWithValue(manager),
        artworkAccountScopeProvider.overrideWith((ref) {
          final state = ref.watch(authStateProvider);
          return ArtworkAccountScope(
            accountScope: state.accountScope,
            accountEpoch: state.accountEpoch,
          );
        }),
        artistRepositoryProvider.overrideWithValue(artists),
        imageCacheServiceProvider.overrideWithValue(images),
        artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
        discoveryRepositoryProvider.overrideWithValue(MainTags()),
        contentControlsRepositoryProvider.overrideWithValue(
          SyntheticContentControls(),
        ),
        historyRepositoryProvider.overrideWith(
          (ref) =>
              ref.watch(artworkAccountScopeProvider).accountScope ==
                  'signed-out'
              ? localHistory
              : privateHistory,
        ),
        historyClockProvider.overrideWithValue(() => historyNow),
        downloadManagerProvider.overrideWith(
          (ref) =>
              ref.watch(artworkAccountScopeProvider).accountScope ==
                  'signed-out'
              ? localDownloads.manager
              : privateDownloads.manager,
        ),
      ],
    );
    router = container.read(appRouterProvider)..go('/profile');
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(large ? 2 : 1),
                disableAnimations: reduce,
              ),
              child: InteractionFeedbackHost(
                child: LoginRecoveryFeedbackHost(
                  location: () => route,
                  child: child!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await settleImageWidgets(t);
  }

  Future<void> expire(WidgetTester t) async {
    final syntheticSession = manager.current!;
    await manager.reject(
      syntheticSession,
      rejectedRevision: syntheticSession.credentialRevision,
    );
    await settleImageWidgets(t);
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    container.dispose();
    manager.dispose();
    var done = false;
    final closing = Future.wait([
      localDownloads.manager.close(),
      privateDownloads.manager.close(),
    ]).whenComplete(() => done = true);
    for (var i = 0; i < 40 && !done; i++) {
      await t.pump(const Duration(milliseconds: 1));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(done, isTrue);
    await closing;
    t.view.reset();
  }
}

Future<void> profileTap(
  WidgetTester t,
  String name, {
  bool settle = true,
}) async {
  final target = find.byKey(ValueKey(name));
  await t.ensureVisible(target);
  await t.pump();
  await t.tap(target);
  if (settle) {
    await settleImageWidgets(t);
  } else {
    await t.pump();
  }
}

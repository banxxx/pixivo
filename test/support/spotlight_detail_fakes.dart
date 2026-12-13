import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/spotlights/application/spotlight_detail_providers.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/spotlights/domain/spotlight_link_actions.dart';
import 'package:pixivo/features/spotlights/presentation/spotlight_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'manga_series_fakes.dart' show seriesArtwork;
import 'novel_detail_fakes.dart' show DetailImages;
import 'image_loading.dart';

const spotId = '920100';
const spotTitle = '月光与银色：合成插画特辑';
const spotBody = '银色的发丝、月光与金属质感。在合成画面里寻找夜色的微光。\n\n本文只用于本机界面验证。';
SpotlightArticle spotArticle({
  String id = spotId,
  bool metadata = true,
  bool works = true,
  bool body = true,
  String? url,
}) => SpotlightArticle(
  id: id,
  title: spotTitle,
  url: Uri.parse(url ?? 'https://www.pixivision.net/zh/a/$id'),
  thumbnail: metadata
      ? Uri.parse('https://synthetic.invalid/spotlight.png')
      : null,
  publishedAt: metadata ? DateTime.utc(2026, 11, 28) : null,
  category: metadata ? '插画' : '',
  body: body ? spotBody : null,
  relatedArtworkIds: works ? ['860001', '860002', '860003', '860004'] : [],
);

class SpotRemote implements SpotlightRepository {
  List<SpotlightArticle> articles = [spotArticle()];
  int calls = 0;
  bool fail = false;
  Completer<PageResult<SpotlightArticle>>? gate;
  CancellationSignal? lastSignal;
  @override
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    lastSignal = cancellation;
    if (gate != null) return gate!.future;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return PageResult(items: articles);
  }
}

class SpotWorks extends DemoArtworkRepository {
  SpotWorks()
    : super(
        details: [
          for (var i = 1; i <= 4; i++) ArtworkDetail(artwork: seriesArtwork(i)),
        ],
      );
  final requested = <String>[];
  final failing = <String>{};
  Completer<ArtworkDetail>? gate;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    requested.add(id);
    if (gate != null) return gate!.future;
    if (failing.contains(id)) throw const AppFailure(AppFailureKind.network);
    return super.getDetail(id, cancellation: cancellation);
  }
}

class SpotLinks implements SpotlightLinkActions {
  final calls = <String>[];
  final uris = <Uri>[];
  bool fail = false, opened = true;
  SpotlightLinkResult outcome = SpotlightLinkResult.shared;
  SpotlightShareOrigin? origin;
  Completer<bool>? openGate;
  Completer<void>? copyGate;
  Completer<SpotlightLinkResult>? shareGate;
  @override
  Future<bool> open(String id, Uri uri) async {
    calls.add('open:$id');
    uris.add(uri);
    if (openGate != null) return openGate!.future;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return opened;
  }

  @override
  Future<void> copy(String id, Uri uri) async {
    calls.add('copy:$id');
    uris.add(uri);
    if (copyGate != null) return copyGate!.future;
    if (fail) throw const AppFailure(AppFailureKind.network);
  }

  @override
  Future<SpotlightLinkResult> share(
    String id,
    Uri uri, {
    required SpotlightShareOrigin origin,
  }) async {
    calls.add('share:$id');
    uris.add(uri);
    this.origin = origin;
    if (shareGate != null) return shareGate!.future;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return outcome;
  }
}

class SpotFixture {
  SpotFixture({SpotRemote? remote, SpotWorks? works, SpotLinks? links})
    : remote = remote ?? SpotRemote(),
      works = works ?? SpotWorks(),
      links = links ?? SpotLinks();
  SpotRemote remote;
  SpotWorks works;
  SpotLinks links;
  final images = DetailImages();
  String? user = 'synthetic-user';
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    String id = spotId,
    SpotlightArticle? seed,
    bool withSeed = true,
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        spotlightRepositoryProvider.overrideWith((ref) => remote),
        artworkRepositoryProvider.overrideWith((ref) => works),
        spotlightLinksProvider.overrideWith((ref) => links),
        imageCacheServiceProvider.overrideWithValue(images),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
      ],
    );
    router = GoRouter(
      initialLocation: '/spotlights/$id',
      routes: [
        GoRoute(
          path: '/spotlights/:id',
          builder: (_, s) => SpotlightDetailPage(
            id: s.pathParameters['id']!,
            article: withSeed ? (seed ?? spotArticle()) : null,
          ),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, s) =>
              Scaffold(body: Text('work:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/discover',
          builder: (_, s) => const Scaffold(body: Text('synthetic discovery')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: dark ? AppTheme.dark : AppTheme.light,
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (c, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(large ? 2 : 1),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (remote.gate != null || works.gate != null) {
      await t.pump();
      await t.pump();
    } else {
      await settleImageWidgets(t);
    }
  }

  void change(String kind) {
    switch (kind) {
      case 'account':
        epoch++;
        container.invalidate(artworkAccountScopeProvider);
      case 'user':
        user = 'synthetic-other';
        container.invalidate(currentUserIdProvider);
      case 'repository':
        remote = SpotRemote();
        container.invalidate(spotlightRepositoryProvider);
      case 'artworks':
        works = SpotWorks();
        container.invalidate(artworkRepositoryProvider);
      case 'links':
        links = SpotLinks();
        container.invalidate(spotlightLinksProvider);
    }
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
  }
}

Finder spotKey(String key) => find.byKey(ValueKey(key));
Future<void> spotTap(WidgetTester t, String key) async {
  await t.ensureVisible(spotKey(key));
  await t.tap(spotKey(key));
  await settleImageWidgets(t);
}

Future<SpotFixture> mountSpot(
  WidgetTester t, {
  SpotFixture? fixture,
  SpotlightArticle? seed,
  String id = spotId,
  bool withSeed = true,
  bool large = false,
}) async {
  final f = fixture ?? SpotFixture();
  await f.mount(t, seed: seed, id: id, withSeed: withSeed, large: large);
  addTearDown(() => f.dispose(t));
  return f;
}

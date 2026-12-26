import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_link_actions.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_content_actions_provider.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/official_content_actions.dart';
import 'package:pixivo/features/content_control/presentation/content_report_sheet.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';

import 'content_fakes.dart';
import 'detail_fakes.dart';
import 'main_discovery_fakes.dart' show MainTags;
import 'viewer_fakes.dart';

class ContentActionsRepository extends DetailRepository {
  ContentActionsRepository(super.work);
  AppFailureKind? detailFailure;
  int detailReads = 0;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    detailReads++;
    if (detailFailure != null) throw AppFailure(detailFailure!);
    return super.getDetail(id, cancellation: cancellation);
  }
}

class ContentReportRecorder implements OfficialContentActions {
  final calls = <(String, String)>[];
  Completer<bool>? pending;
  bool opened = true;
  @override
  Future<bool> openArtworkForReport(String id) async {
    calls.add(('artwork', id));
    return pending == null ? opened : await pending!.future;
  }

  @override
  Future<bool> openArtistForReport(String id) async {
    calls.add(('artist', id));
    return pending == null ? opened : await pending!.future;
  }
}

class ContentLinksRecorder implements ArtworkLinkActions {
  final calls = <String>[];
  Completer<bool>? pending;
  bool opened = true;
  @override
  Future<void> copyLink(String id) async => throw UnsupportedError('not used');
  @override
  Future<bool> open(String id) async {
    calls.add(id);
    return pending == null ? opened : await pending!.future;
  }
}

/// Every platform/identity/data dependency is synthetic or memory-only.
class ContentActionsFixture {
  ContentActionsFixture({bool sensitive = false, ArtworkDetail? work}) {
    detail = work ?? detailWork(gated: sensitive);
    repository = ContentActionsRepository(detail);
    activeRepository = repository;
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWith((ref) => activeRepository),
        discoveryRepositoryProvider.overrideWithValue(MainTags()),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(artworks: [detail.artwork]),
        ),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        currentUserIdProvider.overrideWithValue('100000099'),
        contentControlsRepositoryProvider.overrideWith((ref) => activeLocal),
        accountContentRepositoryProvider.overrideWithValue(account),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        officialContentActionsProvider.overrideWith((ref) => activeReports),
        artworkLinkActionsProvider.overrideWith((ref) => activeLinks),
        appPreferencesRepositoryProvider.overrideWithValue(DetailPreferences()),
        imageCacheServiceProvider.overrideWithValue(images),
      ],
    );
  }
  late final ArtworkDetail detail;
  late final ContentActionsRepository repository;
  late ContentActionsRepository activeRepository;
  final local = SyntheticContentControls();
  late SyntheticContentControls activeLocal = local;
  final account = SyntheticAccountContent();
  final mute = SyntheticOfficialMute();
  final reports = ContentReportRecorder();
  late ContentReportRecorder activeReports = reports;
  final links = ContentLinksRecorder();
  late ContentLinksRecorder activeLinks = links;
  final images = ViewerImages();
  late final ProviderContainer container;
  Future<void> mount(
    WidgetTester tester, {
    String? route,
    GlobalKey? captureKey,
  }) async {
    container
        .read(appRouterProvider)
        .go(route ?? '/artworks/${detail.artwork.id}');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
      ),
    );
    await settleViewer(tester);
  }

  Future<void> sheet(WidgetTester tester, {bool artist = true}) async {
    final context = tester.element(find.byType(Scaffold).last);
    unawaited(
      showContentReportSheet(
        context,
        artist: artist ? detail.artwork.artist : null,
        artwork: artist ? null : detail.artwork,
      ),
    );
    await settleViewer(tester);
  }

  void dispose() => container.dispose();
}

void contentViewport(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

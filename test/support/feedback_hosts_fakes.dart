import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_link_actions.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/novels/application/novel_tag_job.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

import 'novel_tags_fakes.dart';
import 'image_loading.dart';
import 'ugoira_player_fakes.dart';

final feedbackArtwork = ArtworkDetail(
  artwork: Artwork(
    id: '900065',
    title: '合成逐帧作品',
    artist: demoUgoiraDetail.artwork.artist,
    images: demoUgoiraDetail.artwork.images,
    kind: ArtworkKind.ugoira,
    isBookmarked: false,
    pageCount: 1,
  ),
);

class FeedbackPlayerRepository extends DemoArtworkRepository {
  FeedbackPlayerRepository() : super(details: [feedbackArtwork]);
  AppFailure? failure;
  Completer<void>? gate;
  int writes = 0;
  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    writes++;
    await gate?.future;
    cancellation?.throwIfCancelled();
    if (failure != null) throw failure!;
    return super.addBookmark(
      artworkId,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
  }
}

class FeedbackLinks implements ArtworkLinkActions {
  int copies = 0;
  Completer<void>? gate;
  @override
  Future<void> copyLink(String artworkId) async {
    copies++;
    await gate?.future;
  }

  @override
  Future<bool> open(String artworkId) async => false;
}

Future<PlayerFixture> feedbackPlayer(
  WidgetTester t, {
  Size size = const Size(390, 844),
  double scale = 1,
  GlobalKey? captureKey,
  FeedbackPlayerRepository? repository,
  FeedbackLinks? links,
}) async {
  final fixture = PlayerFixture(artworkId: '900065', links: links)
    ..artwork = repository ?? FeedbackPlayerRepository();
  addTearDown(() => fixture.dispose(t));
  await fixture.mount(t, size: size, scale: scale, captureKey: captureKey);
  return fixture;
}

Future<void> playerNotice(WidgetTester t, {String message = '合成操作已完成'}) async {
  presentAppActionFeedback(
    ScaffoldMessenger.of(t.element(playerKey('ugoira-play'))),
    appActionFeedback(message: message),
  );
  await playerPump(t);
}

Future<void> completeTag(
  WidgetTester t,
  TagFixture fixture, {
  String tag = '银月',
  BookmarkVisibility visibility = BookmarkVisibility.public,
  int count = 2,
}) async {
  fixture.container.read(contentControlsProvider);
  await settleImageWidgets(t);
  final controller = fixture.container.read(novelTagJobProvider.notifier);
  expect(
    await controller.prepare(
      tag,
      visibility,
      fixture.remote.rows.take(count).toList(),
    ),
    true,
    reason:
        'Synthetic preflight: ${fixture.container.read(novelTagJobProvider).errors}',
  );
  await controller.commit();
  await settleImageWidgets(t);
}

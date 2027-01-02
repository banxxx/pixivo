import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'content_fakes.dart';

const _query = CommentQuery('100000001');

/// Real application routes, synthetic metadata, memory-only state and no sockets.
void registerContentFlowTests() {
  testWidgets(
    'comments and replies preserve independent drafts and reconcile lost responses',
    (tester) async {
      final comments = SyntheticComments();
      comments.items[_query] = const [
        Comment(
          id: '900',
          author: Artist(id: '200000009', name: '合成读者'),
          text: '合成首条评论',
          hasReplies: true,
        ),
      ];
      final container = await _mount(tester, comments);
      final router = container.read(appRouterProvider);
      router.push('/artworks/100000001');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('artwork-comments-100000001')),
      );
      await tester.tap(
        find.byKey(const ValueKey('artwork-comments-100000001')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        '主评论草稿',
      );
      await tester.pump();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comment-replies-900')));
      await tester.pumpAndSettle();
      expect(find.text('评论回复'), findsOneWidget);
      comments.writeFailure = AppFailureKind.timeout;
      comments.commitBeforeFailure = true;
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        '合成回复',
      );
      await tester.pump();
      await tester.tap(find.text('发送回复'));
      await tester.pumpAndSettle();
      expect(find.text('评论已发送'), findsOneWidget);
      expect(comments.writes, 1);
      expect(
        comments
            .items[const CommentQuery('100000001', parentId: '900')]
            ?.single
            .text,
        '合成回复',
      );
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '主评论草稿',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'detail hiding, rule undo and account restriction work through application routes',
    (tester) async {
      final container = await _mount(tester, SyntheticComments());
      final router = container.read(appRouterProvider);
      router.push('/artworks/100000001');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('内容操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('本地隐藏此作品'));
      await tester.pumpAndSettle();
      expect(find.text('已本地屏蔽'), findsWidgets);
      expect(container.read(contentControlsProvider).value.rules, hasLength(1));
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(container.read(contentControlsProvider).value.rules, isEmpty);
      await tester.tap(find.byKey(const ValueKey('content-report-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('内容操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('本地隐藏此作品'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('content-report-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('content-reveal-100000001')).first,
      );
      await tester.pumpAndSettle();
      router.push('/settings/content');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('account-restricted-mode')),
      );
      await tester.tap(find.byKey(const ValueKey('account-restricted-mode')));
      await tester.pumpAndSettle();
      expect(
        container.read(accountContentProvider).value?.restrictedMode,
        isTrue,
      );
      await tester.ensureVisible(find.text('屏蔽管理'));
      await tester.tap(find.text('屏蔽管理'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('解除'));
      await tester.pumpAndSettle();
      expect(container.read(contentControlsProvider).value.rules, isEmpty);
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      expect(
        container.read(contentControlsProvider).value.rules.single.kind,
        HiddenContentKind.artwork,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  SyntheticComments comments,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final detail = ArtworkDetail(
    artwork: Artwork(
      id: '100000001',
      title: '合成流程作品',
      artist: const Artist(id: '200000009', name: '合成作者'),
      images: const ImageVariants(),
    ),
  );
  final container = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(details: [detail]),
      ),
      currentUserIdProvider.overrideWithValue('200000001'),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(artworks: [detail.artwork]),
      ),
      commentRepositoryProvider.overrideWithValue(comments),
      contentControlsRepositoryProvider.overrideWithValue(
        SyntheticContentControls(),
      ),
      accountContentRepositoryProvider.overrideWithValue(
        SyntheticAccountContent(),
      ),
      officialMuteRepositoryProvider.overrideWithValue(SyntheticOfficialMute()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

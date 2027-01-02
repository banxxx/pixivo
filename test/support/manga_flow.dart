import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'image_loading.dart';
import 'manga_fakes.dart';

Future<ProviderContainer> mountMangaApp(
  WidgetTester tester, {
  FakeMangaRepository? remote,
  FakeMangaReadingRepository? local,
  List<ArtworkDetail>? details,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artistRepositoryProvider.overrideWithValue(DemoArtistRepository()),
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(details: details ?? demoMangaDetails),
      ),
      mangaRepositoryProvider.overrideWithValue(
        remote ?? FakeMangaRepository(),
      ),
      mangaReadingRepositoryProvider.overrideWithValue(
        local ?? FakeMangaReadingRepository(),
      ),
      currentUserIdProvider.overrideWithValue('synthetic-reader'),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  return container;
}

Future<void> revealMangaControls(WidgetTester tester) async {
  if (find.byKey(const ValueKey('manga-next')).evaluate().isEmpty) {
    await tester.tapAt(
      Offset(
        tester.view.physicalSize.width / 2,
        tester.view.physicalSize.height / 2,
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await settleImageWidgets(tester);
  }
}

void registerMangaFlowTests() {
  testWidgets(
    'detail reader and local continue entry restore the same logical page',
    (tester) async {
      final local = FakeMangaReadingRepository();
      final container = await mountMangaApp(tester, local: local);
      final router = container.read(appRouterProvider);
      router.push('/artworks/demo-chapter-1');
      await settleImageWidgets(tester);
      final read = find.byKey(const ValueKey('artwork-read-demo-chapter-1'));
      await tester.ensureVisible(read);
      await settleImageWidgets(tester);
      await tester.tap(read);
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('1 / 4'), findsOneWidget);
      await tester.tap(find.byTooltip('下一页'));
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('2 / 4'), findsOneWidget);
      router.pop();
      await settleImageWidgets(tester);
      expect(local.library.entries.single.pageIndex, 1);
      router.push('/reading');
      await settleImageWidgets(tester);
      await tester.tap(
        find.byKey(const ValueKey('manga-continue-demo-chapter-1')),
      );
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('2 / 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reader reverses swipe direction and retains page when switching mode',
    (tester) async {
      final container = await mountMangaApp(tester);
      container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      await tester.drag(find.byType(PhotoViewGallery), const Offset(300, 0));
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('2 / 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('manga-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('左向右').last);
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('manga-sheet-close')));
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('2 / 4'), findsOneWidget);
      await tester.drag(find.byType(PhotoViewGallery), const Offset(-300, 0));
      await settleImageWidgets(tester);
      expect(find.text('3 / 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('manga-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('连续滚动').last);
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('manga-sheet-close')));
      await settleImageWidgets(tester);
      expect(find.text('3 / 4'), findsOneWidget);
      expect(
        container.read(mangaReadingProvider).library!.preferences.mode,
        MangaReadingMode.continuous,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reader page input rejects invalid values and missing page is explicit',
    (tester) async {
      final original = demoMangaDetails.first;
      final detail = ArtworkDetail(
        artwork: original.artwork,
        pages: [original.pages[0], original.pages[2], original.pages[3]],
      );
      final container = await mountMangaApp(tester, details: [detail]);
      container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      await tester.tap(find.byKey(const ValueKey('manga-page-jump')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('manga-page-input')),
        '99',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('manga-jump-submit')),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('请输入 1–4 范围内的页码'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('manga-page-input')),
        '2',
      );
      await tester.pump();
      await tester.tap(find.text('跳转'));
      await settleImageWidgets(tester);
      expect(find.text('第 2 页暂无图片资源'), findsOneWidget);
      await revealMangaControls(tester);
      expect(find.text('2 / 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'series watch state syncs shelf while local progress remains independent',
    (tester) async {
      final container = await mountMangaApp(tester);
      final router = container.read(appRouterProvider);
      router.push('/manga/series/demo-manga');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('manga-watch-demo-manga')));
      await settleImageWidgets(tester);
      expect(find.text('已追更'), findsOneWidget);
      router.push('/reading');
      await settleImageWidgets(tester);
      await tester.tap(find.text('漫画追更'));
      await settleImageWidgets(tester);
      expect(
        find.byKey(const ValueKey('manga-watched-demo-manga')),
        findsOneWidget,
      );
      expect(find.text('未读状态未知'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('manga-watched-demo-manga')));
      await settleImageWidgets(tester);
      expect(find.text('已追更'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

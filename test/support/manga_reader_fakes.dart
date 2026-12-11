import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_series.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/application/manga_translation_controller.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';
import 'package:pixivo/features/manga/presentation/manga_reader_page.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'manga_fakes.dart';

ArtworkDetail mangaReaderDetail({
  int count = 28,
  int? missing,
  bool known = true,
  String id = 'manga-synthetic',
  String title = '第 12 话',
  bool hasSeries = true,
}) {
  ImageVariants images(int i) => ImageVariants(
    large: Uri.parse('asset:///assets/manga-synthetic/page-$i.png'),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: id,
      title: title,
      artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
      images: images(0),
      size: ImageSize(width: 702, height: 1001),
      pageCount: known ? count : null,
      isBookmarked: false,
      series: hasSeries
          ? const ArtworkSeries(id: 'synthetic-series', title: '雨后的天台')
          : null,
    ),
    pages: [
      for (var i = 0; i < count; i++)
        if (i != missing)
          ArtworkPage(
            index: i,
            images: images(i),
            size: ImageSize(width: 702, height: 1001),
          ),
    ],
  );
}

class MangaSyntheticBundle extends CachingAssetBundle {
  final counts = <int, int>{};
  final failures = <int>{};
  final gates = <int, Completer<ByteData>>{};
  late ByteData pixels;
  Future<void> initialize() async {
    final recorder = ui.PictureRecorder();
    // All rendered content is generated here; no personal images or cache.
    final drawing = Canvas(recorder);
    drawing.drawRect(
      const Rect.fromLTWH(0, 0, 702, 1001),
      Paint()..color = const Color(0xfff4f4f4),
    );
    for (final r in const [
      Rect.fromLTWH(12, 12, 678, 270),
      Rect.fromLTWH(12, 294, 330, 300),
      Rect.fromLTWH(354, 294, 336, 300),
      Rect.fromLTWH(12, 606, 678, 383),
    ]) {
      drawing.drawRect(r, Paint()..color = const Color(0xffd7d7d7));
      drawing.drawRect(
        r,
        Paint()
          ..color = const Color(0xff474747)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      drawing.drawLine(
        r.topLeft,
        r.bottomRight,
        Paint()
          ..color = const Color(0xffb6b6b6)
          ..strokeWidth = 2,
      );
    }
    final text =
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Noto Sans SC', fontSize: 28),
              )
              ..pushStyle(ui.TextStyle(color: const Color(0xff656565)))
              ..addText('合成漫画画面 · 仅用于界面验证'))
            .build()
          ..layout(const ui.ParagraphConstraints(width: 620));
    drawing.drawParagraph(text, const Offset(40, 120));
    final picture = recorder.endRecording();
    final image = await picture.toImage(702, 1001);
    pixels = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    image.dispose();
    picture.dispose();
  }

  @override
  Future<ByteData> load(String key) async {
    final match = RegExp(r'^assets/manga-synthetic/page-(\d+)\.png$')
        .firstMatch(key);
    if (match != null) {
      final index = int.parse(match.group(1)!);
      counts[index] = (counts[index] ?? 0) + 1;
      if (gates[index] != null) return gates[index]!.future;
      if (failures.contains(index)) throw StateError('Synthetic image failure');
      return pixels;
    }
    if (key == 'AssetManifest.bin' ||
        key == 'AssetManifest.json' ||
        key.startsWith('assets/fonts/') ||
        key == 'assets/textures/frost-noise.png') {
      return rootBundle.load(key);
    }
    throw StateError('Unapproved synthetic asset: $key');
  }
}

class MangaReaderLocal extends FakeMangaReadingRepository {
  bool failRead = false, failPreferences = false;
  int preferenceWrites = 0;
  Completer<void>? preferenceGate;
  @override
  Future<MangaReadingLibrary> read() async {
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return super.read();
  }

  @override
  Future<void> savePreferences(MangaReadingPreferences value) async {
    preferenceWrites++;
    await preferenceGate?.future;
    if (failPreferences) throw const AppFailure(AppFailureKind.storage);
    await super.savePreferences(value);
  }
}

class MangaFixture {
  MangaFixture({
    ArtworkDetail? detail,
    MangaReaderLocal? local,
    this.initialPage = 11,
    this.chapters,
    this.translations,
    this.translationSettings,
    this.translationTimeout,
    this.typesetter,
    MangaSyntheticBundle? bundle,
  }) : detail = detail ?? mangaReaderDetail(),
       local = local ?? MangaReaderLocal(),
       bundle = bundle ?? MangaSyntheticBundle();
  final ArtworkDetail detail;
  final int? initialPage;
  MangaReaderLocal local;
  MangaRepository? chapters;
  MangaTranslationEngine? translations;
  TranslationRepository? translationSettings;
  Duration? translationTimeout;
  MangaTypesetter? typesetter;
  late DemoArtworkRepository remote = DemoArtworkRepository(details: [detail]);
  final MangaSyntheticBundle bundle;
  late ProviderContainer container;
  late GoRouter router;
  final systemUi = <bool>[];
  int epoch = 0;
  String? user = 'synthetic-reader';
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    await t.runAsync(bundle.initialize);
    container = ProviderContainer(
      overrides: [
        if (typesetter != null)
          mangaTypesetterProvider.overrideWith((_) => typesetter!),
        mangaTranslationEngineProvider.overrideWith((_) => translations),
        translationRepositoryProvider.overrideWith((_) => translationSettings),
        if (translationTimeout != null)
          mangaTranslationPageTimeoutProvider.overrideWithValue(
            translationTimeout!,
          ),
        artworkRepositoryProvider.overrideWith((_) => remote),
        mangaReadingRepositoryProvider.overrideWith((_) => local),
        if (chapters != null)
          mangaRepositoryProvider.overrideWith((_) => chapters!),
        currentUserIdProvider.overrideWith((_) => user),
        artworkAccountScopeProvider.overrideWith(
          (_) => ArtworkAccountScope(
            accountScope: 'synthetic-manga',
            accountEpoch: epoch,
          ),
        ),
        mangaSystemUiProvider.overrideWithValue((v) async {
          systemUi.add(v);
        }),
      ],
    );
    router = GoRouter(
      initialLocation: '/artworks/${detail.artwork.id}/read',
      routes: [
        GoRoute(
          path: '/artworks/:id/read',
          builder: (_, s) => MangaReaderPage(
            artworkId: s.pathParameters['id']!,
            initialPage:
                int.tryParse(s.uri.queryParameters['page'] ?? '') ??
                (s.pathParameters['id'] == detail.artwork.id
                    ? initialPage
                    : null),
          ),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, _) => const Scaffold(body: Text('合成作品详情')),
        ),
        GoRoute(
          path: '/manga/series/:id',
          builder: (_, _) => const Scaffold(body: Text('合成章节目录')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DefaultAssetBundle(
          bundle: bundle,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            routerConfig: router,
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
                  padding: EdgeInsets.only(
                    top: 44,
                    bottom: keyboard > 0 ? 0 : 34,
                  ),
                  viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                  viewInsets: EdgeInsets.only(bottom: keyboard),
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
    await mangaPump(t);
  }

  void change(String kind) {
    switch (kind) {
      case 'account':
        epoch++;
        container.invalidate(artworkAccountScopeProvider);
      case 'user':
        user = 'synthetic-other';
        container.invalidate(currentUserIdProvider);
      case 'remote':
        remote = DemoArtworkRepository(details: [detail]);
        container.invalidate(artworkRepositoryProvider);
      case 'local':
        local = MangaReaderLocal();
        container.invalidate(mangaReadingRepositoryProvider);
      case 'chapters':
        chapters = FakeMangaRepository()..details = [detail];
        container.invalidate(mangaRepositoryProvider);
    }
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    for (final g in bundle.gates.values) {
      if (!g.isCompleted) g.complete(bundle.pixels);
    }
    await mangaPump(t);
  }
}

Finder mangaKey(String value) => find.byKey(ValueKey(value));
Future<void> mangaPump(WidgetTester t, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await t.pump(const Duration(milliseconds: 40));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
  }
}

Future<void> mangaTap(WidgetTester t, String key) async {
  await t.ensureVisible(mangaKey(key));
  await t.tap(mangaKey(key));
  await mangaPump(t);
}

Future<void> showMangaControls(WidgetTester t) async {
  await t.tapAt(
    Offset(t.view.physicalSize.width / 2, t.view.physicalSize.height / 2),
  );
  await mangaPump(t);
}

Future<MangaFixture> mountMangaReader(
  WidgetTester t, {
  MangaReaderLocal? local,
  ArtworkDetail? detail,
  int? initialPage = 11,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = MangaFixture(
    local: local,
    detail: detail,
    initialPage: initialPage,
  );
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  return f;
}

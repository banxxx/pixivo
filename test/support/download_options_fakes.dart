import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/artwork_download_actions.dart';
import 'package:pixivo/features/downloads/presentation/download_options_sheet.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import 'download_management_fakes.dart';
import 'image_loading.dart';

ArtworkDetail optionsDetail({
  int count = 5,
  Set<int> missing = const {},
  bool original = true,
}) {
  ImageVariants images(int i) => ImageVariants(
    original: original
        ? Uri.parse('https://images.example.invalid/options/$i-original.png')
        : null,
    large: Uri.parse('https://images.example.invalid/options/$i-large.png'),
    medium: Uri.parse('https://images.example.invalid/options/$i-medium.png'),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-options',
      title: '合成多页作品',
      artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
      images: images(0),
      pageCount: count,
      size: ImageSize(width: 768, height: 1376),
    ),
    pages: [
      for (var i = 0; i < count; i++)
        if (!missing.contains(i)) ArtworkPage(index: i, images: images(i)),
    ],
  );
}

class OptionsTestPage extends StatelessWidget {
  const OptionsTestPage({
    required this.detail,
    this.currentPage = 0,
    this.result,
    super.key,
  });
  final ArtworkDetail detail;
  final int currentPage;
  final ValueChanged<DownloadOptions?>? result;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('合成作品详情'),
      actions: [ArtworkSaveButton(detail: detail, currentPage: currentPage)],
    ),
    body: SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: 400,
            width: double.infinity,
            child: AppImage(uri: detail.artwork.images.large),
          ),
          Text(detail.artwork.title),
          TextButton(
            key: const ValueKey('options-direct'),
            onPressed: () async {
              final value = await showDownloadOptions(
                context,
                detail: detail,
                currentPage: currentPage,
              );
              result?.call(value);
            },
            child: const Text('打开选项'),
          ),
        ],
      ),
    ),
  );
}

Finder downloadKey(String s) => find.byKey(ValueKey(s));
Future<void> downloadTap(WidgetTester t, String key) async {
  if (downloadKey(key).evaluate().isEmpty) {
    await t.scrollUntilVisible(
      downloadKey(key),
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  if (downloadKey(key).hitTestable().evaluate().isEmpty) {
    await t.ensureVisible(downloadKey(key));
  }
  await t.tap(downloadKey(key));
  await settleImageWidgets(t);
}

Future<ManagementFixture> mountDownloadOptionsBatch(
  WidgetTester t, {
  List<DownloadJob> jobs = const [],
  ArtworkDetail? detail,
  int currentPage = 0,
  void Function(ManagementFixture)? configure,
  ValueChanged<DownloadOptions?>? result,
  bool large = false,
  bool landscape = false,
}) async {
  t.view.physicalSize = landscape
      ? const Size(844, 390)
      : large
      ? const Size(320, 640)
      : const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final f = ManagementFixture()..seed(jobs);
  configure?.call(f);
  await f.mount(
    t,
    route: detail == null ? '/downloads' : '/fixture',
    dark: large,
    fixturePage: detail == null
        ? null
        : OptionsTestPage(
            detail: detail,
            currentPage: currentPage,
            result: result,
          ),
  );
  addTearDown(() => f.dispose(t));
  return f;
}

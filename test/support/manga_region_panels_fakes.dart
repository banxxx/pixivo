import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';

import 'manga_reader_fakes.dart';
import 'manga_typography_fakes.dart';

Future<MangaFixture> mountRegionPanel(
  WidgetTester t, {
  String scene = 'list',
  SyntheticMangaRegionEngine? engine,
  bool vertical = true,
  MangaLanguage target = MangaLanguage.simplifiedChinese,
  Size size = const Size(390, 844),
  double scale = 1,
  GlobalKey? captureKey,
}) async {
  final f = await mountTranslatedManga(
    t,
    engine: engine,
    vertical: vertical,
    target: target,
    size: size,
    scale: scale,
    captureKey: captureKey,
  );
  addTearDown(() => f.dispose(t));
  await mangaTap(t, 'manga-open-text-list');
  if (scene != 'list') {
    await mangaTap(t, 'manga-text-row-r1');
    if (scene == 'layout') await mangaTap(t, 'manga-region-layout');
  }
  return f;
}

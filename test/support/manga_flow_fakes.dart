import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import 'manga_reader_fakes.dart';

Map<int, ImageSize> flowSizes({bool paired = false}) => {
  paired ? 10 : 11: ImageSize(width: 7800, height: 16841),
  paired ? 11 : 12: ImageSize(width: 702, height: 1001),
  13: ImageSize(width: 760, height: 973),
};

ArtworkDetail flowDetail({
  bool paired = false,
  bool noPageSizes = false,
  bool noSizes = false,
  int? missing,
}) {
  final base = mangaReaderDetail(missing: missing),
      sizes = flowSizes(paired: paired);
  final a = base.artwork;
  return ArtworkDetail(
    artwork: Artwork(
      id: a.id,
      title: a.title,
      artist: a.artist,
      images: a.images,
      size: noSizes ? null : a.size,
      pageCount: a.pageCount,
      isBookmarked: false,
      series: a.series,
    ),
    pages: [
      for (final page in base.pages)
        ArtworkPage(
          index: page.index,
          images: page.images,
          size: noPageSizes || noSizes ? null : sizes[page.index] ?? page.size,
        ),
    ],
  );
}

/// Synthetic per-page pixels honor metadata ratios; no files or network reads.
class MangaFlowBundle extends MangaSyntheticBundle {
  MangaFlowBundle(this.sizes);
  final Map<int, ImageSize> sizes;
  final _variants = <int, ByteData>{};
  @override
  Future<void> initialize() async {
    await super.initialize();
    for (final e in sizes.entries) {
      final width = 390, height = (390 / e.value.aspectRatio).round();
      final recorder = ui.PictureRecorder();
      // Record every variant independently, using source dimensions only.
      final drawing = Canvas(recorder);
      drawing.drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..color = const Color(0xffececec),
      );
      for (var i = 0; i < 3; i++) {
        final box = Rect.fromLTWH(
          7,
          7 + i * (height - 14) / 3,
          376,
          (height - 28) / 3,
        );
        drawing.drawRect(
          box,
          Paint()..color = Color(0xffd0d0d0 + i * 0x060606),
        );
        drawing.drawRect(
          box,
          Paint()
            ..color = const Color(0xff474747)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        drawing.drawLine(
          box.topLeft,
          box.bottomRight,
          Paint()..color = const Color(0xffaaaaaa),
        );
      }
      final text =
          (ui.ParagraphBuilder(
                  ui.ParagraphStyle(fontFamily: 'Noto Sans SC', fontSize: 18),
                )
                ..pushStyle(ui.TextStyle(color: const Color(0xff555555)))
                ..addText('合成第 ${e.key + 1} 页 · 比例验证'))
              .build()
            ..layout(const ui.ParagraphConstraints(width: 350));
      drawing.drawParagraph(text, const Offset(20, 45));
      text.dispose();
      final picture = recorder.endRecording(),
          image = await picture.toImage(width, height);
      _variants[e.key] = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      image.dispose();
      picture.dispose();
    }
  }

  @override
  Future<ByteData> load(String key) async {
    final value = await super.load(key);
    final match = RegExp(r'page-([0-9]+)[.]png$').firstMatch(key);
    if (match != null && identical(value, pixels)) {
      return _variants[int.parse(match.group(1)!)] ?? value;
    }
    return value;
  }
}

MangaFixture flowFixture({
  bool continuous = true,
  bool paired = false,
  bool noPageSizes = false,
  bool noSizes = false,
  int? missing,
  int initial = 11,
}) => MangaFixture(
  initialPage: initial,
  detail: flowDetail(
    paired: paired,
    noPageSizes: noPageSizes,
    noSizes: noSizes,
    missing: missing,
  ),
  local: MangaReaderLocal()
    ..library = MangaReadingLibrary(
      preferences: MangaReadingPreferences(
        mode: continuous
            ? MangaReadingMode.continuous
            : MangaReadingMode.rightToLeft,
        doublePage: paired,
      ),
    ),
  bundle: MangaFlowBundle(
    noPageSizes || noSizes ? {} : flowSizes(paired: paired),
  ),
);
ScrollController flowController(WidgetTester t) =>
    t.widget<ListView>(mangaKey('manga-continuous-list')).controller!;
Future<void> flowOffset(WidgetTester t, double delta) async {
  final c = flowController(t);
  c.jumpTo(c.offset + delta);
  await mangaPump(t);
}

Future<void> flowMode(WidgetTester t, MangaReadingMode mode) async {
  if (mangaKey('manga-settings').evaluate().isEmpty) await showMangaControls(t);
  await mangaTap(t, 'manga-settings');
  await mangaTap(t, 'manga-option-$mode');
  await mangaTap(t, 'manga-sheet-close');
}

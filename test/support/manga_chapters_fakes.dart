import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import 'manga_continuation_fakes.dart';
import 'manga_reader_fakes.dart';
import 'manga_flow_fakes.dart';

MangaFixture chapterFixture({String scene = 'directory', int initial = 11}) {
  final next = scene == 'next';
  final current = mangaReaderDetail(
    count: next ? 16 : 28,
    title: next ? '第 11 话 · 月光下的约定' : '第 12 话 · 雨后的天台',
  );
  final details = <ArtworkDetail>[
    if (next) mangaReaderDetail(id: 'chapter-next', title: '第 12 话 · 雨后的天台'),
    current,
    for (var i = next ? 10 : 11; i >= 1; i--)
      mangaReaderDetail(
        id: 'chapter-$i',
        count: const {11: 16, 10: 20, 9: 14, 8: 18, 7: 18}[i] ?? 18,
        title:
            '第 $i 话 · ${const {11: '月光下的约定', 10: '银色的信', 9: '夜行列车', 8: '长街', 7: '旧书店'}[i] ?? '合成篇章'}',
      ),
  ];
  final local = MangaReaderLocal()
    ..library = MangaReadingLibrary(
      entries: [
        for (final d in details.where(
          (v) =>
              ['chapter-11', 'chapter-10', 'chapter-9'].contains(v.artwork.id),
        ))
          MangaReadingProgress(
            artwork: d.artwork,
            pageIndex: d.artwork.pageCount! - 1,
            pageCount: d.artwork.pageCount,
            completed: true,
            updatedAt: DateTime.utc(2026),
          ),
      ],
    );
  return MangaFixture(
    detail: current,
    local: local,
    initialPage: initial,
    chapters: MangaContinuationRepository(
      details.map(continuationChapter).toList(),
      total: 12,
    ),
  )..remote = DemoArtworkRepository(details: details);
}

Future<MangaFixture> mountChapters(
  WidgetTester t, {
  String scene = 'directory',
  Size size = const Size(390, 844),
  double scale = 1,
  GlobalKey? captureKey,
}) async {
  final f = scene == 'wide'
      ? flowFixture(continuous: false, paired: true, initial: 10)
      : chapterFixture(
          scene: scene,
          initial: scene == 'next'
              ? 15
              : scene == 'latest'
              ? 27
              : 11,
        );
  await f.mount(t, size: size, scale: scale, captureKey: captureKey);
  addTearDown(() => f.dispose(t));
  await showMangaControls(t);
  await mangaTap(
    t,
    scene == 'wide'
        ? 'manga-settings'
        : scene == 'directory'
        ? 'manga-chapters'
        : 'manga-finish',
  );
  return f;
}

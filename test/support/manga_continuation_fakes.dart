import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import 'manga_fakes.dart';
import 'manga_reader_fakes.dart';

class MangaContinuationCursor implements PageCursor {
  const MangaContinuationCursor(this.offset);
  final int offset;
  @override
  bool operator ==(Object other) =>
      other is MangaContinuationCursor && other.offset == offset;
  @override
  int get hashCode => offset.hashCode;
}

class MangaContinuationRepository extends FakeMangaRepository {
  MangaContinuationRepository(this.entries, {this.pageSize = 6, this.total});
  List<MangaChapter> entries;
  final int pageSize;
  final int? total;
  bool failAppend = false;
  final cursors = <PageCursor?>[];
  Completer<MangaSeriesPage>? appendGate;
  @override
  Future<MangaSeriesPage> fetchSeries(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    reads++;
    cursors.add(cursor);
    if (readGate != null) return readGate!.future;
    if (cursor != null && appendGate != null) return appendGate!.future;
    if (failRead || cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    return result(cursor);
  }

  MangaSeriesPage result([PageCursor? cursor]) {
    final offset = cursor == null
        ? 0
        : (cursor as MangaContinuationCursor).offset;
    final end = (offset + pageSize).clamp(0, entries.length);
    return MangaSeriesPage(
      series: MangaSeries(
        id: 'synthetic-series',
        title: '雨后的天台',
        workCount: total ?? entries.length,
      ),
      chapters: PageResult(
        items: entries.sublist(offset, end),
        nextCursor: end < entries.length ? MangaContinuationCursor(end) : null,
      ),
    );
  }
}

MangaChapter continuationChapter(ArtworkDetail detail) => MangaChapter(
  id: detail.artwork.id,
  title: detail.artwork.title,
  artwork: detail.artwork,
);

class ContinuationArtworkRepository extends DemoArtworkRepository {
  ContinuationArtworkRepository(List<ArtworkDetail> details)
    : super(details: details);
  bool failTarget = false;
  Completer<ArtworkDetail>? gate;
  int targetReads = 0;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    if (id == 'chapter-next') {
      targetReads++;
      if (gate != null) return gate!.future;
      if (failTarget) throw const AppFailure(AppFailureKind.network);
    }
    return super.getDetail(id, cancellation: cancellation);
  }
}

Future<MangaFixture> mountMangaContinuation(
  WidgetTester t, {
  int initialPage = 11,
  int count = 28,
  bool continuous = false,
  bool doublePage = false,
  Size size = const Size(390, 844),
  double scale = 1,
  List<ArtworkDetail>? details,
  MangaContinuationRepository? chapters,
  MangaReaderLocal? local,
  GlobalKey? captureKey,
}) async {
  final current = details?.first ?? mangaReaderDetail(count: count);
  final rest =
      details ??
      [current, mangaReaderDetail(id: 'chapter-next', title: '第 13 话')];
  final repository =
      chapters ??
      MangaContinuationRepository(
        rest.reversed.map(continuationChapter).toList(),
      );
  final reading = local ?? MangaReaderLocal();
  if (local == null) {
    reading.library = MangaReadingLibrary(
      preferences: MangaReadingPreferences(
        mode: continuous
            ? MangaReadingMode.continuous
            : MangaReadingMode.rightToLeft,
        doublePage: doublePage,
      ),
    );
  }
  final fixture = MangaFixture(
    detail: current,
    local: reading,
    initialPage: initialPage,
    chapters: repository,
  )..remote = DemoArtworkRepository(details: rest);
  await fixture.mount(t, size: size, scale: scale, captureKey: captureKey);
  addTearDown(() => fixture.dispose(t));
  return fixture;
}

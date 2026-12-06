import 'dart:async';

import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/novels/data/demo_novel_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';

class FakeNovelRepository implements NovelRepository {
  final demo = DemoNovelRepository();
  bool failWrite = false, failConfirm = false, loseResponse = false;
  int writes = 0, documentCalls = 0;
  final failedIds = <String>{};
  Completer<PageResult<Novel>>? feedGate;
  Completer<void>? writeGate;
  Novel? detailValue;
  NovelDocument? documentValue;
  CancellationSignal? lastCancellation;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    lastCancellation = cancellation;
    return feedGate?.future ??
        demo.fetch(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async =>
      detailValue ?? await demo.detail(id, cancellation: cancellation);
  @override
  Future<NovelDocument> document(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    documentCalls++;
    lastCancellation = cancellation;
    return documentValue ?? await demo.document(id, cancellation: cancellation);
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (failConfirm) throw const AppFailure(AppFailureKind.network);
    return demo.series(id, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<PageResult<NovelSeries>> watchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) => demo.watchlist(cursor: cursor, cancellation: cancellation);
  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    writes++;
    if (writeGate != null) await writeGate!.future;
    cancellation?.throwIfCancelled();
    if (failWrite) throw const AppFailure(AppFailureKind.network);
    await demo.setWatching(id, value, cancellation: cancellation);
    if (loseResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    if (failConfirm) throw const AppFailure(AppFailureKind.network);
    return demo.bookmarkDetail(id, cancellation: cancellation);
  }

  @override
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    writes++;
    if (writeGate != null) await writeGate!.future;
    cancellation?.throwIfCancelled();
    if (failWrite || failedIds.contains(id)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    await demo.bookmark(
      id,
      value,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
    if (loseResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  @override
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) => demo.bookmarkTags(
    userId,
    visibility,
    cursor: cursor,
    cancellation: cancellation,
  );
}

class FakeNovelReadingRepository implements NovelReadingRepository {
  NovelLibrary library = NovelLibrary();
  bool failRead = false, failSave = false;
  @override
  Future<NovelLibrary> read() async {
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return library;
  }

  @override
  Future<void> savePreferences(NovelReadingPreferences value) async {
    if (failSave) throw const AppFailure(AppFailureKind.storage);
    library = NovelLibrary(preferences: value, entries: library.entries);
  }

  @override
  Future<void> saveProgress(NovelProgress value) async {
    if (failSave) throw const AppFailure(AppFailureKind.storage);
    library = NovelLibrary(
      preferences: library.preferences,
      entries: [
        value,
        ...library.entries.where((e) => e.novel.id != value.novel.id),
      ],
    );
  }

  @override
  Future<void> removeProgress(String id) async {
    library = NovelLibrary(
      preferences: library.preferences,
      entries: library.entries.where((e) => e.novel.id != id).toList(),
    );
  }
}

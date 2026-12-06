import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_repository.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

class SyntheticComments implements CommentRepository {
  final items = <CommentQuery, List<Comment>>{};
  AppFailureKind? writeFailure;
  bool commitBeforeFailure = false;
  bool failStamps = false;
  int writes = 0;
  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return PageResult(items: items[query] ?? const []);
  }

  @override
  Future<List<CommentStamp>> fetchStamps({
    CancellationSignal? cancellation,
  }) async {
    if (failStamps) throw const AppFailure(AppFailureKind.network);
    return const [CommentStamp(id: '101')];
  }

  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    writes++;
    final comment = Comment(
      id: '${900000000 + writes}',
      author: const Artist(id: '200000001', name: '合成观看者'),
      text: draft.text.trim(),
      stamp: draft.stampId == null ? null : CommentStamp(id: draft.stampId!),
      parentId: query.parentId,
      createdAt: DateTime.now().toUtc(),
    );
    if (writeFailure == null || commitBeforeFailure) {
      items.putIfAbsent(query, () => []).insert(0, comment);
    }
    if (writeFailure != null) throw AppFailure(writeFailure!);
    return comment;
  }
}

/// Session-independent synthetic policies. No platform storage or network.
class SyntheticContentControls implements ContentControlsRepository {
  LocalContentControls value = LocalContentControls();
  bool failRead = false;
  bool failWrite = false;
  int reads = 0;
  int writes = 0;
  Future<LocalContentControls> Function()? onRead;
  Future<void> Function()? beforeWrite;
  @override
  Future<LocalContentControls> read() async {
    reads++;
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return onRead == null ? value : await onRead!();
  }

  @override
  Future<void> write(LocalContentControls next) async {
    writes++;
    await beforeWrite?.call();
    if (failWrite) throw const AppFailure(AppFailureKind.storage);
    value = next;
  }
}

class SyntheticAccountContent implements AccountContentRepository {
  AccountContentPreferences value = const AccountContentPreferences(
    showAi: true,
    restrictedMode: false,
  );
  bool failRead = false;
  bool loseWriteResponse = false;
  bool rejectWrite = false;
  int reads = 0;
  int writes = 0;
  Future<AccountContentPreferences> Function()? onRead;
  Future<void> Function()? beforeWrite;
  CancellationSignal? lastCancellation;
  @override
  Future<AccountContentPreferences> read({
    CancellationSignal? cancellation,
  }) async {
    lastCancellation = cancellation;
    reads++;
    if (failRead) throw const AppFailure(AppFailureKind.network);
    return onRead == null ? value : await onRead!();
  }

  @override
  Future<void> setShowAi(bool next, {CancellationSignal? cancellation}) async {
    await _write(cancellation);
    value = AccountContentPreferences(
      showAi: next,
      restrictedMode: value.restrictedMode,
    );
    if (loseWriteResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  @override
  Future<void> setRestrictedMode(
    bool next, {
    CancellationSignal? cancellation,
  }) async {
    await _write(cancellation);
    value = AccountContentPreferences(
      showAi: value.showAi,
      restrictedMode: next,
    );
    if (loseWriteResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  Future<void> _write(CancellationSignal? cancellation) async {
    lastCancellation = cancellation;
    writes++;
    await beforeWrite?.call();
    if (rejectWrite) throw const AppFailure(AppFailureKind.permissionDenied);
  }
}

class SyntheticOfficialMute implements OfficialMuteRepository {
  final entries = <OfficialMuteEntry>[];
  int limit = 10;
  bool failRead = false;
  bool loseWriteResponse = false;
  bool rejectWrite = false;
  int reads = 0;
  int writes = 0;
  Future<OfficialMuteList> Function()? onRead;
  Future<void> Function()? beforeWrite;
  CancellationSignal? lastCancellation;
  OfficialMuteList get snapshot =>
      OfficialMuteList(entries: entries, count: entries.length, limit: limit);
  @override
  Future<OfficialMuteList> read({CancellationSignal? cancellation}) async {
    lastCancellation = cancellation;
    reads++;
    if (failRead) throw const AppFailure(AppFailureKind.network);
    return onRead == null ? snapshot : await onRead!();
  }

  @override
  Future<void> setMuted(
    OfficialMuteEntry entry,
    bool muted, {
    CancellationSignal? cancellation,
  }) async {
    lastCancellation = cancellation;
    writes++;
    await beforeWrite?.call();
    if (rejectWrite) throw const AppFailure(AppFailureKind.permissionDenied);
    entries.remove(entry);
    if (muted) entries.add(entry);
    if (loseWriteResponse) throw const AppFailure(AppFailureKind.timeout);
  }
}

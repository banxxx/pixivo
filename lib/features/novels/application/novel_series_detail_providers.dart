import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../content_control/application/content_control_providers.dart';
import '../domain/novel.dart';
import 'novel_action_scope.dart';
import 'novel_providers.dart';

final novelSeriesDetailProvider = NotifierProvider.autoDispose
    .family<NovelSeriesDetailController, NovelSeriesDetailState, String>(
      NovelSeriesDetailController.new,
    );

class NovelSeriesDetailState {
  const NovelSeriesDetailState({
    this.series,
    this.chapters = const [],
    this.next,
    this.loading = false,
    this.appending = false,
    this.loop = false,
    this.failure,
    this.appendFailure = false,
  });
  final NovelSeries? series;
  final List<Novel> chapters;
  final PageCursor? next;
  final bool loading, appending, loop, appendFailure;
  final AppFailure? failure;
}

class NovelSeriesDetailController extends Notifier<NovelSeriesDetailState> {
  NovelSeriesDetailController(this.id);
  final String id;
  int _generation = 0;
  CancellationSignal? _cancel;
  Future<void>? _active;
  final Set<PageCursor> _consumed = {};
  @override
  NovelSeriesDetailState build() {
    ref.watch(novelActionScopeProvider);
    final generation = ++_generation;
    _cancel?.cancel();
    _active = null;
    _consumed.clear();
    ref.onDispose(() {
      _generation++;
      _cancel?.cancel();
    });
    scheduleMicrotask(() {
      if (ref.mounted && generation == _generation) unawaited(refresh());
    });
    return const NovelSeriesDetailState(loading: true);
  }

  Future<void> refresh() {
    _cancel?.cancel();
    final future = _load(false);
    _active = future;
    return future;
  }

  Future<void> loadMore() {
    if (_active != null) return _active!;
    if (state.next == null || state.loop || state.series?.masked == true) {
      return Future.value();
    }
    final future = _load(true);
    _active = future;
    return future;
  }

  Future<void> _load(bool append) async {
    final before = state, scope = ref.read(novelActionScopeProvider);
    final generation = ++_generation;
    final cancel = _cancel = CancellationSignal();
    bool current() =>
        ref.mounted &&
        generation == _generation &&
        scope == ref.read(novelActionScopeProvider);
    state = NovelSeriesDetailState(
      series: before.series,
      chapters: before.chapters,
      next: before.next,
      loading: !append,
      appending: append,
      loop: before.loop,
    );
    try {
      final result = await scope.repository
          .series(id, cursor: append ? before.next : null, cancellation: cancel)
          .timeout(const Duration(seconds: 20));
      if (!current()) return;
      cancel.throwIfCancelled();
      if (result.series.id != id ||
          result.chapters.items.any(
            (n) => n.seriesId != null && n.seriesId != id,
          )) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      if (!append) _consumed.clear();
      if (append && before.next != null) _consumed.add(before.next!);
      final entries = <String, Novel>{
        if (append)
          for (final n in before.chapters) n.id: n,
      };
      for (final n in result.chapters.items) {
        entries.putIfAbsent(n.id, () => n);
      }
      final loop =
          result.chapters.nextCursor != null &&
          _consumed.contains(result.chapters.nextCursor);
      state = NovelSeriesDetailState(
        series: result.series,
        chapters: result.series.masked
            ? const []
            : List.unmodifiable(entries.values),
        next: result.series.masked || loop ? null : result.chapters.nextCursor,
        loop: loop,
      );
    } catch (error) {
      if (!current()) return;
      if (error is TimeoutException) cancel.cancel();
      final failure = error is TimeoutException
          ? const AppFailure(AppFailureKind.timeout)
          : novelFailure(error);
      final revoked =
          failure.kind == AppFailureKind.permissionDenied ||
          failure.kind == AppFailureKind.notFound ||
          failure.kind == AppFailureKind.authenticationRequired;
      state = NovelSeriesDetailState(
        series: revoked ? null : before.series,
        chapters: revoked ? const [] : before.chapters,
        next: revoked ? null : before.next,
        loop: !revoked && before.loop,
        failure: failure,
        appendFailure: append && !revoked,
      );
    } finally {
      if (current()) _active = null;
    }
  }
}

/// The series model has no author/restriction fields. Do not borrow an author's
/// identity or reveal series metadata when every supplied chapter is gated.
final novelSeriesBlockedProvider = Provider.autoDispose.family<bool, String>((
  ref,
  id,
) {
  final local = ref.watch(contentControlsProvider);
  final state = ref.watch(novelSeriesDetailProvider(id));
  if (local.isRestoring ||
      local.restoreFailed ||
      state.series?.masked == true) {
    return true;
  }
  final gates = [
    for (final n in state.chapters) ref.watch(novelGateProvider(n)),
  ];
  return gates.isNotEmpty && gates.every((g) => g != null);
});

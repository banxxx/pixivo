import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/domain/bookmark_detail.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/novel.dart';
import 'novel_action_scope.dart';
import 'novel_favorites_providers.dart';
import 'novel_providers.dart';

enum NovelTagOutcome { added, failed, full, uncertain }

enum NovelTagPhase { idle, checking, ready, writing, finished }

class NovelTagJobState {
  const NovelTagJobState({
    this.tag = '',
    this.visibility = BookmarkVisibility.public,
    this.entries = const [],
    this.results = const {},
    this.errors = const {},
    this.phase = NovelTagPhase.idle,
    this.processed = 0,
    this.verifying = false,
    this.started = false,
    this.stopRequested = false,
    this.identity,
    this.completionNotified = false,
  });
  final String tag;
  final BookmarkVisibility visibility;
  final List<Novel> entries;
  final Map<String, NovelTagOutcome> results;
  final Map<String, AppFailure> errors;
  final NovelTagPhase phase;

  /// Previously confirmed entries plus items visited in this pass.
  final int processed;
  final bool verifying;
  final bool started;
  final bool stopRequested;

  /// In-memory identity survives phase changes, but never scope changes.
  final Object? identity;
  final bool completionNotified;
  bool get complete =>
      started &&
      phase == NovelTagPhase.finished &&
      entries.isNotEmpty &&
      remaining.isEmpty;
  bool get completionPending => complete && !completionNotified;
  bool get busy =>
      phase == NovelTagPhase.checking || phase == NovelTagPhase.writing;
  Set<String> get added => results.entries
      .where((e) => e.value == NovelTagOutcome.added)
      .map((e) => e.key)
      .toSet();
  Set<String> get remaining =>
      entries.map((n) => n.id).toSet().difference(added);
  Set<String> get full => results.entries
      .where((e) => e.value == NovelTagOutcome.full)
      .map((e) => e.key)
      .toSet();
  bool get uncertain => results.values.contains(NovelTagOutcome.uncertain);
  bool get unresolved => started && remaining.isNotEmpty;
  bool get prepared =>
      phase == NovelTagPhase.ready && errors.isEmpty && full.isEmpty;
}

final novelTagJobProvider = NotifierProvider<NovelTagJob, NovelTagJobState>(
  NovelTagJob.new,
);

/// A scoped in-memory operation survives route changes so unknown writes can
/// only be reconciled. Global rename/delete is deliberately not this operation.
class NovelTagJob extends Notifier<NovelTagJobState> {
  int _generation = 0;
  CancellationSignal? _request;
  @override
  NovelTagJobState build() {
    ref.watch(novelActionScopeProvider);
    _generation++;
    _request?.cancel();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    return const NovelTagJobState();
  }

  bool _valid(int g, NovelActionScope scope) =>
      ref.mounted &&
      g == _generation &&
      scope == ref.read(novelActionScopeProvider);
  void _phase(
    NovelTagPhase phase, {
    bool? started,
    bool? stopRequested,
    bool? completionNotified,
    int? processed,
    bool? verifying,
  }) {
    state = NovelTagJobState(
      identity: state.identity,
      completionNotified: completionNotified ?? state.completionNotified,
      tag: state.tag,
      visibility: state.visibility,
      entries: state.entries,
      results: state.results,
      errors: state.errors,
      phase: phase,
      processed: processed ?? state.processed,
      verifying: verifying ?? state.verifying,
      started: started ?? state.started,
      stopRequested: stopRequested ?? state.stopRequested,
    );
  }

  void _result(String id, NovelTagOutcome value, [AppFailure? error]) {
    state = NovelTagJobState(
      identity: state.identity,
      completionNotified: state.completionNotified,
      tag: state.tag,
      visibility: state.visibility,
      entries: state.entries,
      phase: state.phase,
      processed: state.phase == NovelTagPhase.writing
          ? state.processed + 1
          : state.processed,
      verifying: state.verifying,
      started: state.started,
      stopRequested: state.stopRequested,
      results: {...state.results, id: value},
      errors: {...state.errors}
        ..remove(id)
        ..addAll({id: ?error}),
    );
  }

  Future<(Novel, BookmarkDetail)> _read(
    Novel n,
    NovelActionScope scope,
    int g, {
    bool allowChangedBookmark = false,
  }) async {
    if (ref.read(novelGateProvider(n)) != null) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final signal = _request = CancellationSignal();
    final fresh = await favoriteBounded(
      scope.repository.detail(n.id, cancellation: signal),
      signal,
    );
    if (!_valid(g, scope)) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    if (fresh.id != n.id) throw const AppFailure(AppFailureKind.invalidData);
    if (ref.read(novelGateProvider(fresh)) != null ||
        ref.read(novelGateProvider(n)) != null) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final p = novelActionProvider((kind: NovelActionKind.bookmark, id: n.id));
    if (ref.read(p).busy) throw const AppFailure(AppFailureKind.invalidData);
    final ok = await ref.read(p.notifier).verify();
    if (!_valid(g, scope)) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    final s = ref.read(p);
    // The batch may report a lost target without clearing the single-item
    // write guard. A failed read must never classify an old snapshot.
    final detail = s.detail;
    final lostTarget =
        allowChangedBookmark &&
        s.bookmarkRead &&
        detail != null &&
        (!detail.isBookmarked ||
            detail.visibility != null && detail.visibility != state.visibility);
    if (detail == null || (!ok || s.uncertain) && !lostTarget) {
      throw s.failure ?? const AppFailure(AppFailureKind.invalidData);
    }
    if ((!allowChangedBookmark &&
            (!detail.isBookmarked || detail.visibility != state.visibility)) ||
        ref.read(novelGateProvider(fresh)) != null ||
        ref.read(novelGateProvider(n)) != null) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    return (fresh, detail);
  }

  Future<bool> prepare(
    String name,
    BookmarkVisibility visibility,
    List<Novel> novels,
  ) async {
    if (state.busy || state.unresolved) return false;
    final scope = ref.read(novelActionScopeProvider), g = _generation;
    final tag = name.trim(),
        entries = {for (final n in novels) n.id: n}.values.toList();
    if (scope.user == null ||
        tag.isEmpty ||
        RegExp(r'\s').hasMatch(tag) ||
        entries.isEmpty) {
      return false;
    }
    state = NovelTagJobState(
      identity: Object(),
      tag: tag,
      visibility: visibility,
      entries: entries,
      phase: NovelTagPhase.checking,
    );
    for (final n in entries) {
      try {
        final (_, detail) = await _read(n, scope, g);
        if (!_valid(g, scope)) return false;
        if (!detail.tags.contains(tag) && detail.tags.toSet().length >= 10) {
          _result(n.id, NovelTagOutcome.full);
        }
      } catch (e) {
        if (!_valid(g, scope)) return false;
        _result(n.id, NovelTagOutcome.failed, novelFailure(e));
      }
    }
    if (!_valid(g, scope)) return false;
    _phase(NovelTagPhase.ready);
    return state.errors.isEmpty;
  }

  void excludeFull() {
    if (state.busy || state.started) return;
    final full = state.full;
    state = NovelTagJobState(
      identity: state.identity,
      completionNotified: state.completionNotified,
      tag: state.tag,
      visibility: state.visibility,
      entries: state.entries.where((n) => !full.contains(n.id)).toList(),
      results: {
        for (final e in state.results.entries)
          if (!full.contains(e.key)) e.key: e.value,
      },
      errors: {
        for (final e in state.errors.entries)
          if (!full.contains(e.key)) e.key: e.value,
      },
      phase: NovelTagPhase.ready,
    );
  }

  Future<void> commit() async {
    if (!state.prepared || state.started || state.entries.isEmpty) return;
    await _run();
  }

  /// Consumes presentation feedback once without discarding operation results
  /// or changing which writes may be retried/reconciled.
  NovelTagJobState? takeCompletion(Object? identity) {
    if (identity == null ||
        !identical(identity, state.identity) ||
        !state.completionPending) {
      return null;
    }
    final completed = state;
    _phase(state.phase, completionNotified: true);
    return completed;
  }

  Future<void> retry() async {
    if (state.busy || !state.unresolved) return;
    await _run(readOnly: state.uncertain);
  }

  bool dismissKnownFailures() {
    if (state.busy || !state.unresolved || state.uncertain) return false;
    state = const NovelTagJobState();
    return true;
  }

  void stopAfterCurrent() {
    if (state.phase == NovelTagPhase.writing) {
      _phase(state.phase, stopRequested: true);
    }
  }

  Future<void> _run({bool readOnly = false}) async {
    final scope = ref.read(novelActionScopeProvider), g = _generation;
    if (scope.user == null) return;
    final targets = state.entries
        .where((n) => state.remaining.contains(n.id))
        .toList();
    _phase(
      NovelTagPhase.writing,
      started: true,
      stopRequested: false,
      verifying: readOnly,
      processed: state.added.length,
    );
    for (final n in targets) {
      if (state.stopRequested) break;
      if (!_valid(g, scope)) return;
      final p = novelActionProvider((kind: NovelActionKind.bookmark, id: n.id));
      final wasUncertain =
          state.results[n.id] == NovelTagOutcome.uncertain ||
          ref.read(p).uncertain;
      final verifyOnly = readOnly || wasUncertain;
      try {
        final (_, detail) = await _read(
          n,
          scope,
          g,
          allowChangedBookmark: verifyOnly,
        );
        if (!_valid(g, scope)) return;
        if (!detail.isBookmarked || detail.visibility != state.visibility) {
          _result(
            n.id,
            NovelTagOutcome.failed,
            const AppFailure(AppFailureKind.permissionDenied),
          );
          continue;
        }
        if (detail.tags.contains(state.tag)) {
          _result(n.id, NovelTagOutcome.added);
          continue;
        }
        if (verifyOnly) {
          _result(
            n.id,
            NovelTagOutcome.failed,
            const AppFailure(AppFailureKind.invalidData),
          );
          continue;
        }
        if (detail.tags.toSet().length >= 10) {
          _result(n.id, NovelTagOutcome.full);
          continue;
        }
        final ok = await ref
            .read(p.notifier)
            .set(
              true,
              visibility: detail.visibility!,
              tags: {...detail.tags, state.tag}.toList(),
            );
        if (!_valid(g, scope)) return;
        final after = ref.read(p);
        _result(
          n.id,
          ok
              ? NovelTagOutcome.added
              : after.uncertain
              ? NovelTagOutcome.uncertain
              : NovelTagOutcome.failed,
          after.failure,
        );
      } catch (e) {
        if (!_valid(g, scope)) return;
        _result(
          n.id,
          wasUncertain || ref.read(p).uncertain
              ? NovelTagOutcome.uncertain
              : NovelTagOutcome.failed,
          novelFailure(e),
        );
      }
    }
    if (_valid(g, scope)) _phase(NovelTagPhase.finished);
  }
}

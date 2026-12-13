import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';

import '../../../core/network/cancellation_signal.dart';
import '../../translation/application/translation_controller.dart';
import '../../translation/domain/translation_configuration.dart';
import '../domain/manga_translation.dart';

final mangaTranslationEngineProvider = Provider<MangaTranslationEngine?>(
  (ref) => null,
);
final mangaTranslationPageTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 45),
);

/// Reads public selection on demand. Never asks the repository for a credential.
final mangaTranslationModelProvider =
    FutureProvider.autoDispose<TranslationVendor?>((ref) async {
      if (ref.watch(demoInteractionsProvider)) return null;
      ref.watch(
        translationControllerProvider.select(
          (value) => value.directory.revision,
        ),
      );
      final repository = ref.watch(translationRepositoryProvider);
      if (repository == null) return null;
      final cancelled = Completer<void>();
      ref.onDispose(() {
        if (!cancelled.isCompleted) cancelled.complete();
      });
      final directory = await Future.any<TranslationDirectory>([
        repository.read(),
        cancelled.future.then((_) => throw const RequestCancelled()),
      ]).timeout(ref.watch(translationTimeoutProvider));
      return directory.active;
    });

typedef _ResultKey = ({
  String artwork,
  int page,
  Uri source,
  MangaLanguage from,
  MangaLanguage to,
});

/// One reader session. Successful results survive cancel/retry, never a scope change.
final class MangaTranslationController extends ChangeNotifier {
  MangaTranslationController({
    required this.engine,
    required this.isCurrent,
    this.timeout = const Duration(seconds: 45),
  });
  final MangaTranslationEngine? engine;
  final bool Function() isCurrent;
  final Duration timeout;
  MangaTranslationRequest? request;
  List<MangaTranslationPageState> _pages = const [];
  List<MangaTranslationPageState> get pages => List.unmodifiable(_pages);
  final _cache = <_ResultKey, MangaTranslationResult>{};
  CancellationSignal? _operation;
  CancellationSignal? _regionOperation;
  String? regionBusyId;
  MangaTranslationFailure? regionFailure;
  bool _disposed = false;
  bool get running => _operation != null || _regionOperation != null;
  bool get _valid => !_disposed && isCurrent();
  int get completed => _pages.where((p) => p.complete).length;
  int get translated =>
      _pages.where((p) => p.phase == MangaTranslationPhase.translated).length;
  int get noText =>
      _pages.where((p) => p.phase == MangaTranslationPhase.noText).length;
  List<int> get failed => _pages
      .where((p) => p.phase == MangaTranslationPhase.failed)
      .map((p) => p.page.index)
      .toList();
  int? get currentPage => _pages
      .where((p) => p.phase == MangaTranslationPhase.processing)
      .firstOrNull
      ?.page
      .index;
  _ResultKey _key(MangaTranslationRequest r, MangaTranslationPage p) => (
    artwork: r.artworkId,
    page: p.index,
    source: p.source,
    from: r.sourceLanguage,
    to: r.targetLanguage,
  );

  MangaTranslationResult? resultFor(MangaTranslationPage page) {
    final snapshot = request;
    if (!_valid || snapshot == null) return null;
    return _cache[_key(snapshot, page)];
  }

  bool get canRetranslate => engine is MangaRegionTranslationEngine;

  Future<bool> retranslate(MangaTranslationResult expected, String id) async {
    final snapshot = request;
    final region = expected.regions.where((r) => r.id == id).firstOrNull;
    if (!_valid ||
        running ||
        !canRetranslate ||
        snapshot == null ||
        region == null ||
        !identical(resultFor(expected.page), expected)) {
      return false;
    }
    final operation = CancellationSignal();
    _regionOperation = operation;
    regionBusyId = id;
    regionFailure = null;
    final cancelled = Completer<void>();
    final detach = operation.onCancel(() {
      if (!cancelled.isCompleted) cancelled.complete();
    });
    bool current() =>
        _valid &&
        identical(_regionOperation, operation) &&
        !operation.isCancelled &&
        identical(request, snapshot) &&
        identical(resultFor(expected.page), expected);
    notifyListeners();
    try {
      final revision = await Future.any<MangaRegionRevision>([
        Future.sync(
          () => (engine as MangaRegionTranslationEngine).translateRegion(
            snapshot,
            expected.page,
            region,
            operation,
          ),
        ),
        cancelled.future.then((_) => throw const RequestCancelled()),
      ]).timeout(timeout);
      if (!current()) return false;
      final replacement = region.withTranslation(revision.translated);
      if (revision.regionId != id ||
          revision.page.index != expected.page.index ||
          revision.page.source != expected.page.source ||
          revision.target != expected.target ||
          !replacement.valid) {
        throw const MangaTranslationException(
          MangaTranslationFailure.invalidResult,
        );
      }
      final result = MangaTranslationResult(
        page: expected.page,
        target: expected.target,
        noText: false,
        regions: expected.regions.map((r) => r.id == id ? replacement : r),
      );
      _cache[_key(snapshot, expected.page)] = result;
      _pages = _pages
          .map(
            (p) =>
                p.page.index == expected.page.index &&
                    p.page.source == expected.page.source
                ? MangaTranslationPageState(
                    p.page,
                    MangaTranslationPhase.translated,
                    result: result,
                  )
                : p,
          )
          .toList();
      return true;
    } catch (error) {
      operation.cancel();
      if (_valid && identical(_regionOperation, operation)) {
        regionFailure = error is TimeoutException
            ? MangaTranslationFailure.timeout
            : error is MangaTranslationException
            ? error.failure
            : MangaTranslationFailure.request;
      }
      return false;
    } finally {
      detach();
      if (identical(_regionOperation, operation)) {
        _regionOperation = null;
        regionBusyId = null;
        if (_valid) notifyListeners();
      }
    }
  }

  bool canStart(MangaTranslationRequest r) =>
      _valid &&
      !running &&
      engine != null &&
      r.artworkId.isNotEmpty &&
      r.model.vendorId.isNotEmpty &&
      r.model.modelId.isNotEmpty &&
      r.model.version > 0 &&
      r.pages.isNotEmpty &&
      (engine is! MangaSampleEngine ||
          r.pages.every(
            (p) =>
                (engine as MangaSampleEngine).originals(r.artworkId, p) != null,
          )) &&
      r.pages.length <= engine!.maximumPages &&
      r.pages.map((p) => p.index).toSet().length == r.pages.length &&
      r.pages.every(
        (p) => p.index >= 0 && p.source.hasScheme && p.source.userInfo.isEmpty,
      ) &&
      engine!.sourceLanguages.contains(r.sourceLanguage) &&
      r.targetLanguage != MangaLanguage.automatic &&
      engine!.targetLanguages.contains(r.targetLanguage);

  Future<bool> start(MangaTranslationRequest next) async {
    if (!canStart(next)) return false;
    request = next;
    regionFailure = null;
    _pages = next.pages.map((p) {
      final cached = _cache[_key(next, p)];
      return MangaTranslationPageState(
        p,
        cached == null
            ? MangaTranslationPhase.queued
            : cached.noText
            ? MangaTranslationPhase.noText
            : MangaTranslationPhase.translated,
        result: cached,
      );
    }).toList();
    await _run();
    return true;
  }

  Future<void> retryFailures() =>
      _retry((p) => p.phase == MangaTranslationPhase.failed);
  Future<void> resumeCancelled() =>
      _retry((p) => p.phase == MangaTranslationPhase.cancelled);
  Future<void> recognizeAgain(int index) => _retry(
    (p) => p.page.index == index && p.phase == MangaTranslationPhase.noText,
  );

  Future<void> _retry(bool Function(MangaTranslationPageState) selected) async {
    if (!_valid ||
        running ||
        request == null ||
        engine == null ||
        !_pages.any(selected)) {
      return;
    }
    _pages = _pages.map((p) {
      if (!selected(p)) return p;
      _cache.remove(_key(request!, p.page));
      return MangaTranslationPageState(p.page, MangaTranslationPhase.queued);
    }).toList();
    await _run();
  }

  void _set(
    int at,
    MangaTranslationPhase phase, {
    MangaTranslationResult? result,
    MangaTranslationFailure? failure,
  }) {
    _pages[at] = MangaTranslationPageState(
      _pages[at].page,
      phase,
      result: result,
      failure: failure,
    );
    notifyListeners();
  }

  Future<void> _run() async {
    final snapshot = request!;
    final operation = CancellationSignal();
    _operation = operation;
    bool current() =>
        _valid && identical(_operation, operation) && !operation.isCancelled;
    notifyListeners();
    for (var i = 0; i < _pages.length; i++) {
      if (!current()) break;
      if (_pages[i].phase != MangaTranslationPhase.queued) continue;
      final page = _pages[i].page;
      final pageSignal = CancellationSignal();
      final detach = operation.onCancel(pageSignal.cancel);
      final cancelled = Completer<void>();
      final detachWait = pageSignal.onCancel(() {
        if (!cancelled.isCompleted) cancelled.complete();
      });
      _set(i, MangaTranslationPhase.processing);
      try {
        final result = await Future.any<MangaTranslationResult>([
          Future.sync(() => engine!.translate(snapshot, page, pageSignal)),
          cancelled.future.then((_) => throw const RequestCancelled()),
        ]).timeout(timeout);
        if (!current()) break;
        if (!result.matches(page, snapshot.targetLanguage)) {
          throw const MangaTranslationException(
            MangaTranslationFailure.invalidResult,
          );
        }
        _cache[_key(snapshot, page)] = result;
        _set(
          i,
          result.noText
              ? MangaTranslationPhase.noText
              : MangaTranslationPhase.translated,
          result: result,
        );
      } catch (error) {
        pageSignal.cancel();
        if (!current()) break;
        _set(
          i,
          MangaTranslationPhase.failed,
          failure: error is TimeoutException
              ? MangaTranslationFailure.timeout
              : error is MangaTranslationException
              ? error.failure
              : MangaTranslationFailure.request,
        );
      } finally {
        detach();
        detachWait();
      }
    }
    if (identical(_operation, operation)) {
      _operation = null;
      _pages = _pages
          .map(
            (p) =>
                p.phase == MangaTranslationPhase.queued ||
                    p.phase == MangaTranslationPhase.processing
                ? MangaTranslationPageState(
                    p.page,
                    MangaTranslationPhase.cancelled,
                  )
                : p,
          )
          .toList();
      if (_valid) notifyListeners();
    }
  }

  void cancel() {
    final regionOperation = _regionOperation;
    _regionOperation = null;
    regionBusyId = null;
    regionOperation?.cancel();
    final operation = _operation;
    _operation = null;
    operation?.cancel();
    _pages = _pages
        .map(
          (p) =>
              p.phase == MangaTranslationPhase.queued ||
                  p.phase == MangaTranslationPhase.processing
              ? MangaTranslationPageState(
                  p.page,
                  MangaTranslationPhase.cancelled,
                )
              : p,
        )
        .toList();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    _cache.clear();
    super.dispose();
  }
}

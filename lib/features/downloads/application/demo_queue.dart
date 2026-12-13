import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/data/demo_artworks.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../domain/download_models.dart';

enum SampleIssue { network, disk, missing }

enum SampleTab { active, done, failed }

class SampleJob {
  SampleJob(
    this.detail, {
    required Set<int> pages,
    Set<int> saved = const {},
    this.issue,
    this.paused = false,
    this.quality = DownloadQuality.original,
    this.format = DownloadFormat.original,
  }) : pages = Set.unmodifiable(pages),
       saved = Set.unmodifiable(saved);
  final ArtworkDetail detail;
  final Set<int> pages, saved;
  final SampleIssue? issue;
  final bool paused;
  final DownloadQuality quality;
  final DownloadFormat format;
  String get id => detail.artwork.id;
  SampleTab get tab => issue != null
      ? SampleTab.failed
      : saved.length == pages.length
      ? SampleTab.done
      : SampleTab.active;
  SampleJob update({
    Set<int>? saved,
    SampleIssue? issue,
    bool paused = false,
  }) => SampleJob(
    detail,
    pages: pages,
    saved: saved ?? this.saved,
    issue: issue,
    paused: paused,
    format: format,
    quality: quality,
  );
}

typedef SampleQueueState = ({List<SampleJob> jobs, bool offline});
final demoQueueProvider = NotifierProvider<DemoQueue, SampleQueueState>(
  DemoQueue.new,
);

/// Deliberately independent of device storage, native jobs and network state.
class DemoQueue extends Notifier<SampleQueueState> {
  Timer? _tick;
  @override
  SampleQueueState build() {
    ref.watch(artworkAccountScopeProvider);
    ref.onDispose(() => _tick?.cancel());
    if (!ref.watch(demoInteractionsProvider) ||
        ref.watch(currentUserIdProvider) == null) {
      return (jobs: const <SampleJob>[], offline: false);
    }
    return _seed();
  }

  SampleQueueState _seed() {
    final samples = interactiveArtworkSamples();
    return (
      offline: false,
      jobs: List<SampleJob>.unmodifiable([
        SampleJob(
          samples[0],
          pages: {0, 1, 2, 3, 4},
          saved: {0, 1},
          issue: SampleIssue.network,
        ),
        SampleJob(samples[4], pages: {0}, issue: SampleIssue.disk),
        SampleJob(samples[3], pages: {0}, saved: {0}),
      ]),
    );
  }

  bool get _enabled =>
      ref.read(demoInteractionsProvider) &&
      ref.read(currentUserIdProvider) != null;
  void reset() {
    if (_enabled) {
      _tick?.cancel();
      state = _seed();
    }
  }

  void setOffline(bool value) {
    if (_enabled) {
      state = (jobs: state.jobs, offline: value);
      _schedule();
    }
  }

  bool enqueue(
    ArtworkDetail detail,
    int first,
    int last,
    DownloadQuality quality,
    DownloadFormat format,
  ) {
    if (!_enabled ||
        ref.read(artworkContentGateProvider(detail.artwork)) != null ||
        first < 0 ||
        last < first ||
        last >= detail.pages.length) {
      return false;
    }
    final pages = {for (var i = first; i <= last; i++) i};
    if (!pages.every(
      (i) =>
          detail.pages[i].index == i &&
          detail.pages[i].images.original?.scheme == 'asset',
    )) {
      return false;
    }
    final old = state.jobs.where((j) => j.id == detail.artwork.id).firstOrNull;
    final same = old != null && old.quality == quality && old.format == format;
    final job = SampleJob(
      detail,
      pages: {if (same) ...old.pages, ...pages},
      saved: same ? old.saved : const {},
      quality: quality,
      format: format,
    );
    _replace([job, ...state.jobs.where((j) => j.id != job.id)]);
    return true;
  }

  void pause(SampleJob job) {
    if (job.tab == SampleTab.active) {
      _change(job, job.update(paused: !job.paused));
    }
  }

  void retry(SampleJob job) {
    if (job.issue != null) {
      _change(job, job.update());
    }
  }

  void lose(SampleJob job) {
    if (job.tab == SampleTab.done) {
      _change(
        job,
        job.update(
          saved: {...job.saved}..remove(job.saved.last),
          issue: SampleIssue.missing,
        ),
      );
    }
  }

  void remove(SampleJob job) {
    if (_enabled && state.jobs.contains(job)) {
      _replace([...state.jobs]..remove(job));
    }
  }

  void _change(SampleJob old, SampleJob next) {
    if (!_enabled || !state.jobs.contains(old)) {
      return;
    }
    _replace([for (final job in state.jobs) identical(job, old) ? next : job]);
  }

  void _replace(List<SampleJob> jobs) {
    state = (jobs: List<SampleJob>.unmodifiable(jobs), offline: state.offline);
    _schedule();
  }

  void _schedule() {
    _tick?.cancel();
    if (state.offline) {
      return;
    }
    final job = state.jobs
        .where((j) => j.tab == SampleTab.active && !j.paused)
        .firstOrNull;
    if (job == null) {
      return;
    }
    _tick = Timer(const Duration(milliseconds: 900), () {
      if (!ref.mounted || state.offline || !state.jobs.contains(job)) {
        return;
      }
      final page = job.pages.firstWhere((i) => !job.saved.contains(i));
      _change(job, job.update(saved: {...job.saved, page}));
    });
  }
}

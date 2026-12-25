import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/demo_social.dart';
import '../application/demo_queue.dart';
import 'download_confirmation_dialog.dart';
import 'download_labels.dart';

Future<void> openSampleQueue(
  BuildContext context, {
  SampleTab initial = SampleTab.failed,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(builder: (_) => DemoQueuePage(initial: initial)),
);

/// Both download and export use this mock permission flow. No OS calls.
Future<bool> requestSampleAlbum(BuildContext context) async {
  final l = context.l10n;
  final owner = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(demoSocialOwnerProvider);
  if (owner == null) {
    return false;
  }
  for (final settings in [false, true]) {
    if (!context.mounted || ModalRoute.isCurrentOf(context) != true) {
      return false;
    }
    final ok = await showAppDialog<bool>(
      context: context,
      useSafeArea: false,
      builder: (ctx) => DownloadConfirmationDialog(
        key: ValueKey(
          settings ? 'demo-settings-dialog' : 'demo-permission-dialog',
        ),
        icon: AppGlyph.images,
        minHeight: 356,
        title: settings ? l.sampleSettings : l.sampleDenied,
        message: settings ? l.sampleAccess : l.sampleAccessNote,
        note: settings ? l.sampleAccessNote : l.sampleQueueNote,
        actions: [
          DownloadDialogAction(
            label: l.cancel,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          DownloadDialogAction(
            key: const ValueKey('demo-allow'),
            primary: true,
            label: settings ? l.sampleGrant : l.sampleSettings,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true ||
        !context.mounted ||
        owner !=
            ProviderScope.containerOf(
              context,
              listen: false,
            ).read(demoSocialOwnerProvider)) {
      return false;
    }
  }
  return true;
}

class DemoQueuePage extends ConsumerStatefulWidget {
  const DemoQueuePage({this.initial = SampleTab.failed, super.key});
  final SampleTab initial;
  @override
  ConsumerState<DemoQueuePage> createState() => _DemoQueuePageState();
}

class _DemoQueuePageState extends ConsumerState<DemoQueuePage> {
  late SampleTab tab = widget.initial;
  bool _allowed = false;
  Future<void> _save(SampleJob job) async {
    final ok = _allowed || await requestSampleAlbum(context);
    if (!ok ||
        !mounted ||
        ModalRoute.isCurrentOf(context) != true ||
        !ref.read(demoQueueProvider).jobs.contains(job) ||
        ref.read(artworkContentGateProvider(job.detail.artwork)) != null) {
      return;
    }
    _allowed = true;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.sampleSaved)));
  }

  Future<void> _retry(SampleJob job) async {
    final issue = job.issue;
    final l = context.l10n;
    if (issue == SampleIssue.disk || issue == SampleIssue.missing) {
      final disk = issue == SampleIssue.disk;
      final ok = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        builder: (ctx) => DownloadConfirmationDialog(
          key: ValueKey(disk ? 'demo-space-dialog' : 'demo-missing-dialog'),
          minHeight: 330,
          title: disk ? l.sampleDisk : l.sampleMissing,
          icon: AppGlyph.triangleAlert,
          message: disk ? l.sampleStorageNote : l.sampleMissingHint,
          note: l.sampleQueueNote,
          actions: [
            DownloadDialogAction(
              label: l.cancel,
              onPressed: () => Navigator.pop(ctx, false),
            ),
            DownloadDialogAction(
              key: const ValueKey('demo-fix'),
              primary: true,
              label: disk ? l.sampleFree : l.sampleRestore,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );
      if (!mounted || ok != true || ModalRoute.isCurrentOf(context) != true) {
        return;
      }
    }
    if (!ref.read(demoQueueProvider).jobs.contains(job)) {
      return;
    }
    ref.read(demoQueueProvider.notifier).retry(job);
    setState(() => tab = SampleTab.active);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    if (!ref.watch(demoInteractionsProvider)) {
      return const SizedBox.shrink();
    }
    ref.listen(demoSocialOwnerProvider, (_, _) => _allowed = false);
    final state = ref.watch(demoQueueProvider),
        controller = ref.read(demoQueueProvider.notifier);
    final visible = state.jobs
        .where(
          (job) =>
              ref.watch(artworkContentGateProvider(job.detail.artwork)) == null,
        )
        .toList();
    final jobs = visible.where((j) => j.tab == tab).toList();
    final compact =
        MediaQuery.textScalerOf(context).scale(12) > 18 ||
        MediaQuery.sizeOf(context).width < 360;
    ref.listen(demoQueueProvider, (prev, next) {
      if (tab == SampleTab.active &&
          prev != null &&
          prev.jobs.any((j) => j.tab == SampleTab.active) &&
          !next.jobs.any((j) => j.tab == SampleTab.active) &&
          next.jobs.any((j) => j.tab == SampleTab.done)) {
        setState(() => tab = SampleTab.done);
      }
    });
    String label(SampleTab t) => switch (t) {
      SampleTab.active => l.sampleActive,
      SampleTab.done => l.sampleDone,
      SampleTab.failed => l.sampleError,
    };
    String status(SampleJob j) => switch (j.issue) {
      SampleIssue.disk => l.sampleDisk,
      SampleIssue.network => l.sampleNetwork,
      SampleIssue.missing => l.sampleMissing,
      null =>
        j.paused
            ? l.paused
            : j.tab == SampleTab.active && state.offline
            ? l.sampleWaiting
            : label(j.tab),
    };
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leading: BackButton(onPressed: () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          l.sampleQueue,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: l.sampleRestart,
            onPressed: () {
              controller.reset();
              setState(() {
                tab = SampleTab.failed;
                _allowed = false;
              });
            },
            icon: const Icon(Icons.restart_alt, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          children: [
            Container(
              key: const ValueKey('demo-storage'),
              constraints: const BoxConstraints(minHeight: 82),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          state.offline
                              ? l.sampleNetworkNote
                              : l.sampleQueueNote,
                          style: const TextStyle(fontSize: 11, height: 1.5),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('demo-offline'),
                        onPressed: () => controller.setOffline(!state.offline),
                        child: Text(
                          state.offline ? l.sampleOnline : l.sampleOffline,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              key: const ValueKey('demo-tabs'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  for (final t in SampleTab.values)
                    Semantics(
                      selected: t == tab,
                      child: TextButton(
                        key: ValueKey('demo-tab-${t.name}'),
                        style: TextButton.styleFrom(
                          foregroundColor: t == tab
                              ? c.primary
                              : c.onSurfaceVariant,
                        ).withoutPressOverlay(),
                        onPressed: () => setState(() => tab = t),
                        child: Text(
                          '${label(t)}  ${visible.where((job) => job.tab == t).length}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: t == tab
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(36),
                child: Text(l.sampleEmpty, textAlign: TextAlign.center),
              ),
            if (jobs.isNotEmpty && tab == SampleTab.failed)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Text(
                  l.sampleRemaining,
                  style: TextStyle(color: c.onSurfaceVariant, fontSize: 11),
                ),
              ),
            for (final j in jobs)
              Padding(
                key: ValueKey('sample-job-${j.id}'),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: compact ? 48 : 68,
                            height: 66,
                            child: AppImage(
                              uri: j.detail.artwork.images.medium,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                j.detail.artwork.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${j.saved.length} / ${j.pages.length} · ${downloadQualityLabel(j.quality)} · ${downloadFormatLabel(j.format)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                status(j),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: j.issue != null ? c.error : c.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l.delete,
                          onPressed: () => controller.remove(j),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                      ],
                    ),
                    if (j.tab == SampleTab.active)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(
                          value: j.saved.length / j.pages.length,
                          semanticsLabel: l.sampleProgress,
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 4,
                      children: [
                        if (j.saved.isNotEmpty)
                          TextButton(
                            key: ValueKey('demo-view-${j.id}'),
                            onPressed: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _SavedPages(job: j),
                              ),
                            ),
                            child: Text(l.sampleSee),
                          ),
                        if (j.tab == SampleTab.active)
                          TextButton(
                            key: ValueKey('demo-pause-${j.id}'),
                            onPressed: () => controller.pause(j),
                            child: Text(
                              j.paused ? l.sampleResume : l.samplePaused,
                            ),
                          ),
                        if (j.issue != null)
                          TextButton(
                            key: ValueKey('demo-retry-${j.id}'),
                            onPressed: () => _retry(j),
                            child: Text(
                              j.issue == SampleIssue.missing
                                  ? l.sampleRestore
                                  : j.issue == SampleIssue.disk
                                  ? l.sampleFree
                                  : l.retry,
                            ),
                          ),
                        if (j.tab == SampleTab.done) ...[
                          TextButton(
                            key: ValueKey('demo-lose-${j.id}'),
                            onPressed: () {
                              controller.lose(j);
                              setState(() => tab = SampleTab.failed);
                            },
                            child: Text(l.sampleRemove),
                          ),
                          TextButton(
                            key: ValueKey('demo-album-${j.id}'),
                            onPressed: () => _save(j),
                            child: Text(l.sampleAlbum),
                          ),
                        ],
                      ],
                    ),
                    Divider(height: 1, color: c.outlineVariant),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SavedPages extends ConsumerWidget {
  const _SavedPages({required this.job});
  final SampleJob job;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = job.saved.toList()..sort();
    final visible =
        ref
            .watch(demoQueueProvider)
            .jobs
            .any(
              (j) =>
                  j.id == job.id &&
                  j.saved.containsAll(items) &&
                  identical(j.detail, job.detail),
            ) &&
        ref.watch(artworkContentGateProvider(job.detail.artwork)) == null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: BackButton(
          key: const ValueKey('demo-saved-back'),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(context.l10n.sampleSee),
      ),
      body: !visible
          ? const SizedBox.shrink()
          : SafeArea(
              child: PageView(
                children: [
                  for (final i in items)
                    Column(
                      children: [
                        Expanded(
                          child: AppImage(
                            uri: job.detail.pages[i].images.original,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Text(
                          '${i + 1} / ${job.detail.pages.length}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../application/ugoira_controller.dart';
import '../domain/ugoira.dart';
import 'ugoira_frame_player.dart';
import 'ugoira_labels.dart';
import '../../settings/application/app_preferences_provider.dart';

class UgoiraPlayerPage extends ConsumerWidget {
  const UgoiraPlayerPage({required this.artworkId, super.key});
  final String artworkId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(artworkProvider(artworkId));
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.ugoiraPlayerPageTitle)),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(artworkProvider(artworkId)),
            child: Text(context.l10n.ugoiraPlayerPageChild),
          ),
        ),
        data: (value) {
          if (ref.watch(artworkContentGateProvider(value.artwork)) != null) {
            return ArtworkContentGuard(
              artwork: value.artwork,
              child: const SizedBox.shrink(),
            );
          }
          if (value.artwork.kind != ArtworkKind.ugoira) {
            return Center(child: Text(context.l10n.ugoiraPlayerPageChild2));
          }
          return _UgoiraSession(key: ValueKey(value.artwork.id), detail: value);
        },
      ),
    );
  }
}

class _UgoiraSession extends ConsumerStatefulWidget {
  const _UgoiraSession({required this.detail, super.key});
  final ArtworkDetail detail;
  @override
  ConsumerState<_UgoiraSession> createState() => _UgoiraSessionState();
}

class _UgoiraSessionState extends ConsumerState<_UgoiraSession>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (const {
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    }.contains(state)) {
      ref.read(ugoiraProvider(widget.detail.artwork.id).notifier).suspend();
    }
  }

  Future<void> _export() async {
    final accepted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.ugoiraLabelsUgoiraPhaseLabel5,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(context.l10n.ugoiraPlayerPageChildren),
                const SizedBox(height: 12),
                Text(context.l10n.ugoiraPlayerPageChildren2),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(context.l10n.ugoiraPlayerPageChild3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (accepted == true && mounted) {
      await ref
          .read(ugoiraProvider(widget.detail.artwork.id).notifier)
          .exportGif(widget.detail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.detail.artwork.id;
    final value = ref.watch(ugoiraProvider(id));
    final controller = ref.read(ugoiraProvider(id).notifier);
    final progress = value.progress;
    if (ModalRoute.of(context)?.isCurrent == false && value.isBusy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == false) {
          controller.suspend();
        }
      });
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.detail.artwork.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (value.clip case final clip?) ...[
              UgoiraFramePlayer(
                clip: clip,
                autoplay:
                    ref.watch(allowAnimationAutoplayProvider) &&
                    !MediaQuery.disableAnimationsOf(context),
                active: ModalRoute.of(context)?.isCurrent ?? true,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.ugoiraPlayerPageChildren3(
                  (clip.width).toString(),
                  (clip.height).toString(),
                  ((clip.metadata.durationMs / 1000).toStringAsFixed(2))
                      .toString(),
                ),
              ),
              const SizedBox(height: 8),
              Text(context.l10n.ugoiraPlayerPageChildren4),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('ugoira-export'),
                    onPressed: value.isBusy ? null : _export,
                    icon: const Icon(Icons.gif_box_outlined),
                    label: Text(context.l10n.ugoiraLabelsUgoiraPhaseLabel5),
                  ),
                  TextButton(
                    onPressed: () => context.push('/downloads'),
                    child: Text(context.l10n.downloads),
                  ),
                ],
              ),
            ],
            if (progress != null) ...[
              const SizedBox(height: 16),
              Text(ugoiraPhaseLabel(progress.phase)),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: progress.fraction),
              if (progress.total != null)
                Text('${((progress.fraction ?? 0) * 100).round()}%'),
              if (progress.phase != UgoiraPhase.saving)
                TextButton(
                  key: const ValueKey('ugoira-cancel'),
                  onPressed: controller.cancel,
                  child: Text(context.l10n.ugoiraPlayerPageChild4),
                ),
            ],
            if (value.canceled)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(context.l10n.ugoiraPlayerPageChild5),
              ),
            if (value.failure case final failure?) ...[
              const SizedBox(height: 12),
              Text(ugoiraFailureLabel(failure)),
              if (failure.kind == UgoiraFailureKind.authenticationRequired)
                TextButton(
                  onPressed: () => context.push('/settings/account'),
                  child: Text(context.l10n.ugoiraPlayerPageChild6),
                ),
            ],
            if (!value.isBusy && value.clip == null)
              TextButton(
                onPressed: controller.load,
                child: Text(context.l10n.ugoiraPlayerPageChild7),
              ),
            if (value.savedJobId case final jobId?) ...[
              const SizedBox(height: 12),
              Text(context.l10n.ugoiraPlayerPageChildren5),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => context.push(
                      '/downloads/${Uri.encodeComponent(jobId)}/view',
                    ),
                    child: Text(context.l10n.ugoiraPlayerPageChild8),
                  ),
                  TextButton(
                    onPressed: value.isBusy ? null : controller.saveToAlbum,
                    child: Text(context.l10n.downloadsPageTitle3),
                  ),
                ],
              ),
              if (value.albumSaved) Text(context.l10n.downloadsPageContent5),
            ],
          ],
        ),
      ),
    );
  }
}

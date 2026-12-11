import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image_action.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';

import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../../artworks/presentation/widgets/artwork_share_sheet.dart';
import '../application/download_controller.dart';
import '../application/download_action_scope.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_options_sheet.dart';

class ArtworkSaveButton extends ConsumerStatefulWidget {
  const ArtworkSaveButton({
    required this.detail,
    this.currentPage = 0,
    this.overlay = false,
    this.viewerStyle = false,
    this.detailStyle = false,
    super.key,
  });

  final ArtworkDetail detail;
  final int currentPage;
  final bool overlay;
  final bool viewerStyle;
  final bool detailStyle;

  @override
  ConsumerState<ArtworkSaveButton> createState() => _ArtworkSaveButtonState();
}

class _ArtworkSaveButtonState extends ConsumerState<ArtworkSaveButton> {
  bool _submitting = false;
  bool _choosing = false;
  int _operation = 0;

  Future<void> _save({bool options = false}) async {
    if (_submitting || _choosing) return;
    final scope = ref.read(downloadActionScopeProvider);
    final manager = ref.read(downloadManagerProvider);
    final operation = ++_operation;
    final detail = widget.detail;
    final currentPage = widget.currentPage;
    setState(() {
      _choosing = options;
      _submitting = !options;
    });
    final controller = ref.read(downloadControllerProvider.notifier);
    try {
      DownloadOptions? selection;
      if (options) {
        selection = await showDownloadOptions(
          context,
          detail: widget.detail,
          currentPage: widget.currentPage,
          initialQuality: ref
              .read(downloadControllerProvider)
              .preferences
              .quality,
        );
        if (!mounted ||
            selection == null ||
            operation != _operation ||
            scope != ref.read(downloadActionScopeProvider)) {
          return;
        }
      }
      setState(() {
        _choosing = false;
        _submitting = true;
      });
      final previousJobs = manager?.state.jobs ?? const <DownloadJob>[];
      final id = selection == null
          ? await controller.saveOriginal(detail, currentPage: currentPage)
          : await controller.enqueue(
              detail,
              quality: selection.quality,
              format: selection.format,
              fromPage: selection.fromPage,
              toPage: selection.toPage,
            );
      if (!mounted ||
          operation != _operation ||
          scope != ref.read(downloadActionScopeProvider)) {
        return;
      }
      // The manager publishes on an asynchronous stream. Read the captured
      // manager after awaiting the action so its failure cannot lag one event.
      final DownloadState outcome = manager != null
          ? manager.state
          : ref.read(downloadControllerProvider);
      final error = outcome.error;
      final succeeded = error == null && id != null;
      final currentJob = outcome.jobs.where((job) => job.id == id).firstOrNull;
      final alreadyListed =
          currentJob != null &&
          previousJobs.any(
            (job) =>
                job.id == id && job.pages.length == currentJob.pages.length,
          );
      presentAppActionFeedback(
        ScaffoldMessenger.of(context),
        appActionFeedback(
          message: succeeded
              ? alreadyListed
                    ? context.l10n.actionFeedbackDownloadExisting
                    : context.l10n.actionFeedbackDownloadQueued
              : error == null
              ? context.l10n.artworkDownloadActionsContent2
              : error.kind == DownloadFailureKind.storage
              ? context.l10n.actionFeedbackLocalSaveFailed
              : downloadFailureLabel(error),
          tone: succeeded
              ? AppActionFeedbackTone.success
              : AppActionFeedbackTone.failure,
          action: id == null
              ? null
              : SnackBarAction(
                  label: context.l10n.artworkDownloadActionsLabel,
                  onPressed: () {
                    if (mounted &&
                        scope == ref.read(downloadActionScopeProvider)) {
                      context.push('/downloads');
                    }
                  },
                ),
        ),
      );
    } finally {
      if (mounted && operation == _operation) {
        setState(() {
          _submitting = false;
          _choosing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(downloadActionScopeProvider, (_, _) {
      _operation++;
      setState(() {
        _submitting = false;
        _choosing = false;
      });
    });
    final state = ref.watch(downloadControllerProvider);
    final pages = widget.detail.pages;
    final page =
        pages.where((page) => page.index == widget.currentPage).firstOrNull ??
        (widget.currentPage == 0 && pages.isEmpty
            ? ArtworkPage(index: 0, images: widget.detail.artwork.images)
            : null);
    final ready =
        ref.watch(downloadManagerProvider) != null &&
        !state.isLoading &&
        !_submitting &&
        !_choosing;
    if (widget.viewerStyle) {
      return AppImageAction(
        key: ValueKey('save-original-${widget.detail.artwork.id}'),
        label: context.l10n.viewerDownload,
        tooltip: context.l10n.artworkDownloadActionsTooltip,
        icon: _submitting
            ? const CircularProgressIndicator(strokeWidth: 2)
            : const AppGlyphIcon(
                AppGlyph.downloadOutline,
                size: 20,
                color: Colors.white,
              ),
        onPressed: !ready
            ? null
            : () {
                if (page?.images.original == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.l10n.artworkDownloadActionsContent3,
                      ),
                    ),
                  );
                  return;
                }
                _save();
              },
        onLongPress: ready ? () => _save(options: true) : null,
      );
    }
    if (widget.detailStyle) {
      return Semantics(
        button: true,
        label: context.l10n.artworkDownloadActionsTooltip,
        onLongPress: ready ? () => _save(options: true) : null,
        child: GestureDetector(
          onLongPress: ready ? () => _save(options: true) : null,
          child: TextButton(
            key: ValueKey('save-original-${widget.detail.artwork.id}'),
            onPressed: !ready
                ? null
                : () {
                    if (page?.images.original == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.l10n.artworkDownloadActionsContent3,
                          ),
                        ),
                      );
                    } else {
                      _save();
                    }
                  },
            style: TextButton.styleFrom(
              minimumSize: const Size(76, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: widget.overlay
                  ? Colors.white
                  : Theme.of(context).colorScheme.primary,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: widget.overlay
                    ? const Color(0x88000000)
                    : Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _submitting
                    ? context.l10n.artistFollowButtonBuild
                    : context.l10n.artworkDownloadActionsTooltip,
                style: const TextStyle(fontSize: 12, height: 17 / 12),
              ),
            ),
          ),
        ),
      );
    }
    return IconButton(
      key: ValueKey('save-original-${widget.detail.artwork.id}'),
      tooltip: context.l10n.artworkDownloadActionsTooltip,
      onLongPress: ready ? () => _save(options: true) : null,
      onPressed: !ready
          ? null
          : () {
              if (page?.images.original == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.l10n.artworkDownloadActionsContent3),
                  ),
                );
                return;
              }
              _save();
            },
      style: widget.overlay
          ? IconButton.styleFrom(
              backgroundColor: const Color(0x88000000),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
            )
          : null,
      icon: _submitting
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_outlined),
    );
  }
}

class ArtworkShareButton extends ConsumerStatefulWidget {
  const ArtworkShareButton({
    required this.detail,
    this.light = false,
    this.viewerStyle = false,
    super.key,
  });
  final ArtworkDetail detail;
  final bool light;
  final bool viewerStyle;

  @override
  ConsumerState<ArtworkShareButton> createState() => _ArtworkShareButtonState();
}

class _ArtworkShareButtonState extends ConsumerState<ArtworkShareButton> {
  bool _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    await showArtworkShareSheet(context, widget.detail);
    if (!mounted) return;
    setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) => widget.viewerStyle
      ? AppImageAction(
          key: ValueKey('share-artwork-${widget.detail.artwork.id}'),
          label: context.l10n.share,
          tooltip: _sharing
              ? context.l10n.artworkDownloadActionsLabel2
              : context.l10n.share,
          icon: const AppGlyphIcon(
            AppGlyph.shareOutline,
            size: 20,
            color: Colors.white,
          ),
          onPressed: _sharing ? null : _share,
        )
      : TextButton.icon(
          key: ValueKey('share-artwork-${widget.detail.artwork.id}'),
          onPressed: _sharing ? null : _share,
          style: widget.light
              ? TextButton.styleFrom(foregroundColor: Colors.white)
              : null,
          icon: const Icon(Icons.share_outlined, size: 20),
          label: Text(
            _sharing
                ? context.l10n.artworkDownloadActionsLabel2
                : context.l10n.share,
          ),
        );
}

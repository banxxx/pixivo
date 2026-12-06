import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_options_sheet.dart';

class ArtworkSaveButton extends ConsumerStatefulWidget {
  const ArtworkSaveButton({
    required this.detail,
    this.currentPage = 0,
    this.overlay = false,
    super.key,
  });

  final ArtworkDetail detail;
  final int currentPage;
  final bool overlay;

  @override
  ConsumerState<ArtworkSaveButton> createState() => _ArtworkSaveButtonState();
}

class _ArtworkSaveButtonState extends ConsumerState<ArtworkSaveButton> {
  bool _submitting = false;

  Future<void> _save({bool options = false}) async {
    if (_submitting) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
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
          scope != ref.read(artworkAccountScopeProvider)) {
        return;
      }
    }
    setState(() => _submitting = true);
    final id = selection == null
        ? await controller.saveOriginal(
            widget.detail,
            currentPage: widget.currentPage,
          )
        : await controller.enqueue(
            widget.detail,
            quality: selection.quality,
            format: selection.format,
            fromPage: selection.fromPage,
            toPage: selection.toPage,
          );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (scope != ref.read(artworkAccountScopeProvider)) return;
    final error = ref.read(downloadControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null && id != null
              ? context.l10n.artworkDownloadActionsContent
              : error == null
              ? context.l10n.artworkDownloadActionsContent2
              : downloadFailureLabel(error),
        ),
        action: id == null
            ? null
            : SnackBarAction(
                label: context.l10n.artworkDownloadActionsLabel,
                onPressed: () => context.push('/downloads'),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        !_submitting;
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
    super.key,
  });
  final ArtworkDetail detail;
  final bool light;

  @override
  ConsumerState<ArtworkShareButton> createState() => _ArtworkShareButtonState();
}

class _ArtworkShareButtonState extends ConsumerState<ArtworkShareButton> {
  bool _sharing = false;

  Future<void> _share() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final box = context.findRenderObject() as RenderBox?;
    final rect = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    final outcome = await ref
        .read(downloadControllerProvider.notifier)
        .shareArtwork(
          widget.detail,
          origin: rect == null
              ? null
              : ShareOrigin(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                ),
        );
    if (!mounted) return;
    setState(() => _sharing = false);
    if (scope != ref.read(artworkAccountScopeProvider)) return;
    if (outcome == DownloadShareOutcome.unavailable) {
      final error = ref.read(downloadControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? context.l10n.artworkDownloadActionsContent4
                : downloadFailureLabel(error),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: ValueKey('share-artwork-${widget.detail.artwork.id}'),
    onPressed: _sharing || ref.watch(downloadManagerProvider) == null
        ? null
        : _share,
    style: widget.light
        ? TextButton.styleFrom(foregroundColor: Colors.white)
        : null,
    icon: const Icon(Icons.share_outlined, size: 20),
    label: Text(
      _sharing ? context.l10n.artworkDownloadActionsLabel2 : context.l10n.share,
    ),
  );
}

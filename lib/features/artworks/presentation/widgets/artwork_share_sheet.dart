import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_action_feedback.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../content_control/application/official_content_actions_provider.dart';
import '../../../downloads/application/download_controller.dart';
import '../../../downloads/domain/download_models.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/artwork_actions_provider.dart';
import '../../application/artwork_providers.dart';
import '../../domain/artwork_detail.dart';
import 'artwork_action_sheet.dart';
import 'artwork_share_image_preview.dart';

Future<void> showArtworkShareSheet(
  BuildContext context,
  ArtworkDetail detail, {
  ScaffoldMessengerState? feedbackMessenger,
}) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (_) =>
      ArtworkShareSheet(detail: detail, feedbackMessenger: feedbackMessenger),
);

enum _ShareAction { system, copy, poster, qr, browser, report }

class ArtworkShareSheet extends ConsumerStatefulWidget {
  const ArtworkShareSheet({
    required this.detail,
    this.feedbackMessenger,
    super.key,
  });
  final ArtworkDetail detail;
  final ScaffoldMessengerState? feedbackMessenger;
  @override
  ConsumerState<ArtworkShareSheet> createState() => _ArtworkShareSheetState();
}

class _ArtworkShareSheetState extends ConsumerState<ArtworkShareSheet> {
  bool _busy = false, _confirmReport = false, _previewOpen = false;
  String? _message;
  final _shareAnchor = GlobalKey();
  Object get _identity => (
    ref.read(artworkAccountScopeProvider),
    ref.read(currentUserIdProvider),
    ref.read(artworkRepositoryProvider),
    ref.read(artworkLinkActionsProvider),
    ref.read(artworkShareImageActionsProvider),
    ref.read(downloadManagerProvider),
    ref.read(officialContentActionsProvider),
  );

  Future<void> _act(_ShareAction action) async {
    if (_busy || _previewOpen) return;
    final owner = _identity, l = context.l10n, id = widget.detail.artwork.id;
    if (action == _ShareAction.poster || action == _ShareAction.qr) {
      setState(() => _previewOpen = true);
      try {
        await showArtworkShareImagePreview(
          context,
          widget.detail,
          kind: action == _ShareAction.poster
              ? ArtworkShareImageKind.poster
              : ArtworkShareImageKind.qr,
          feedbackMessenger: widget.feedbackMessenger,
        );
      } catch (_) {
        if (mounted && owner == _identity) {
          setState(() => _message = l.detailActionFailed);
        }
      } finally {
        if (mounted && owner == _identity) {
          setState(() => _previewOpen = false);
        }
      }
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    String? result;
    var copied = false;
    try {
      final links = ref.read(artworkLinkActionsProvider);
      switch (action) {
        case _ShareAction.system:
          final box =
              _shareAnchor.currentContext?.findRenderObject() as RenderBox?;
          if (box == null || !box.hasSize) return;
          final rect = box.localToGlobal(Offset.zero) & box.size;
          final outcome = await ref
              .read(downloadControllerProvider.notifier)
              .shareArtwork(
                widget.detail,
                origin: ShareOrigin(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                ),
              );
          if (outcome == DownloadShareOutcome.unavailable) {
            result = l.detailActionFailed;
          }
        case _ShareAction.copy:
          if (links == null) return;
          await links.copyLink(id);
          copied = true;
        case _ShareAction.poster:
        case _ShareAction.qr:
          return;
        case _ShareAction.browser:
          if (links == null) return;
          if (!await links.open(id)) result = l.detailActionFailed;
        case _ShareAction.report:
          final opened = await ref
              .read(officialContentActionsProvider)
              .openArtworkForReport(id);
          result = opened ? l.artworkContentMenuSelect : l.detailActionFailed;
      }
    } catch (_) {
      result = l.detailActionFailed;
    } finally {
      if (mounted && owner == _identity) {
        if (copied) {
          final messenger =
              widget.feedbackMessenger ?? ScaffoldMessenger.maybeOf(context);
          Navigator.pop(context);
          presentAppActionFeedback(
            messenger,
            appActionFeedback(message: l.detailLinkCopied),
          );
        } else {
          setState(() {
            _busy = false;
            _message = result;
            _confirmReport = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n,
        colors = Theme.of(context).colorScheme,
        work = widget.detail.artwork;
    final valid = RegExp(r'^[1-9]\d*$').hasMatch(work.id);
    final links = ref.watch(artworkLinkActionsProvider);
    Widget target(
      String key,
      String label,
      Widget icon,
      VoidCallback? onTap, {
      String? hint,
    }) => SizedBox(
      width: 72,
      child: Tooltip(
        message: hint ?? label,
        child: TextButton(
          key: ValueKey(key),
          onPressed: _busy || _previewOpen ? null : onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 4),
            foregroundColor: colors.onSurface,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.surfaceContainerLow,
                ),
                child: Center(child: icon),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
    Widget linkRow(
      String key,
      String title,
      String subtitle,
      AppGlyph glyph,
      VoidCallback? action,
    ) => TextButton(
      key: ValueKey(key),
      onPressed: _busy ? null : action,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        minimumSize: const Size(48, 48),
        foregroundColor: colors.onSurface,
      ),
      child: Row(
        children: [
          AppGlyphIcon(glyph, size: 16),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, height: 17 / 12),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const AppGlyphIcon(AppGlyph.chevronRight, size: 14),
        ],
      ),
    );
    return ArtworkActionSheet(
      title: l.detailShareTitle,
      sheetKey: 'artwork-share-sheet',
      busy: _busy,
      footer: SizedBox(
        width: double.infinity,
        child: TextButton(
          key: const ValueKey('artwork-share-cancel'),
          style: artworkSheetButtonStyle(context, secondary: true),
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtworkActionPreview(
              artwork: work,
              metadata: [
                work.artist.name,
                if (work.pageCount != null) '${work.pageCount}P',
              ].join(' · '),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                KeyedSubtree(
                  key: _shareAnchor,
                  child: target(
                    'artwork-share-system',
                    l.detailSystemShare,
                    const AppGlyphIcon(AppGlyph.shareOutline, size: 19),
                    ref.watch(downloadManagerProvider) == null
                        ? null
                        : () => _act(_ShareAction.system),
                  ),
                ),
                target(
                  'artwork-share-copy',
                  l.detailCopyLink,
                  const AppGlyphIcon(AppGlyph.copy, size: 19),
                  valid && links != null ? () => _act(_ShareAction.copy) : null,
                ),
                target(
                  'artwork-share-poster',
                  l.detailPoster,
                  const AppGlyphIcon(AppGlyph.image, size: 19),
                  valid ? () => _act(_ShareAction.poster) : null,
                ),
                target(
                  'artwork-share-qr',
                  l.detailQr,
                  const Icon(Icons.qr_code, size: 19),
                  valid ? () => _act(_ShareAction.qr) : null,
                ),
              ],
            ),
            const Divider(height: 17),
            linkRow(
              'artwork-share-browser',
              l.detailOpenBrowser,
              l.detailOpenBrowserHint,
              AppGlyph.externalLink,
              valid && links != null ? () => _act(_ShareAction.browser) : null,
            ),
            linkRow(
              'artwork-share-report',
              l.artworkContentMenuChild4,
              l.detailReportHint,
              AppGlyph.shieldBan,
              valid ? () => setState(() => _confirmReport = true) : null,
            ),
            if (_confirmReport) ...[
              Text(l.artworkContentMenuContent),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _confirmReport = false),
                      child: Text(l.cancel),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('artwork-report-confirm'),
                      onPressed: _busy ? null : () => _act(_ShareAction.report),
                      child: Text(l.artworkContentMenuChild5),
                    ),
                  ),
                ],
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _message!,
                  key: const ValueKey('artwork-share-feedback'),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

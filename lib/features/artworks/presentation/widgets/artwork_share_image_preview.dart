import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/images/image_cache_service_provider.dart';
import '../../../../shared/widgets/app_action_feedback.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../auth/application/auth_providers.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/artwork_actions_provider.dart';
import '../../application/artwork_providers.dart';
import '../../domain/artwork.dart';
import '../../domain/artwork_detail.dart';
import '../../domain/artwork_link_actions.dart';
import '../../domain/artwork_share_image_actions.dart';
import 'artwork_action_sheet.dart';
import 'artwork_image.dart';
import 'artwork_share_session.dart';

enum ArtworkShareImageKind { poster, qr }

Future<void> showArtworkShareImagePreview(
  BuildContext context,
  ArtworkDetail detail, {
  required ArtworkShareImageKind kind,
  required ArtworkShareSession session,
  ScaffoldMessengerState? feedbackMessenger,
}) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (_) => ArtworkShareImagePreview(
    detail: detail,
    kind: kind,
    session: session,
    feedbackMessenger: feedbackMessenger,
  ),
);

class ArtworkShareImagePreview extends ConsumerStatefulWidget {
  const ArtworkShareImagePreview({
    required this.detail,
    required this.kind,
    required this.session,
    this.feedbackMessenger,
    super.key,
  });

  final ArtworkDetail detail;
  final ArtworkShareImageKind kind;
  final ArtworkShareSession session;
  final ScaffoldMessengerState? feedbackMessenger;

  @override
  ConsumerState<ArtworkShareImagePreview> createState() =>
      _ArtworkShareImagePreviewState();
}

class _ArtworkShareImagePreviewState
    extends ConsumerState<ArtworkShareImagePreview> {
  final _previewKey = GlobalKey();
  final _shareAnchor = GlobalKey();
  bool _busy = false;
  bool _coverReady = false;
  int _coverPhaseVersion = 0;
  AppImagePhase? _lastCoverPhase;
  String? _message;
  int _operation = 0;
  int _buildVersion = 0;
  ModalRoute<dynamic>? _route;
  bool get _active => mounted && widget.session.current(_route);

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ArtworkShareImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detail, widget.detail) ||
        oldWidget.kind != widget.kind) {
      widget.session.invalidate();
    }
  }

  void _close() {
    if (!_active || _busy) return;
    _operation++;
    widget.session.close(_route);
  }

  Object get _identity => (
    ref.read(artworkAccountScopeProvider),
    ref.read(currentUserIdProvider),
    ref.read(artworkRepositoryProvider),
    ref.read(imageCacheServiceProvider),
    ref.read(artworkShareImageActionsProvider),
    ref.read(artworkLinkActionsProvider),
    widget.detail.artwork.id,
  );

  bool _isCurrent(Object identity, int operation) =>
      _active && identity == _identity && operation == _operation;

  void _observeCover(AppImagePhase phase) {
    if (_lastCoverPhase == phase) return;
    _lastCoverPhase = phase;
    final ready = phase == AppImagePhase.ready;
    final version = ++_coverPhaseVersion;
    if (ready == _coverReady) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.session.valid &&
          version == _coverPhaseVersion &&
          _coverReady != ready) {
        setState(() => _coverReady = ready);
      }
    });
  }

  Future<Uint8List> _capturePng() async {
    final object = _previewKey.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary || !object.hasSize) {
      throw StateError('The share preview is not ready.');
    }
    final image = await object.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Unable to encode the preview.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _share() async {
    if (!_active || _busy) return;
    final owner = _identity;
    final operation = ++_operation;
    final l = context.l10n;
    final actions = ref.read(artworkShareImageActionsProvider);
    if (actions == null ||
        widget.kind == ArtworkShareImageKind.poster && !_coverReady) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final bytes = await _capturePng();
      if (!_isCurrent(owner, operation)) return;
      final origin = _shareRect();
      final result = await widget.session.external(
        () => actions.sharePng(
          artworkId: widget.detail.artwork.id,
          title: widget.detail.artwork.title,
          bytes: bytes,
          origin: origin,
        ),
      );
      if (!_isCurrent(owner, operation)) return;
      if (result == ArtworkImageShareResult.unavailable) {
        setState(() => _message = l.detailActionFailed);
      }
    } catch (_) {
      if (_isCurrent(owner, operation)) {
        setState(() => _message = l.detailActionFailed);
      }
    } finally {
      if (_isCurrent(owner, operation)) setState(() => _busy = false);
    }
  }

  ArtworkShareOrigin? _shareRect() {
    final box = _shareAnchor.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return ArtworkShareOrigin(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
    );
  }

  Future<void> _copyLink() async {
    if (!_active || _busy) return;
    final links = ref.read(artworkLinkActionsProvider);
    if (links == null) return;
    final owner = _identity, l = context.l10n;
    final operation = ++_operation;
    final messenger =
        widget.feedbackMessenger ?? ScaffoldMessenger.maybeOf(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    var copied = false;
    try {
      await links.copyLink(widget.detail.artwork.id);
      copied = true;
    } catch (_) {
      if (_isCurrent(owner, operation)) {
        setState(() => _message = l.detailActionFailed);
      }
    } finally {
      if (_isCurrent(owner, operation)) {
        setState(() => _busy = false);
        if (copied && mounted) {
          final surface = AppActionFeedback.surface(context);
          widget.session.close(_route);
          presentAppActionFeedback(
            messenger,
            appActionFeedback(
              message: l.detailLinkCopied,
              backgroundColor: surface,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ModalRoute.isCurrentOf(context);
    _route = ModalRoute.of(context);
    widget.session.attach(_route);
    widget.session.check();
    final version = ++_buildVersion;
    VoidCallback guard(VoidCallback action) => () {
      if (version == _buildVersion && _active && !_busy) {
        widget.session.beginLocalAction();
        action();
      }
    };
    ref.listen(imageCacheServiceProvider, (_, _) {
      final route = ModalRoute.of(context), navigator = Navigator.of(context);
      _coverReady = false;
      _coverPhaseVersion++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route?.isActive == true) navigator.removeRoute(route!);
      });
    });
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    ref.watch(artworkRepositoryProvider);
    ref.watch(imageCacheServiceProvider);
    final l = context.l10n;
    final work = widget.detail.artwork;
    final validId = RegExp(r'^[1-9]\d*$').hasMatch(work.id);
    final links = ref.watch(artworkLinkActionsProvider);
    final shareActions = ref.watch(artworkShareImageActionsProvider);
    final title = widget.kind == ArtworkShareImageKind.poster
        ? l.detailPoster
        : l.detailQr;
    final canShare =
        validId &&
        shareActions != null &&
        (widget.kind == ArtworkShareImageKind.qr || _coverReady);
    final stackedActions =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final copyButton = OutlinedButton.icon(
      key: const ValueKey('artwork-share-image-copy'),
      onPressed: !_active || _busy || !validId || links == null
          ? null
          : guard(_copyLink),
      icon: const AppGlyphIcon(AppGlyph.copy, size: 16),
      label: Text(l.detailCopyLink),
    );
    final shareButton = KeyedSubtree(
      key: _shareAnchor,
      child: FilledButton.icon(
        key: const ValueKey('artwork-share-image-send'),
        onPressed: !_active || _busy || !canShare ? null : guard(_share),
        icon: const AppGlyphIcon(AppGlyph.shareOutline, size: 16),
        label: Text(l.share),
      ),
    );

    return ArtworkActionSheet(
      title: title,
      sheetKey: 'artwork-share-image-${widget.kind.name}',
      busy: _busy,
      onClose: guard(_close),
      footer: stackedActions
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [copyButton, const SizedBox(height: 8), shareButton],
            )
          : Row(
              children: [
                Expanded(child: copyButton),
                const SizedBox(width: 8),
                Expanded(child: shareButton),
              ],
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: RepaintBoundary(
                  key: _previewKey,
                  child: widget.kind == ArtworkShareImageKind.poster
                      ? _PosterCard(artwork: work, onCoverPhase: _observeCover)
                      : _QrCard(artwork: work),
                ),
              ),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _message!,
                    key: const ValueKey('artwork-share-image-feedback'),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PosterCard extends StatelessWidget {
  const _PosterCard({required this.artwork, required this.onCoverPhase});

  final Artwork artwork;
  final ValueChanged<AppImagePhase> onCoverPhase;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 248,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: ArtworkImage(
              artwork: artwork,
              usage: ArtworkImageUsage.detail,
              stateBuilder: (context, child, phase, retry) {
                onCoverPhase(phase);
                return child;
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          artwork.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF17181A),
            fontFamily: 'Noto Sans SC',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          artwork.artist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF656D78),
            fontFamily: 'Noto Sans SC',
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            QrImageView(
              data: officialArtworkUri(artwork.id).toString(),
              version: QrVersions.auto,
              size: 56,
              padding: EdgeInsets.zero,
              backgroundColor: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                officialArtworkUri(artwork.id).host,
                style: const TextStyle(
                  color: Color(0xFF656D78),
                  fontFamily: 'Inter',
                  fontSize: 10,
                ),
              ),
            ),
            const Text(
              'PIXIVO',
              style: TextStyle(
                color: Color(0xFF17181A),
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _QrCard extends StatelessWidget {
  const _QrCard({required this.artwork});

  final Artwork artwork;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          artwork.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF17181A),
            fontFamily: 'Noto Sans SC',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        QrImageView(
          data: officialArtworkUri(artwork.id).toString(),
          version: QrVersions.auto,
          size: 224,
          backgroundColor: Colors.white,
        ),
        const SizedBox(height: 12),
        Text(
          officialArtworkUri(artwork.id).toString(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF656D78),
            fontFamily: 'Inter',
            fontSize: 10,
          ),
        ),
      ],
    ),
  );
}

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/artwork_action_theme.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/theme/app_press.dart';
import '../../../../core/images/image_cache_service_provider.dart';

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
import '../../domain/artwork.dart';
import '../../domain/artwork_detail.dart';
import 'artwork_action_sheet.dart';
import 'artwork_share_image_preview.dart';
import 'artwork_share_session.dart';

Future<void> showArtworkShareSheet(
  BuildContext context,
  ArtworkDetail detail, {
  ScaffoldMessengerState? feedbackMessenger,
  bool Function()? isValid,
  Listenable? validityChanges,
}) async {
  final origin = ModalRoute.of(context);
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  if (origin?.isCurrent == false ||
      !(isValid?.call() ?? true) ||
      lifecycle != null && lifecycle != AppLifecycleState.resumed) {
    return;
  }
  final container = ProviderScope.containerOf(context, listen: false);
  Object identity() => (
    container.read(artworkAccountScopeProvider),
    container.read(currentUserIdProvider),
    container.read(artworkRepositoryProvider),
    container.read(artworkLinkActionsProvider),
    container.read(artworkShareImageActionsProvider),
    container.read(downloadManagerProvider),
    container.read(officialContentActionsProvider),
    container.read(imageCacheServiceProvider),
    container.read(downloadControllerProvider.notifier),
    container.read(downloadControllerProvider.notifier).generation,
  );
  final owner = identity();
  final session = ArtworkShareSession(
    sourceChanges: validityChanges,
    sourceIsValid: () =>
        context.mounted &&
        (origin?.isActive ?? true) &&
        (isValid?.call() ?? true) &&
        owner == identity(),
  );
  try {
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: ArtworkActionTheme.scrim(context),
      builder: (_) => ArtworkActionTheme(
        child: ArtworkShareSheet(
          detail: detail,
          session: session,
          feedbackMessenger: feedbackMessenger,
        ),
      ),
    );
  } finally {
    session.dispose();
  }
}

enum _ShareAction { system, copy, poster, qr, browser, report }

class ArtworkShareSheet extends ConsumerStatefulWidget {
  const ArtworkShareSheet({
    required this.detail,
    required this.session,
    this.feedbackMessenger,
    super.key,
  });
  final ArtworkDetail detail;
  final ArtworkShareSession session;
  final ScaffoldMessengerState? feedbackMessenger;
  @override
  ConsumerState<ArtworkShareSheet> createState() => _ArtworkShareSheetState();
}

class _ArtworkShareSheetState extends ConsumerState<ArtworkShareSheet> {
  bool _busy = false, _confirmReport = false, _previewOpen = false;
  String? _message;
  final _shareAnchor = GlobalKey();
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
  void didUpdateWidget(covariant ArtworkShareSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detail, widget.detail)) {
      widget.session.invalidate();
    }
  }

  bool _current(Object owner, int operation) =>
      _active && owner == _identity && operation == _operation;

  void _close() {
    if (!_active || _busy || _previewOpen) return;
    _operation++;
    widget.session.close(_route);
  }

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
    if (!_active || _busy || _previewOpen) return;
    final operation = ++_operation;
    final owner = _identity, l = context.l10n, id = widget.detail.artwork.id;
    if (action == _ShareAction.poster || action == _ShareAction.qr) {
      setState(() => _previewOpen = true);
      widget.session.beginPreview();
      try {
        await showArtworkShareImagePreview(
          context,
          widget.detail,
          session: widget.session,
          kind: action == _ShareAction.poster
              ? ArtworkShareImageKind.poster
              : ArtworkShareImageKind.qr,
          feedbackMessenger: widget.feedbackMessenger,
        );
      } catch (_) {
        if (_current(owner, operation)) {
          setState(() => _message = l.detailActionFailed);
        }
      } finally {
        widget.session.endPreview();
        if (_current(owner, operation)) {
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
          final controller = ref.read(downloadControllerProvider.notifier);
          final outcome = await widget.session.external(
            () => controller.shareArtwork(
              widget.detail,
              origin: ShareOrigin(
                left: rect.left,
                top: rect.top,
                width: rect.width,
                height: rect.height,
              ),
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
          if (!await widget.session.external(() => links.open(id))) {
            result = l.detailActionFailed;
          }
        case _ShareAction.report:
          final reports = ref.read(officialContentActionsProvider);
          final opened = await widget.session.external(
            () => reports.openArtworkForReport(id),
          );
          result = opened ? l.artworkContentMenuSelect : l.detailActionFailed;
      }
    } catch (_) {
      result = l.detailActionFailed;
    } finally {
      if (mounted && _current(owner, operation)) {
        if (copied) {
          final messenger =
              widget.feedbackMessenger ?? ScaffoldMessenger.maybeOf(context);
          final surface = AppActionFeedback.surface(context);
          widget.session.close(_route);
          presentAppActionFeedback(
            messenger,
            appActionFeedback(
              message: l.detailLinkCopied,
              backgroundColor: surface,
            ),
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
    ModalRoute.isCurrentOf(context);
    _route = ModalRoute.of(context);
    widget.session.attach(_route);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    ref.watch(artworkRepositoryProvider);
    ref.watch(artworkShareImageActionsProvider);
    ref.watch(officialContentActionsProvider);
    ref.watch(imageCacheServiceProvider);
    widget.session.check();
    final version = ++_buildVersion;
    VoidCallback guard(VoidCallback action) => () {
      if (version == _buildVersion && _active && !_busy && !_previewOpen) {
        widget.session.beginLocalAction();
        action();
      }
    };
    final l = context.l10n,
        colors = Theme.of(context).colorScheme,
        work = widget.detail.artwork;
    final valid = RegExp(r'^[1-9]\d*$').hasMatch(work.id);
    final links = ref.watch(artworkLinkActionsProvider);
    final kind = switch (work.kind) {
      ArtworkKind.illustration => l.detailIllustration,
      ArtworkKind.manga => l.detailManga,
      ArtworkKind.ugoira => l.detailAnimation,
      ArtworkKind.unknown => null,
    };
    final available = _active && !_busy && !_previewOpen;
    final muted = AppColors.commentMutedIconFor(colors.brightness);
    Widget target(
      String key,
      String label,
      AppGlyph glyph,
      VoidCallback? onTap,
    ) => Tooltip(
      message: label,
      child: TextButton(
        key: ValueKey(key),
        onPressed: available && onTap != null ? guard(onTap) : null,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 66),
          foregroundColor: colors.onSurface,
        ).withoutPressOverlay(),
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
              child: Center(child: AppGlyphIcon(glyph, size: 19)),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                height: 1.4,
                fontWeight: FontWeight.w400,
                color: available && onTap != null
                    ? colors.onSurfaceVariant
                    : null,
              ),
            ),
            const SizedBox(height: 1),
          ],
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
      onPressed: available && action != null ? guard(action) : null,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        minimumSize: const Size(48, 48),
        foregroundColor: colors.onSurface,
      ).withoutPressOverlay(),
      child: Row(
        children: [
          AppGlyphIcon(
            glyph,
            size: 16,
            color: available && action != null ? colors.onSurfaceVariant : null,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    fontWeight: FontWeight.w400,
                    color: available && action != null
                        ? colors.onSurfaceVariant
                        : null,
                  ),
                ),
              ],
            ),
          ),
          AppGlyphIcon(
            AppGlyph.chevronRight,
            size: 14,
            color: available && action != null ? muted : null,
          ),
        ],
      ),
    );
    final cancel = TextButton(
      key: const ValueKey('artwork-share-cancel'),
      style: artworkSheetButtonStyle(context, secondary: true),
      onPressed: !available
          ? null
          : guard(
              _confirmReport
                  ? () => setState(() => _confirmReport = false)
                  : _close,
            ),
      child: Text(l.cancel),
    );
    return ArtworkActionSheet(
      title: l.detailShareTitle,
      sheetKey: 'artwork-share-sheet',
      elevatedFrost: true,
      busy: _busy,
      onClose: guard(_close),
      footer: !_confirmReport
          ? SizedBox(width: double.infinity, child: cancel)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l.artworkContentMenuContent,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(width: 92, child: cancel),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('artwork-report-confirm'),
                        style: artworkSheetButtonStyle(context),
                        onPressed: available
                            ? guard(() => _act(_ShareAction.report))
                            : null,
                        icon: const AppGlyphIcon(
                          AppGlyph.externalLink,
                          size: 14,
                        ),
                        label: Text(l.artworkContentMenuChild5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtworkActionPreview(
              artwork: work,
              coverHeight: 56,
              metadata: [
                if (work.artist.name.isNotEmpty) work.artist.name,
                ?kind,
                if (work.pageCount case final count?)
                  l.mangaSeriesPageSubtitle3(count.toString()),
              ].join(' · '),
              metadataStyle: const TextStyle(
                fontFamily: 'Inter',
                fontFamilyFallback: ['Noto Sans SC', 'Noto Sans JP'],
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            _ShareTargets(
              children: [
                KeyedSubtree(
                  key: _shareAnchor,
                  child: target(
                    'artwork-share-system',
                    l.detailSystemShare,
                    AppGlyph.shareUp,
                    ref.watch(downloadManagerProvider) == null
                        ? null
                        : () => _act(_ShareAction.system),
                  ),
                ),
                target(
                  'artwork-share-copy',
                  l.detailCopyLink,
                  AppGlyph.link,
                  valid && links != null ? () => _act(_ShareAction.copy) : null,
                ),
                target(
                  'artwork-share-poster',
                  l.detailPoster,
                  AppGlyph.imageOutline,
                  valid ? () => _act(_ShareAction.poster) : null,
                ),
                target(
                  'artwork-share-qr',
                  l.detailQr,
                  AppGlyph.qrCode,
                  valid ? () => _act(_ShareAction.qr) : null,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, thickness: 1),
            const SizedBox(height: 10),
            linkRow(
              'artwork-share-browser',
              l.detailOpenBrowser,
              l.detailOpenBrowserHint,
              AppGlyph.externalLink,
              valid && links != null ? () => _act(_ShareAction.browser) : null,
            ),
            const SizedBox(height: 8),
            linkRow(
              'artwork-share-report',
              l.artworkContentMenuChild4,
              l.detailReportHint,
              AppGlyph.flag,
              valid
                  ? () {
                      if (_active && !_busy && !_previewOpen) {
                        setState(() {
                          _message = null;
                          _confirmReport = true;
                        });
                      }
                    }
                  : null,
            ),
            SizedBox(height: _confirmReport ? 8 : 3),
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

class _ShareTargets extends StatelessWidget {
  const _ShareTargets({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 4.0;
    // Keep four-character labels together at large accessibility sizes.
    final labelWidth = MediaQuery.textScalerOf(context).scale(10) * 4;
    final preferredWidth = math.max(64.0, labelWidth + gap);
    return LayoutBuilder(
      builder: (context, constraints) {
        final rowWidth =
            preferredWidth * children.length + gap * (children.length - 1);
        final width = rowWidth <= constraints.maxWidth
            ? preferredWidth
            : math.max(64.0, (constraints.maxWidth - gap) / 2);
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: gap,
          runSpacing: 12,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

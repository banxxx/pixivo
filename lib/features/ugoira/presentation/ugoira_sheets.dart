import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../downloads/application/download_controller.dart';
import '../../downloads/domain/download_models.dart';
import '../application/ugoira_controller.dart';
import '../application/ugoira_scope.dart';
import '../domain/ugoira.dart';
import 'ugoira_labels.dart';
import 'ugoira_export_settings.dart';
import 'ugoira_export_status.dart';

TextStyle ugoiraText(BuildContext c, double size, {bool secondary = false}) =>
    Theme.of(c).textTheme.bodySmall!.copyWith(
      fontSize: size,
      height: 1.4,
      color: secondary
          ? Theme.of(c).colorScheme.onSurfaceVariant
          : Theme.of(c).colorScheme.onSurface,
    );

class UgoiraScopeGuard extends ConsumerWidget {
  const UgoiraScopeGuard({
    required this.scope,
    required this.detail,
    required this.child,
    super.key,
  });
  final Object scope;
  final ArtworkDetail detail;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (scope != ref.watch(ugoiraScopeProvider) ||
        ref.watch(artworkContentGateProvider(detail.artwork)) != null) {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
      return const SizedBox.shrink();
    }
    return child;
  }
}

class UgoiraSheet extends StatelessWidget {
  const UgoiraSheet({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.height,
    required this.onClose,
    this.footer,
    super.key,
  });
  final String title, subtitle;
  final Widget body;
  final Widget? footer;
  final double height;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: AppFrostedModalSurface(
        elevatedFrost: true,
        sheet: true,
        child: SizedBox(
          height: math.min(
            height + (mq.textScaler.scale(12) > 18 ? 130 : 0),
            mq.size.height - mq.padding.top - mq.viewInsets.bottom,
          ),
          child: Column(
            children: [
              SizedBox(
                height: 22,
                child: Center(
                  child: Container(
                    key: const ValueKey('ugoira-sheet-grabber'),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: CollectionStyle.dark(context)
                          ? AppColors.commentDarkBorder
                          : AppColors.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Container(
                key: const ValueKey('ugoira-sheet-header'),
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            key: const ValueKey('ugoira-sheet-title'),
                            style: ugoiraText(context, 24).copyWith(
                              height: 35 / 24,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            key: const ValueKey('ugoira-sheet-subtitle'),
                            style: ugoiraText(context, 10, secondary: true),
                          ),
                        ],
                      ),
                    ),
                    AppSheetCloseButton(
                      elevatedFrost: true,
                      key: const ValueKey('ugoira-sheet-close'),
                      tooltip: context.l10n.readerClose,
                      onPressed: onClose,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('ugoira-sheet-body'),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    footer == null ? math.max(12, mq.padding.bottom) : 0,
                  ),
                  child: body,
                ),
              ),
              if (footer != null)
                Padding(
                  key: const ValueKey('ugoira-sheet-footer'),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    math.max(12, mq.padding.bottom),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class UgoiraAction extends StatelessWidget {
  const UgoiraAction({
    required this.label,
    required this.onPressed,
    this.primary = true,
    this.danger = false,
    this.fontSize = 12,
    this.disabledForegroundColor,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary, danger;
  final double fontSize;
  final Color? disabledForegroundColor;
  @override
  Widget build(BuildContext context) {
    final style = CollectionStyle.button(
      context,
      secondary: !primary,
      destructive: danger,
      size: fontSize,
    );
    return FilledButton(
      style: onPressed == null && disabledForegroundColor != null
          ? style.copyWith(
              foregroundColor: WidgetStatePropertyAll(disabledForegroundColor),
            )
          : style,
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

class UgoiraActions extends StatelessWidget {
  const UgoiraActions({
    required this.children,
    this.leadingWidth,
    this.gap = 8,
    super.key,
  });
  final List<Widget> children;
  final double? leadingWidth;
  final double gap;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 18) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: leadingWidth == null ? gap : 10),
          if (i == 0 && leadingWidth != null && children.length == 2)
            SizedBox(width: leadingWidth, child: children[i])
          else
            Expanded(child: children[i]),
        ],
      ],
    );
  }
}

class UgoiraSpeedSheet extends StatefulWidget {
  const UgoiraSpeedSheet({
    required this.speed,
    required this.onChanged,
    super.key,
  });
  final double speed;
  final ValueChanged<double> onChanged;
  @override
  State<UgoiraSpeedSheet> createState() => _UgoiraSpeedSheetState();
}

class _UgoiraSpeedSheetState extends State<UgoiraSpeedSheet> {
  late double _speed = widget.speed;
  @override
  Widget build(BuildContext context) => UgoiraSheet(
    key: const ValueKey('ugoira-speed-sheet'),
    title: context.l10n.ugoiraSpeedTitle,
    subtitle: context.l10n.ugoiraSpeedHint,
    height: 402,
    onClose: () => Navigator.pop(context),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final speed in [.5, .75, 1.0, 1.5, 2.0]) ...[
          if (speed != .5) const SizedBox(height: 10),
          MergeSemantics(
            key: ValueKey('ugoira-speed-choice-$speed'),
            child: Semantics(
              selected: _speed == speed,
              inMutuallyExclusiveGroup: true,
              child: TextButton(
                key: ValueKey('ugoira-speed-$speed'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 50),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () {
                  if (_speed == speed) return;
                  widget.onChanged(speed);
                  setState(() => _speed = speed);
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${speed == speed.roundToDouble() ? speed.toInt() : speed}×',
                            key: ValueKey('ugoira-speed-label-$speed'),
                            style: ugoiraText(context, 12).copyWith(
                              height: 1.6,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          if (_speed == speed) ...[
                            const SizedBox(height: 2),
                            Text(
                              context.l10n.ugoiraCurrentSpeed,
                              key: const ValueKey('ugoira-current-speed'),
                              style: ugoiraText(
                                context,
                                12,
                                secondary: true,
                              ).copyWith(height: 1.6),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_speed == speed) ...[
                      const SizedBox(width: 12),
                      AppGlyphIcon(
                        AppGlyph.check,
                        key: const ValueKey('ugoira-speed-check'),
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class UgoiraExportSheet extends ConsumerStatefulWidget {
  const UgoiraExportSheet({
    required this.detail,
    required this.scope,
    super.key,
  });
  final ArtworkDetail detail;
  final Object scope;
  @override
  ConsumerState<UgoiraExportSheet> createState() => _UgoiraExportSheetState();
}

class _UgoiraExportSheetState extends ConsumerState<UgoiraExportSheet> {
  bool _started = false, _confirming = false;
  final _shareKey = GlobalKey();
  UgoiraController get action =>
      ref.read(ugoiraProvider(widget.detail.artwork.id).notifier);
  bool get current =>
      mounted &&
      ref.read(ugoiraScopeProvider) == widget.scope &&
      ref.read(artworkContentGateProvider(widget.detail.artwork)) == null;

  Future<void> _close() async {
    if (_confirming || !current) return;
    final state = ref.read(ugoiraProvider(widget.detail.artwork.id));
    if (state.progress?.phase == UgoiraPhase.exporting) {
      setState(() => _confirming = true);
      final confirmed = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        // The export route already dims the player during confirmation.
        barrierColor: Colors.transparent,
        builder: (c) => UgoiraScopeGuard(
          scope: widget.scope,
          detail: widget.detail,
          child: const UgoiraCancelDialog(),
        ),
      );
      if (!current) return;
      setState(() => _confirming = false);
      if (confirmed != true) return;
      if (ref.read(ugoiraProvider(widget.detail.artwork.id)).progress?.phase !=
          UgoiraPhase.exporting) {
        return;
      }
      action.cancel();
    } else if (state.isBusy) {
      return;
    }
    if (mounted && current) Navigator.pop(context);
  }

  Future<void> _album() async {
    if (!current) return;
    await action.saveToAlbum();
    if (!mounted ||
        !current ||
        !ref.read(ugoiraProvider(widget.detail.artwork.id)).albumDenied) {
      return;
    }
    final theme = Theme.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UgoiraScopeGuard(
          scope: widget.scope,
          detail: widget.detail,
          child: Theme(
            data: theme,
            child: UgoiraAlbumPermissionPage(id: widget.detail.artwork.id),
          ),
        ),
      ),
    );
  }

  void _share() {
    final box = _shareKey.currentContext?.findRenderObject();
    if (!current || box is! RenderBox || !box.hasSize) return;
    final pos = box.localToGlobal(Offset.zero);
    action.shareGif(
      ShareOrigin(
        left: pos.dx,
        top: pos.dy,
        width: box.size.width,
        height: box.size.height,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, id = widget.detail.artwork.id;
    final state = ref.watch(ugoiraProvider(id)), clip = state.clip;
    final settings = !_started && state.savedJobId == null;
    final exporting = state.progress?.phase == UgoiraPhase.exporting;
    final complete = state.savedJobId != null;
    if (!_confirming &&
        ModalRoute.of(context)?.isCurrent == false &&
        exporting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (current &&
            !_confirming &&
            ModalRoute.of(context)?.isCurrent == false) {
          action.suspend();
        }
      });
    }
    final title = settings
        ? s.ugoiraExportTitle
        : exporting
        ? s.ugoiraExportingTitle
        : complete
        ? s.ugoiraExportComplete
        : s.ugoiraExportFailed;
    final subtitle = complete
        ? s.ugoiraExportCompletedMetadata(
            '${clip?.frames.length ?? state.frameCount ?? '—'}',
            state.savedBytes == null
                ? s.ugoiraOutputUnknown
                : '${(state.savedBytes! / 1024).toStringAsFixed(1)} KiB',
          )
        : settings
        ? s.ugoiraExportDestination
        : exporting
        ? s.ugoiraExportSpecification
        : s.ugoiraCacheRetained;
    final supports =
        ref.watch(downloadManagerProvider)?.supportsFileMediaActions ?? false;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings && clip != null) ...[
          UgoiraExportSettings(clip: clip),
        ] else if (exporting) ...[
          UgoiraExportProgress(progress: state.progress!),
        ] else if (complete) ...[
          UgoiraExportNotice(
            name: 'ugoira-export-retained',
            message: s.ugoiraFileRetained,
            icon: AppGlyphIcon(
              AppGlyph.circleCheck,
              size: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.ugoiraAlbumCompatibility,
            key: const ValueKey('ugoira-export-compatibility'),
            style: ugoiraStatusText(context),
          ),
          if (state.progress != null) const LinearProgressIndicator(),
          if (state.albumSaved) Text(s.downloadsPageContent5),
          if (state.failure != null)
            Text(
              ugoiraFailureLabel(state.failure!),
              style: ugoiraText(
                context,
                12,
              ).copyWith(color: CollectionStyle.warning(context)),
            ),
          if (state.shareOutcome != null &&
              state.shareOutcome != DownloadShareOutcome.dismissed)
            Text(
              state.shareOutcome == DownloadShareOutcome.shared
                  ? s.ugoiraShareDone
                  : s.ugoiraShareFailed,
            ),
          const SizedBox(height: 4),
          Row(
            key: const ValueKey('ugoira-export-file-actions'),
            children: [
              Expanded(
                child: TextButton(
                  key: const ValueKey('ugoira-open-file'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: AppActionColors.of(context).onSoft,
                    textStyle: ugoiraText(context, 12),
                  ),
                  onPressed: state.isBusy
                      ? null
                      : () {
                          if (!current) return;
                          context.push(
                            '/downloads/${Uri.encodeComponent(state.savedJobId!)}/view',
                          );
                        },
                  child: Text(s.ugoiraPlayerPageChild8),
                ),
              ),
              Expanded(
                child: TextButton(
                  key: const ValueKey('ugoira-open-downloads'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: AppActionColors.of(context).onSoft,
                    textStyle: ugoiraText(context, 12),
                  ),
                  onPressed: state.isBusy
                      ? null
                      : () {
                          if (current) context.push('/downloads');
                        },
                  child: Text(s.downloads),
                ),
              ),
            ],
          ),
        ] else ...[
          UgoiraExportNotice(
            name: 'ugoira-export-failure',
            message:
                '${state.canceled ? s.ugoiraPlayerPageChild5 : ugoiraFailureLabel(state.failure ?? const UgoiraFailure(UgoiraFailureKind.storage))}${clip == null ? '' : '。${s.ugoiraCachedFramesPlayable}'}',
            danger: !state.canceled,
            icon: AppGlyphIcon(
              AppGlyph.circleAlert,
              size: 16,
              color: state.canceled
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : CollectionStyle.warning(context),
            ),
          ),
        ],
      ],
    );
    final footer = exporting
        ? UgoiraActions(
            children: [
              UgoiraAction(
                key: const ValueKey('ugoira-cancel'),
                label: s.ugoiraCancelExport,
                primary: false,
                onPressed: _close,
              ),
            ],
          )
        : complete
        ? UgoiraActions(
            leadingWidth: 92,
            children: [
              KeyedSubtree(
                key: const ValueKey('ugoira-share-file'),
                child: UgoiraAction(
                  key: _shareKey,
                  label: s.ugoiraShareFile,
                  primary: false,
                  onPressed: state.isBusy || !supports ? null : _share,
                ),
              ),
              UgoiraAction(
                key: const ValueKey('ugoira-album'),
                label: s.downloadsPageTitle3,
                onPressed: state.isBusy || state.albumSaved ? null : _album,
              ),
            ],
          )
        : UgoiraActions(
            leadingWidth: settings ? null : 92,
            children: [
              if (!settings)
                UgoiraAction(
                  key: const ValueKey('ugoira-back-player'),
                  label: s.ugoiraBackPlayer,
                  primary: false,
                  onPressed: _close,
                ),
              UgoiraAction(
                key: const ValueKey('ugoira-start-export'),
                label: settings ? s.ugoiraStartExport : s.ugoiraRetryExport,
                onPressed: state.isBusy || clip == null
                    ? null
                    : () {
                        if (!current) return;
                        setState(() => _started = true);
                        action.exportGif(widget.detail);
                      },
              ),
            ],
          );
    return PopScope(
      canPop: !state.isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Offstage(
        offstage: _confirming,
        child: UgoiraSheet(
          key: const ValueKey('ugoira-export-sheet'),
          title: title,
          subtitle: subtitle,
          height: settings
              ? 440
              : exporting
              ? 286
              : 270,
          onClose: _close,
          body: body,
          footer: footer,
        ),
      ),
    );
  }
}

class UgoiraCancelDialog extends StatelessWidget {
  const UgoiraCancelDialog({super.key});

  void _finish(BuildContext context, bool cancel) {
    if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, cancel);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, mq = MediaQuery.of(context);
    final verticalInset = math.max(
      24.0,
      math.max(mq.padding.top, mq.padding.bottom),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: verticalInset,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AppFrostedModalSurface(
          elevatedFrost: true,
          key: const ValueKey('ugoira-cancel-surface'),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              key: const ValueKey('ugoira-cancel-scroll'),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.min(300, constraints.maxHeight),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          key: const ValueKey('ugoira-cancel-icon-tile'),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: CollectionStyle.warningSurface(context),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: AppGlyphIcon(
                            AppGlyph.triangleAlert,
                            key: const ValueKey('ugoira-cancel-icon'),
                            size: 23,
                            color: CollectionStyle.warning(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        namesRoute: true,
                        header: true,
                        child: Text(
                          s.ugoiraCancelTitle,
                          key: const ValueKey('ugoira-cancel-title'),
                          style: ugoiraText(context, 20).copyWith(
                            height: 29 / 20,
                            fontWeight: FontWeight.w400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.ugoiraCancelMessage,
                        key: const ValueKey('ugoira-cancel-message'),
                        style: ugoiraText(
                          context,
                          13,
                          secondary: true,
                        ).copyWith(height: 21 / 13),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      UgoiraActions(
                        key: const ValueKey('ugoira-cancel-actions'),
                        gap: 12,
                        children: [
                          UgoiraAction(
                            key: const ValueKey('ugoira-continue-export'),
                            label: s.ugoiraContinueExport,
                            fontSize: 14,
                            primary: false,
                            onPressed: () => _finish(context, false),
                          ),
                          UgoiraAction(
                            key: const ValueKey('ugoira-confirm-cancel'),
                            label: s.ugoiraCancelExport,
                            fontSize: 14,
                            danger: true,
                            onPressed: () => _finish(context, true),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class UgoiraAlbumPermissionPage extends ConsumerStatefulWidget {
  const UgoiraAlbumPermissionPage({required this.id, super.key});
  final String id;
  @override
  ConsumerState<UgoiraAlbumPermissionPage> createState() =>
      _UgoiraAlbumPermissionPageState();
}

class _UgoiraAlbumPermissionPageState
    extends ConsumerState<UgoiraAlbumPermissionPage> {
  final _shareKey = GlobalKey();
  late final Object _scope;
  @override
  void initState() {
    super.initState();
    _scope = ref.read(ugoiraScopeProvider);
  }

  bool get _current =>
      mounted &&
      ref.read(ugoiraScopeProvider) == _scope &&
      ModalRoute.of(context)?.isCurrent == true;

  void _settings() {
    if (_current) {
      ref.read(ugoiraProvider(widget.id).notifier).openAlbumSettings();
    }
  }

  void _share() {
    if (!_current) return;
    final box = _shareKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final p = box.localToGlobal(Offset.zero);
    ref
        .read(ugoiraProvider(widget.id).notifier)
        .shareGif(
          ShareOrigin(
            left: p.dx,
            top: p.dy,
            width: box.size.width,
            height: box.size.height,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, state = ref.watch(ugoiraProvider(widget.id));
    final supported =
        ref.watch(downloadManagerProvider)?.supportsFileMediaActions ?? false;
    final canAct =
        supported &&
        !state.isBusy &&
        state.savedJobId != null &&
        state.albumDenied;
    return Scaffold(
      key: const ValueKey('ugoira-permission-page'),
      backgroundColor: CollectionStyle.dark(context)
          ? AppColors.darkBackground
          : Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        key: const ValueKey('ugoira-permission-header'),
        backgroundColor: CollectionStyle.dark(context)
            ? AppColors.darkBackground
            : Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: math.max(
          52,
          MediaQuery.textScalerOf(context).scale(25) + 16,
        ),
        leadingWidth: 48,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('ugoira-permission-back'),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            if (_current) Navigator.maybePop(context);
          },
          padding: const EdgeInsets.only(left: 16, right: 10),
          icon: const AppGlyphIcon(
            AppGlyph.chevronLeft,
            size: 22,
            key: ValueKey('ugoira-permission-back-icon'),
          ),
        ),
        title: Text(
          s.ugoiraContentStatus,
          key: const ValueKey('ugoira-permission-header-title'),
          style: ugoiraText(
            context,
            17,
          ).copyWith(height: 25 / 17, fontWeight: FontWeight.w400),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (c, constraints) => SingleChildScrollView(
            key: const ValueKey('ugoira-permission-scroll'),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            child: ConstrainedBox(
              key: const ValueKey('ugoira-permission-body'),
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 32),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      key: const ValueKey('ugoira-permission-icon-tile'),
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: CollectionStyle.raised(context),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppGlyphIcon(
                        AppGlyph.imageOutline,
                        size: 28,
                        key: const ValueKey('ugoira-permission-icon'),
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(
                      s.ugoiraAlbumDenied,
                      key: const ValueKey('ugoira-permission-title'),
                      style: ugoiraText(
                        context,
                        18,
                      ).copyWith(height: 23 / 18, fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.ugoiraAlbumDeniedHint,
                    key: const ValueKey('ugoira-permission-description'),
                    style: ugoiraText(
                      context,
                      10,
                      secondary: true,
                    ).copyWith(height: 1.6),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: SizedBox(
                      width: 220,
                      child: UgoiraAction(
                        key: const ValueKey('ugoira-open-settings'),
                        label: s.ugoiraOpenSettings,
                        fontSize: 14,
                        onPressed: !canAct ? null : _settings,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: SizedBox(
                      width: 220,
                      child: KeyedSubtree(
                        key: const ValueKey('ugoira-permission-share'),
                        child: UgoiraAction(
                          key: _shareKey,
                          label: s.ugoiraShareFile,
                          fontSize: 14,
                          primary: false,
                          onPressed: !canAct ? null : _share,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.ugoiraPermissionHint,
                    key: const ValueKey('ugoira-permission-hint'),
                    style: ugoiraText(
                      context,
                      9,
                      secondary: true,
                    ).copyWith(height: 14 / 9),
                    textAlign: TextAlign.center,
                  ),
                  if (state.settingsFailed) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        s.ugoiraSettingsFailed,
                        key: const ValueKey('ugoira-permission-settings-error'),
                        style: ugoiraText(context, 12, secondary: true),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  if (state.shareOutcome ==
                      DownloadShareOutcome.unavailable) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        s.ugoiraShareFailed,
                        key: const ValueKey('ugoira-permission-share-error'),
                        style: ugoiraText(context, 12, secondary: true),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

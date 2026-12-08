import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../downloads/application/download_controller.dart';
import '../../downloads/domain/download_models.dart';
import '../application/ugoira_controller.dart';
import '../application/ugoira_scope.dart';
import '../domain/ugoira.dart';
import 'ugoira_labels.dart';

TextStyle ugoiraText(BuildContext c, double size, {bool secondary = false}) =>
    Theme.of(c).textTheme.bodySmall!.copyWith(
      fontSize: size,
      height: 1.4,
      color: secondary ? const Color(0xff656d78) : const Color(0xff17181a),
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
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xffe6eaf0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: ugoiraText(context, 24)),
                          Text(
                            subtitle,
                            style: ugoiraText(context, 10, secondary: true),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('ugoira-sheet-close'),
                      tooltip: context.l10n.readerClose,
                      onPressed: onClose,
                      icon: const AppGlyphIcon(AppGlyph.close),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: body,
                ),
              ),
              if (footer != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    math.max(12, mq.padding.bottom),
                  ),
                  child: footer,
                )
              else
                SizedBox(height: math.max(12, mq.padding.bottom)),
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
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary, danger;
  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: primary
          ? (danger ? const Color(0xffff4d4f) : const Color(0xff2f6bff))
          : const Color(0xfff6f7f9),
      foregroundColor: primary ? Colors.white : const Color(0xff17181a),
      textStyle: ugoiraText(context, 12),
    ),
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );
}

class UgoiraActions extends StatelessWidget {
  const UgoiraActions({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 18) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            children[i],
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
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
      children: [
        for (final speed in [.5, .75, 1.0, 1.5, 2.0])
          Semantics(
            selected: _speed == speed,
            inMutuallyExclusiveGroup: true,
            child: ListTile(
              key: ValueKey('ugoira-speed-$speed'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              title: Text(
                '${speed == speed.roundToDouble() ? speed.toInt() : speed}×',
                style: ugoiraText(context, 12),
              ),
              subtitle: _speed == speed
                  ? Text(
                      context.l10n.ugoiraCurrentSpeed,
                      style: ugoiraText(context, 12, secondary: true),
                    )
                  : null,
              trailing: _speed == speed
                  ? const AppGlyphIcon(AppGlyph.check)
                  : null,
              onTap: () {
                widget.onChanged(speed);
                setState(() => _speed = speed);
              },
            ),
          ),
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
        builder: (c) => UgoiraScopeGuard(
          scope: widget.scope,
          detail: widget.detail,
          child: Theme(data: AppTheme.light, child: const UgoiraCancelDialog()),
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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UgoiraScopeGuard(
          scope: widget.scope,
          detail: widget.detail,
          child: Theme(
            data: AppTheme.light,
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
        ? 'GIF · ${clip?.frames.length ?? 0} · ${state.savedBytes == null ? s.ugoiraOutputUnknown : '${(state.savedBytes! / 1024).toStringAsFixed(1)} KiB'}'
        : settings
        ? s.ugoiraExportDestination
        : s.ugoiraCacheRetained;
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: ugoiraText(context, 12)),
          Text(value, style: ugoiraText(context, 12, secondary: true)),
        ],
      ),
    );
    final supports =
        ref.watch(downloadManagerProvider)?.supportsFileMediaActions ?? false;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings && clip != null) ...[
          line(s.ugoiraFormatTitle, 'GIF'),
          line(s.ugoiraDimensionTitle, s.ugoiraDimensionHint),
          line(
            s.ugoiraDurationTitle,
            '${clip.frames.length} · ${(clip.metadata.durationMs / 1000).toStringAsFixed(2)} s',
          ),
          Text(
            s.ugoiraTimingHint,
            style: ugoiraText(context, 10, secondary: true),
          ),
          const SizedBox(height: 14),
          Text(
            s.ugoiraForegroundHint,
            style: ugoiraText(context, 12, secondary: true),
          ),
        ] else if (exporting) ...[
          Text(
            '${ugoiraPhaseLabel(state.progress!.phase)} · ${state.progress!.completed} / ${state.progress!.total ?? '—'}',
            style: ugoiraText(context, 12),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: state.progress!.fraction),
          const SizedBox(height: 16),
          Text(
            s.ugoiraKeepOpen,
            style: ugoiraText(context, 12, secondary: true),
          ),
          const SizedBox(height: 12),
          Text(
            s.ugoiraAfterExportHint,
            style: ugoiraText(context, 10, secondary: true),
          ),
        ] else if (complete) ...[
          Text(
            s.ugoiraFileRetained,
            style: ugoiraText(context, 10, secondary: true),
          ),
          const SizedBox(height: 12),
          Text(
            s.ugoiraAlbumCompatibility,
            style: ugoiraText(context, 12, secondary: true),
          ),
          if (state.progress != null) const LinearProgressIndicator(),
          if (state.albumSaved) Text(s.downloadsPageContent5),
          if (state.failure != null)
            Text(
              ugoiraFailureLabel(state.failure!),
              style: ugoiraText(
                context,
                12,
              ).copyWith(color: const Color(0xffff4d4f)),
            ),
          if (state.shareOutcome != null &&
              state.shareOutcome != DownloadShareOutcome.dismissed)
            Text(
              state.shareOutcome == DownloadShareOutcome.shared
                  ? s.ugoiraShareDone
                  : s.ugoiraShareFailed,
            ),
          Wrap(
            children: [
              TextButton(
                onPressed: state.isBusy
                    ? null
                    : () => context.push(
                        '/downloads/${Uri.encodeComponent(state.savedJobId!)}/view',
                      ),
                child: Text(s.ugoiraPlayerPageChild8),
              ),
              TextButton(
                onPressed: state.isBusy
                    ? null
                    : () => context.push('/downloads'),
                child: Text(s.downloads),
              ),
            ],
          ),
        ] else ...[
          Text(
            state.canceled
                ? s.ugoiraPlayerPageChild5
                : ugoiraFailureLabel(
                    state.failure ??
                        const UgoiraFailure(UgoiraFailureKind.storage),
                  ),
            style: ugoiraText(
              context,
              12,
            ).copyWith(color: const Color(0xffff4d4f)),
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
            children: [
              UgoiraAction(
                key: _shareKey,
                label: s.ugoiraShareFile,
                primary: false,
                onPressed: state.isBusy || !supports ? null : _share,
              ),
              UgoiraAction(
                key: const ValueKey('ugoira-album'),
                label: s.downloadsPageTitle3,
                onPressed: state.isBusy || state.albumSaved ? null : _album,
              ),
            ],
          )
        : UgoiraActions(
            children: [
              if (!settings)
                UgoiraAction(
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
      child: UgoiraSheet(
        key: const ValueKey('ugoira-export-sheet'),
        title: title,
        subtitle: subtitle,
        height: settings
            ? 440
            : exporting
            ? 286
            : complete
            ? 314
            : 270,
        onClose: _close,
        body: body,
        footer: footer,
      ),
    );
  }
}

class UgoiraCancelDialog extends StatelessWidget {
  const UgoiraCancelDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AppFrostedModalSurface(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  const AppGlyphIcon(
                    AppGlyph.triangleAlert,
                    size: 40,
                    color: Color(0xffff4d4f),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.ugoiraCancelTitle,
                    style: ugoiraText(context, 20),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.ugoiraCancelMessage,
                    style: ugoiraText(context, 13, secondary: true),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  UgoiraActions(
                    children: [
                      UgoiraAction(
                        key: const ValueKey('ugoira-continue-export'),
                        label: s.ugoiraContinueExport,
                        primary: false,
                        onPressed: () => Navigator.pop(context, false),
                      ),
                      UgoiraAction(
                        key: const ValueKey('ugoira-confirm-cancel'),
                        label: s.ugoiraCancelExport,
                        danger: true,
                        onPressed: () => Navigator.pop(context, true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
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
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, state = ref.watch(ugoiraProvider(widget.id));
    final action = ref.read(ugoiraProvider(widget.id).notifier);
    final supported =
        ref.watch(downloadManagerProvider)?.supportsFileMediaActions ?? false;
    return Scaffold(
      key: const ValueKey('ugoira-permission-page'),
      appBar: AppBar(title: Text(s.ugoiraAlbumDenied), toolbarHeight: 52),
      body: LayoutBuilder(
        builder: (c, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 64),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppGlyphIcon(AppGlyph.image, size: 64),
                const SizedBox(height: 12),
                Text(
                  s.ugoiraAlbumDenied,
                  style: ugoiraText(context, 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  s.ugoiraAlbumDeniedHint,
                  style: ugoiraText(context, 10, secondary: true),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: UgoiraAction(
                    key: const ValueKey('ugoira-open-settings'),
                    label: s.ugoiraOpenSettings,
                    onPressed: !supported || state.isBusy
                        ? null
                        : action.openAlbumSettings,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: UgoiraAction(
                    key: _shareKey,
                    label: s.ugoiraShareFile,
                    primary: false,
                    onPressed: !supported || state.isBusy
                        ? null
                        : () {
                            final box = _shareKey.currentContext
                                ?.findRenderObject();
                            if (box is! RenderBox || !box.hasSize) return;
                            final p = box.localToGlobal(Offset.zero);
                            action.shareGif(
                              ShareOrigin(
                                left: p.dx,
                                top: p.dy,
                                width: box.size.width,
                                height: box.size.height,
                              ),
                            );
                          },
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.ugoiraPermissionHint,
                  style: ugoiraText(context, 9, secondary: true),
                  textAlign: TextAlign.center,
                ),
                if (state.settingsFailed) Text(s.ugoiraSettingsFailed),
                if (state.shareOutcome == DownloadShareOutcome.unavailable)
                  Text(s.ugoiraShareFailed),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

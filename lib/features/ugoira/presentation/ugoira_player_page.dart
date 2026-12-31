import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import 'demo_export_sheet.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image_action.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/reading_recovery.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/presentation/widgets/artwork_share_sheet.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../application/ugoira_controller.dart';
import '../application/ugoira_scope.dart';

import 'ugoira_frame_player.dart';
import 'ugoira_loading_panel.dart';
import 'ugoira_sheets.dart';

class UgoiraPlayerPage extends ConsumerWidget {
  const UgoiraPlayerPage({required this.artworkId, super.key});
  final String artworkId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(ugoiraScopeProvider);
    final detail = ref.watch(artworkProvider(artworkId));
    final appTheme = Theme.of(context);
    final stage = AppTheme.dark;
    return Theme(
      data: stage.copyWith(
        extensions: [
          ...stage.extensions.values.where((e) => e is! AppActionColors),
          AppActionColors.of(context),
        ],
        scaffoldBackgroundColor: const Color(0xff0b0c0e),
      ),
      child: Builder(
        builder: (c) {
          final header = AppBar(
            key: const ValueKey('ugoira-header'),
            toolbarHeight: 56,
            backgroundColor: const Color(0xff0b0c0e),
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leadingWidth: 48,
            titleSpacing: 0,
            titleTextStyle: Theme.of(c).textTheme.bodySmall!
                .copyWith(fontSize: 12, color: Colors.white),
            leading: IconButton(
              tooltip: MaterialLocalizations.of(c).backButtonTooltip,
              onPressed: () => c.canPop()
                  ? c.pop()
                  : c.go('/artworks/${Uri.encodeComponent(artworkId)}'),
              icon: const AppGlyphIcon(
                AppGlyph.chevronLeft,
                color: Colors.white,
                size: 22,
              ),
            ),
            title: Text(c.l10n.ugoiraPlayerPageTitle),
          );
          Widget page(Widget body) => Scaffold(appBar: header, body: body);
          return ScaffoldMessenger(
            key: ValueKey((scope, artworkId)),
            child: detail.when(
              loading: () =>
                  page(const Center(child: CircularProgressIndicator())),
              error: (error, _) => page(
                ReadingRecovery(
                  error: error,
                  title: c.l10n.ugoiraLoadFailed,
                  onRetry: () {
                    if (c.mounted &&
                        ModalRoute.of(c)?.isCurrent == true &&
                        identical(
                          ref.read(artworkProvider(artworkId)),
                          detail,
                        )) {
                      ref.invalidate(artworkProvider(artworkId));
                    }
                  },
                  builder: (issue) => UgoiraLoadingPanel.failure(issue: issue),
                ),
              ),
              data: (value) {
                if (ref.watch(artworkContentGateProvider(value.artwork)) !=
                    null) {
                  return page(
                    ArtworkContentGuard(
                      artwork: value.artwork,
                      child: const SizedBox.shrink(),
                    ),
                  );
                }
                if (value.artwork.kind != ArtworkKind.ugoira) {
                  return page(
                    Center(child: Text(c.l10n.ugoiraPlayerPageChild2)),
                  );
                }
                return _UgoiraSession(
                  key: ValueKey((scope, value.artwork.id)),
                  detail: value,
                  header: header,
                  appTheme: appTheme,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _UgoiraSession extends ConsumerStatefulWidget {
  const _UgoiraSession({
    required this.detail,
    required this.header,
    required this.appTheme,
    super.key,
  });
  final ArtworkDetail detail;
  final PreferredSizeWidget header;
  final ThemeData appTheme;
  @override
  ConsumerState<_UgoiraSession> createState() => _UgoiraSessionState();
}

class _UgoiraSessionState extends ConsumerState<_UgoiraSession>
    with WidgetsBindingObserver {
  bool _ownModal = false;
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

  Future<void> _sheet(
    Widget Function(Object) child, {
    bool export = false,
  }) async {
    if (_ownModal) return;
    final scope = ref.read(ugoiraScopeProvider);
    setState(() => _ownModal = true);
    final theme = widget.appTheme;
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      barrierColor: theme.brightness == Brightness.dark
          ? const Color(0x80000000)
          : null,
      isDismissible: !export,
      enableDrag: !export,
      backgroundColor: Colors.transparent,
      builder: (_) => UgoiraScopeGuard(
        scope: scope,
        detail: widget.detail,
        child: Theme(data: theme, child: child(scope)),
      ),
    );
    if (mounted) setState(() => _ownModal = false);
  }

  Future<void> _share() async {
    if (_ownModal) return;
    setState(() => _ownModal = true);
    await showArtworkShareSheet(
      context,
      widget.detail,
      feedbackMessenger: ScaffoldMessenger.maybeOf(context),
    );
    if (mounted) setState(() => _ownModal = false);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(ugoiraProvider(widget.detail.artwork.id));
    final controller = ref.read(
      ugoiraProvider(widget.detail.artwork.id).notifier,
    );
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (!current && !_ownModal && value.progress != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_ownModal &&
            ModalRoute.of(context)?.isCurrent == false) {
          controller.suspend();
        }
      });
    }
    final s = context.l10n;
    if (value.clip case final clip?) {
      return UgoiraFramePlayer(
        clip: clip,
        pageBuilder: (stage, controls, notice) => LayoutBuilder(
          builder: (context, bounds) {
            final padding = MediaQuery.paddingOf(context);
            final usable = math.max(
              0.0,
              bounds.maxHeight -
                  padding.top -
                  widget.header.preferredSize.height,
            );
            // Keep feedback and the stage reachable on short/large-text screens.
            // Controls scroll within their reserved slot instead of covering it.
            final controlLimit = math
                .max(0.0, usable - 160)
                .clamp(0.0, usable * .65);
            return Scaffold(
              appBar: widget.header,
              body: stage,
              bottomNavigationBar: ConstrainedBox(
                key: const ValueKey('ugoira-controls-slot'),
                constraints: BoxConstraints(maxHeight: controlLimit),
                child: SingleChildScrollView(
                  key: const ValueKey('ugoira-controls-scroll'),
                  primary: false,
                  child: controls,
                ),
              ),
              // Scaffold's floating slot also reserves this passive notice from
              // action SnackBars. No button role or action is added to the hint.
              floatingActionButton: notice == null
                  ? null
                  : SizedBox(
                      width: math.max(
                        0,
                        bounds.maxWidth - padding.horizontal - 32,
                      ),
                      child: notice,
                    ),
              floatingActionButtonLocation: _PlayerNoticeLocation(
                padding.left + 16,
              ),
              floatingActionButtonAnimator:
                  FloatingActionButtonAnimator.noAnimation,
            );
          },
        ),
        autoplay:
            ref.watch(allowAnimationAutoplayProvider) &&
            !MediaQuery.disableAnimationsOf(context),
        active: current && !_ownModal,
        chooseSpeed: (speed, change) =>
            _sheet((_) => UgoiraSpeedSheet(speed: speed, onChanged: change)),
        footer: Wrap(
          key: const ValueKey('ugoira-actions'),
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArtworkBookmarkControl(
                  artwork: widget.detail.artwork,
                  viewerStyle: true,
                ),
                AppImageAction(
                  key: const ValueKey('ugoira-share-artwork'),
                  tooltip: s.detailShareTitle,
                  label: s.share,
                  onPressed: _share,
                  icon: const AppGlyphIcon(
                    AppGlyph.shareOutline,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            FilledButton(
              key: const ValueKey('ugoira-export'),
              style: FilledButton.styleFrom(
                backgroundColor: AppActionColors.of(context).fill,
                foregroundColor: AppActionColors.of(context).onFill,
                minimumSize: const Size(99, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ).withoutPressOverlay(),
              onPressed: value.isBusy
                  ? null
                  : () => _sheet(
                      (scope) => ref.read(demoInteractionsProvider)
                          ? DemoExportSheet(clip: clip)
                          : UgoiraExportSheet(
                              detail: widget.detail,
                              scope: scope,
                            ),
                      export: true,
                    ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppGlyphIcon(
                    AppGlyph.downloadOutline,
                    color: value.isBusy
                        ? Theme.of(context).disabledColor
                        : AppActionColors.of(context).onFill,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.ugoiraLabelsUgoiraPhaseLabel5,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final scope = ref.read(ugoiraScopeProvider);
    bool isCurrent() =>
        mounted &&
        scope == ref.read(ugoiraScopeProvider) &&
        ModalRoute.of(context)?.isCurrent == true &&
        ref.read(artworkContentGateProvider(widget.detail.artwork)) == null;
    return Scaffold(
      appBar: widget.header,
      body: UgoiraLoadingPanel(
        state: value,
        onCancel: () {
          if (isCurrent()) controller.cancel();
        },
        onReload: () {
          if (isCurrent() &&
              !ref.read(ugoiraProvider(widget.detail.artwork.id)).isBusy) {
            controller.load();
          }
        },
        onLogin: () {
          if (isCurrent()) context.push('/settings/account');
        },
      ),
    );
  }
}

class _PlayerNoticeLocation extends FloatingActionButtonLocation {
  const _PlayerNoticeLocation(this.left);
  final double left;
  @override
  bool operator ==(Object other) =>
      other is _PlayerNoticeLocation && other.left == left;
  @override
  int get hashCode => left.hashCode;
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
    left,
    geometry.contentBottom - geometry.floatingActionButtonSize.height - 16,
  );
}

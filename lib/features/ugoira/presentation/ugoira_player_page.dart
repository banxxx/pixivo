import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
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
import '../domain/ugoira.dart';
import 'ugoira_frame_player.dart';
import 'ugoira_labels.dart';
import 'ugoira_sheets.dart';

class UgoiraPlayerPage extends ConsumerWidget {
  const UgoiraPlayerPage({required this.artworkId, super.key});
  final String artworkId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(ugoiraScopeProvider);
    final detail = ref.watch(artworkProvider(artworkId));
    return Theme(
      data: AppTheme.dark.copyWith(
        scaffoldBackgroundColor: const Color(0xff0b0c0e),
      ),
      child: Builder(
        builder: (c) => Scaffold(
          appBar: AppBar(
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
          ),
          body: detail.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(artworkProvider(artworkId)),
                child: Text(c.l10n.ugoiraPlayerPageChild),
              ),
            ),
            data: (value) {
              if (ref.watch(artworkContentGateProvider(value.artwork)) !=
                  null) {
                return ArtworkContentGuard(
                  artwork: value.artwork,
                  child: const SizedBox.shrink(),
                );
              }
              if (value.artwork.kind != ArtworkKind.ugoira) {
                return Center(child: Text(c.l10n.ugoiraPlayerPageChild2));
              }
              return _UgoiraSession(
                key: ValueKey((scope, value.artwork.id)),
                detail: value,
              );
            },
          ),
        ),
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
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isDismissible: !export,
      enableDrag: !export,
      backgroundColor: Colors.transparent,
      builder: (_) => UgoiraScopeGuard(
        scope: scope,
        detail: widget.detail,
        child: Theme(data: AppTheme.light, child: child(scope)),
      ),
    );
    if (mounted) setState(() => _ownModal = false);
  }

  Future<void> _share() async {
    if (_ownModal) return;
    setState(() => _ownModal = true);
    await showArtworkShareSheet(context, widget.detail);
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
        autoplay:
            ref.watch(allowAnimationAutoplayProvider) &&
            !MediaQuery.disableAnimationsOf(context),
        active: current && !_ownModal,
        chooseSpeed: (speed, change) =>
            _sheet((_) => UgoiraSpeedSheet(speed: speed, onChanged: change)),
        footer: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Wrap(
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
                  IconButton(
                    key: const ValueKey('ugoira-share-artwork'),
                    tooltip: s.ugoiraShareFile,
                    onPressed: _share,
                    icon: const AppGlyphIcon(
                      AppGlyph.shareOutline,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                key: const ValueKey('ugoira-export'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff2f6bff),
                  foregroundColor: Colors.white,
                ),
                onPressed: value.isBusy
                    ? null
                    : () => _sheet(
                        (scope) => UgoiraExportSheet(
                          detail: widget.detail,
                          scope: scope,
                        ),
                        export: true,
                      ),
                icon: const AppGlyphIcon(
                  AppGlyph.downloadOutline,
                  color: Colors.white,
                ),
                label: Text(
                  s.ugoiraLabelsUgoiraPhaseLabel5,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final progress = value.progress;
    return LayoutBuilder(
      builder: (context, bounds) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 34),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: bounds.maxHeight - 58,
            minWidth: bounds.maxWidth - 56,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: progress == null
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              if (progress != null) ...[
                SizedBox.square(
                  dimension: 32,
                  child: CircularProgressIndicator(
                    value: progress.fraction,
                    color: const Color(0xff2f6bff),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${ugoiraPhaseLabel(progress.phase)}${progress.fraction == null ? '' : ' · ${(progress.fraction! * 100).round()}%'}',
                  key: const ValueKey('ugoira-loading-label'),
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 16),
                Text(
                  s.ugoiraLoadingHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xffadb4bf),
                  ),
                ),
                TextButton(
                  key: const ValueKey('ugoira-cancel'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: controller.cancel,
                  child: Text(s.ugoiraPlayerPageChild4),
                ),
              ] else ...[
                Text(
                  s.ugoiraLoadFailed,
                  style: const TextStyle(fontSize: 20, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  value.canceled
                      ? s.ugoiraPlayerPageChild5
                      : ugoiraFailureLabel(
                          value.failure ??
                              const UgoiraFailure(UgoiraFailureKind.network),
                        ),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xffadb4bf),
                  ),
                ),
                const SizedBox(height: 24),
                UgoiraAction(
                  key: const ValueKey('ugoira-reload'),
                  label: s.ugoiraPlayerPageChild7,
                  onPressed: controller.load,
                ),
                if (value.failure?.kind ==
                    UgoiraFailureKind.authenticationRequired)
                  TextButton(
                    onPressed: () => context.push('/settings/account'),
                    child: Text(s.ugoiraPlayerPageChild6),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

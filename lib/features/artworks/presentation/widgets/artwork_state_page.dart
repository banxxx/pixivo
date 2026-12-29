import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/artwork_action_theme.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../content_control/application/content_action_scope.dart';
import '../../../content_control/presentation/content_action_scope_guard.dart';
import '../../application/artwork_actions_provider.dart';
import 'artwork_action_sheet.dart';

bool artworkStateCanPop(BuildContext context) =>
    GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

void leaveArtworkState(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/home');
    }
  } else if (Navigator.of(context).canPop()) {
    Navigator.pop(context);
  }
}

/// The same detail route keeps its identity through loading, gating and errors.
class ArtworkStateScaffold extends StatelessWidget {
  const ArtworkStateScaffold({required this.body, this.onInfo, super.key});
  final Widget body;
  final VoidCallback? onInfo;
  @override
  Widget build(BuildContext context) {
    final page = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ConstrainedBox(
              key: const ValueKey('artwork-state-header'),
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(
                children: [
                  if (artworkStateCanPop(context))
                    SizedBox(
                      width: 48,
                      height: 52,
                      child: IconButton(
                        key: const ValueKey('artwork-state-back'),
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: () => leaveArtworkState(context),
                        icon: const AppGlyphIcon(
                          AppGlyph.chevronLeft,
                          size: 22,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          context.l10n.artworkDetailPageTitle,
                          style: const TextStyle(
                            fontSize: 17,
                            height: 25 / 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (onInfo != null)
                    IconButton(
                      key: const ValueKey('artwork-state-info'),
                      tooltip: context.l10n.contentUnavailableLearn,
                      onPressed: onInfo,
                      icon: const AppGlyphIcon(AppGlyph.infoOutline, size: 22),
                    ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
    return body is ArtworkUnavailableContent
        ? ArtworkActionTheme(child: page)
        : page;
  }
}

Future<void> showArtworkUnavailableInfo(BuildContext context) =>
    showAppDialog<void>(
      context: context,
      barrierColor: ArtworkActionTheme.scrim(context),
      builder: (dialogContext) => ArtworkActionTheme(
        child: ContentActionScopeGuard(
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: AppFrostedModalSurface(
              elevatedFrost: true,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        dialogContext.l10n.contentUnavailableLearn,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(dialogContext.l10n.contentUnavailableExplanation),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(dialogContext.l10n.close),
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

class ArtworkUnavailableContent extends ConsumerStatefulWidget {
  const ArtworkUnavailableContent({
    required this.artworkId,
    required this.kind,
    super.key,
  });
  final String artworkId;
  final AppFailureKind kind;
  @override
  ConsumerState<ArtworkUnavailableContent> createState() =>
      _ArtworkUnavailableContentState();
}

class _ArtworkUnavailableContentState
    extends ConsumerState<ArtworkUnavailableContent> {
  bool _opening = false;
  String? _feedback;
  int _generation = 0;
  @override
  void didUpdateWidget(covariant ArtworkUnavailableContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artworkId != widget.artworkId ||
        oldWidget.kind != widget.kind) {
      _generation++;
      _opening = false;
      _feedback = null;
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    final actions = ref.read(artworkLinkActionsProvider);
    if (actions == null || !RegExp(r'^[1-9]\d*$').hasMatch(widget.artworkId)) {
      return;
    }
    final scope = ref.read(contentActionScopeProvider),
        id = widget.artworkId,
        generation = ++_generation;
    setState(() {
      _opening = true;
      _feedback = null;
    });
    bool opened;
    try {
      opened = await actions.open(id);
    } catch (_) {
      opened = false;
    }
    if (!mounted ||
        generation != _generation ||
        scope != ref.read(contentActionScopeProvider) ||
        !identical(actions, ref.read(artworkLinkActionsProvider))) {
      return;
    }
    setState(() {
      _opening = false;
      _feedback = opened
          ? context.l10n.contentOfficialOpened
          : context.l10n.artworkContentMenuSelect2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    void reset() => setState(() {
      _generation++;
      _opening = false;
      _feedback = null;
    });
    ref.listen(contentActionScopeProvider, (_, _) => reset());
    ref.listen(artworkLinkActionsProvider, (_, _) => reset());
    final canOpen =
        ref.watch(artworkLinkActionsProvider) != null &&
        RegExp(r'^[1-9]\d*$').hasMatch(widget.artworkId);
    final canBack = artworkStateCanPop(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  key: const ValueKey('artwork-unavailable-icon'),
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.brightness == Brightness.light
                        ? const Color(0xFFEDF0F5)
                        : colors.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppGlyphIcon(
                      AppGlyph.eyeOffOutline,
                      size: 28,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.contentUnavailableTitle,
                  key: const ValueKey('artwork-unavailable-title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 26 / 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.contentUnavailableBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 16 / 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: AppSurface.frosted(
                    key: const ValueKey('artwork-unavailable-meta'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: Row(
                        children: [
                          AppGlyphIcon(
                            AppGlyph.circleAlert,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.kind == AppFailureKind.permissionDenied
                                      ? l.contentUnavailableForbidden
                                      : l.contentUnavailableMissing,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 9,
                                    height: 13 / 9,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l.contentUnavailableMeta,
                                  style: TextStyle(
                                    fontSize: 9,
                                    height: 13 / 9,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                showArtworkUnavailableInfo(context),
                            style: TextButton.styleFrom(
                              textStyle: const TextStyle(
                                fontFamily: 'Noto Sans SC',
                                fontSize: 9,
                                height: 13 / 9,
                              ),
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            child: Text(l.contentUnavailableLearn),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: FilledButton.icon(
                    key: const ValueKey('artwork-state-leave'),
                    style: artworkSheetButtonStyle(context).copyWith(
                      textStyle: const WidgetStatePropertyAll(
                        TextStyle(
                          fontFamily: 'Noto Sans SC',
                          fontSize: 11,
                          height: 16 / 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    onPressed: () => leaveArtworkState(context),
                    icon: AppGlyphIcon(
                      canBack ? AppGlyph.chevronLeft : AppGlyph.home,
                      size: canBack ? 22 : 18,
                    ),
                    label: Text(
                      canBack
                          ? l.contentBackPrevious
                          : l.contentBrowseRecommended,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: OutlinedButton.icon(
                    key: const ValueKey('artwork-unavailable-open'),
                    style: artworkSheetButtonStyle(context, secondary: true)
                        .copyWith(
                          textStyle: const WidgetStatePropertyAll(
                            TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 10,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          side: WidgetStatePropertyAll(
                            BorderSide(
                              color: colors.brightness == Brightness.light
                                  ? const Color(0xFFE6EAF0)
                                  : colors.outlineVariant,
                            ),
                          ),
                          backgroundColor: WidgetStatePropertyAll(
                            colors.surface,
                          ),
                        ),
                    onPressed: canOpen && !_opening ? _open : null,
                    icon: const AppGlyphIcon(AppGlyph.externalLink, size: 14),
                    label: Text(
                      _opening
                          ? l.contentOfficialOpening
                          : l.contentOpenBrowser,
                    ),
                  ),
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _feedback!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  l.contentUnavailableOwnHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    height: 13 / 9,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

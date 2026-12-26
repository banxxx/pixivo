import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/modal_action_session.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_image.dart';
import '../application/spotlight_detail_providers.dart';
import '../domain/spotlight.dart';
import '../domain/spotlight_link_actions.dart';

Future<void> showSpotlightShare(
  BuildContext context,
  ModalActionSession session,
  SpotlightArticle article,
) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (_) => SpotlightShareSheet(article: article, session: session),
);

class SpotlightShareSheet extends ConsumerStatefulWidget {
  const SpotlightShareSheet({
    required this.article,
    required this.session,
    super.key,
  });
  final SpotlightArticle article;
  final ModalActionSession session;
  @override
  ConsumerState<SpotlightShareSheet> createState() =>
      _SpotlightShareSheetState();
}

class _SpotlightShareSheetState extends ConsumerState<SpotlightShareSheet> {
  bool _busy = false;
  String? _message;
  final _anchor = GlobalKey();
  final _feedback = GlobalKey();
  ModalRoute<dynamic>? _route;
  int _operation = 0, _version = 0;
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

  Future<void> _act(SpotlightLinkAction action, int version) async {
    if (version != _version || _busy || !_active) return;
    widget.session.beginLocalAction();
    final operation = ++_operation;
    _version++;
    final box = _anchor.currentContext?.findRenderObject() as RenderBox?;
    SpotlightShareOrigin? origin;
    if (box != null && box.hasSize) {
      final p = box.localToGlobal(Offset.zero);
      origin = (
        left: p.dx,
        top: p.dy,
        width: box.size.width,
        height: box.size.height,
      );
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    var result = SpotlightLinkResult.unavailable;
    try {
      Future<SpotlightLinkResult> run() => runSpotlightLink(
        ref.read(spotlightLinksProvider),
        action,
        widget.article,
        origin: origin,
      );
      result = action == SpotlightLinkAction.copy
          ? await run()
          : await widget.session.external(run);
    } catch (_) {
      // Cancellation is an explicit result. Adapter errors are retryable.
    }
    if (!mounted ||
        !widget.session.current(_route) ||
        operation != _operation) {
      return;
    }
    final l = context.l10n;
    setState(() {
      _busy = false;
      _message = switch (result) {
        SpotlightLinkResult.copied => l.novelDetailCopied,
        SpotlightLinkResult.opened => l.spotDetailOpened,
        SpotlightLinkResult.unavailable => l.spotDetailActionFailed,
        _ => null,
      };
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _feedback.currentContext;
      if (_active && operation == _operation && target != null) {
        Scrollable.ensureVisible(target, alignment: 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _route = ModalRoute.of(context);
    widget.session.attach(_route);
    ref.watch(spotlightDetailScopeProvider);
    widget.session.check();
    if (!widget.session.valid) return const SizedBox.shrink();
    final version = ++_version;
    void close() {
      if (version != _version || !_active) return;
      _operation++;
      widget.session.close(_route);
    }

    final colors = Theme.of(context).colorScheme;
    final l = context.l10n, a = widget.article;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final enabled =
        ref.watch(spotlightLinksProvider) != null && !_busy && _active;
    Widget tile(
      String key,
      String label,
      IconData icon,
      SpotlightLinkAction action,
    ) => SizedBox(
      width: large ? 96 : 64,
      child: TextButton(
        key: ValueKey(key),
        onPressed: enabled ? () => _act(action, version) : null,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: colors.onSurface,
        ).withoutPressOverlay(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
    return AppFrostedModalSurface(
      key: const ValueKey('spot-share-sheet'),
      sheet: true,
      child: SizedBox(
        height: large ? MediaQuery.sizeOf(context).height * .86 : 378,
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.spotDetailShareTitle,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        AppSheetCloseButton(
                          buttonKey: const ValueKey('spot-share-close'),
                          tooltip: l.close,
                          onPressed: close,
                        ),
                      ],
                    ),
                    Row(
                      key: const ValueKey('spot-share-preview'),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            width: 42,
                            height: 56,
                            child: AppImage(uri: a.thumbnail),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.title.isEmpty ? l.spotDetailTitle : a.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                l.spotDetailShareMeta,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        KeyedSubtree(
                          key: _anchor,
                          child: tile(
                            'spot-share-system',
                            l.detailSystemShare,
                            Icons.ios_share,
                            SpotlightLinkAction.share,
                          ),
                        ),
                        tile(
                          'spot-share-copy',
                          l.detailCopyLink,
                          Icons.link,
                          SpotlightLinkAction.copy,
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    TextButton(
                      key: const ValueKey('spot-share-browser'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: colors.onSurface,
                      ).withoutPressOverlay(),
                      onPressed: enabled
                          ? () => _act(SpotlightLinkAction.browser, version)
                          : null,
                      child: Row(
                        children: [
                          const Icon(Icons.open_in_new, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.detailOpenBrowser,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  l.spotDetailShareBrowserBody,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 16),
                        ],
                      ),
                    ),
                    if (_message != null)
                      Padding(
                        key: _feedback,
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _message!,
                            key: const ValueKey('spot-share-feedback'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    if (ref.watch(spotlightLinksProvider) == null)
                      Text(l.spotDetailActionFailed),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  key: const ValueKey('spot-share-cancel'),
                  onPressed: close,
                  style: TextButton.styleFrom(
                    minimumSize: Size.fromHeight(large ? 64 : 48),
                    backgroundColor: colors.surfaceContainerLow,
                    foregroundColor: colors.onSurface,
                  ).withoutPressOverlay(),
                  child: Text(l.cancel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

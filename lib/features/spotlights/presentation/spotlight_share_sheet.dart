import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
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
  barrierColor: CollectionStyle.dark(context)
      ? const Color(0x8F000000)
      : const Color(0x4D000000),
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
      AppGlyph icon,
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
                color: CollectionStyle.panel(context),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppGlyphIcon(icon, size: 19),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: enabled
                    ? colors.onSurfaceVariant
                    : Theme.of(context).disabledColor,
              ),
            ),
          ],
        ),
      ),
    );
    return AppFrostedModalSurface(
      key: const ValueKey('spot-share-sheet'),
      sheet: true,
      elevatedFrost: true,
      child: SizedBox(
        height: large
            ? MediaQuery.sizeOf(context).height * .86
            : _message != null
            ? 410
            : 378,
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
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
                    elevatedFrost: true,
                    tooltip: l.close,
                    onPressed: close,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        KeyedSubtree(
                          key: _anchor,
                          child: tile(
                            'spot-share-system',
                            l.detailSystemShare,
                            AppGlyph.shareUp,
                            SpotlightLinkAction.share,
                          ),
                        ),
                        tile(
                          'spot-share-copy',
                          l.detailCopyLink,
                          AppGlyph.link,
                          SpotlightLinkAction.copy,
                        ),
                      ],
                    ),
                    Divider(
                      height: 36,
                      thickness: 1,
                      color: colors.outlineVariant,
                    ),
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
                          AppGlyphIcon(
                            AppGlyph.externalLink,
                            size: 16,
                            color: enabled ? colors.onSurfaceVariant : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.detailOpenBrowser,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                Text(
                                  l.spotDetailShareBrowserBody,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                    color: enabled
                                        ? colors.onSurfaceVariant
                                        : Theme.of(context).disabledColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppGlyphIcon(
                            AppGlyph.chevronRight,
                            size: 14,
                            color: colors.outline,
                          ),
                        ],
                      ),
                    ),
                    if (_message != null)
                      Padding(
                        key: _feedback,
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppGlyphIcon(
                                _message == l.spotDetailActionFailed
                                    ? AppGlyph.circleAlert
                                    : AppGlyph.circleCheck,
                                size: 16,
                                color: _message == l.spotDetailActionFailed
                                    ? CollectionStyle.warning(context)
                                    : CollectionStyle.dark(context)
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF047857),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _message!,
                                  key: const ValueKey('spot-share-feedback'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                            ],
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
                  style: CollectionStyle.button(
                    context,
                    secondary: true,
                    size: 12,
                  ),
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

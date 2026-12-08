import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_image.dart';
import '../application/spotlight_detail_providers.dart';
import '../domain/spotlight.dart';
import '../domain/spotlight_link_actions.dart';

Future<void> showSpotlightShare(
  BuildContext context,
  WidgetRef ref,
  SpotlightArticle article,
) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (_) => SpotlightShareSheet(
    article: article,
    scope: ref.read(spotlightDetailScopeProvider),
  ),
);

class SpotlightShareSheet extends ConsumerStatefulWidget {
  const SpotlightShareSheet({
    required this.article,
    required this.scope,
    super.key,
  });
  final SpotlightArticle article;
  final Object scope;
  @override
  ConsumerState<SpotlightShareSheet> createState() =>
      _SpotlightShareSheetState();
}

class _SpotlightShareSheetState extends ConsumerState<SpotlightShareSheet> {
  bool _busy = false;
  String? _message;
  final _anchor = GlobalKey();
  final _feedback = GlobalKey();
  bool get current =>
      mounted && widget.scope == ref.read(spotlightDetailScopeProvider);
  Future<void> _act(SpotlightLinkAction action) async {
    if (_busy || !current) return;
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
      result = await runSpotlightLink(
        ref.read(spotlightLinksProvider),
        action,
        widget.article,
        origin: origin,
      );
    } catch (_) {}
    if (!mounted || !current) return;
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
      if (current && target != null) {
        Scrollable.ensureVisible(target, alignment: 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.scope != ref.watch(spotlightDetailScopeProvider)) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) {
          Navigator.of(context).removeRoute(route!);
        }
      });
      return const SizedBox.shrink();
    }
    final l = context.l10n, a = widget.article;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final enabled = ref.watch(spotlightLinksProvider) != null && !_busy;
    Widget tile(
      String key,
      String label,
      IconData icon,
      SpotlightLinkAction action,
    ) => SizedBox(
      width: 64,
      child: TextButton(
        key: ValueKey(key),
        onPressed: enabled ? () => _act(action) : null,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: const Color(0xFF17181A),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: Color(0xFFF6F7F9),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Color(0xFF656D78)),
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
                    color: const Color(0xFFDDE0E6),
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
                        IconButton(
                          key: const ValueKey('spot-share-close'),
                          tooltip: l.close,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 18),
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
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF656D78),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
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
                        const SizedBox(width: 24),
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
                        foregroundColor: const Color(0xFF17181A),
                      ),
                      onPressed: enabled
                          ? () => _act(SpotlightLinkAction.browser)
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
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF656D78),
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
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    minimumSize: Size.fromHeight(large ? 64 : 48),
                    backgroundColor: const Color(0xFFF6F7F9),
                    foregroundColor: const Color(0xFF17181A),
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/artwork_action_theme.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_action_sheet.dart';
import '../application/content_action_scope.dart';
import '../application/content_control_providers.dart';
import 'content_action_scope_guard.dart';

Future<bool?> showSensitiveArtworkDialog(
  BuildContext context,
  WidgetRef ref,
  Artwork artwork, {
  String? leaveLabel,
}) async {
  final scope = ref.read(sensitiveContentScopeProvider);
  if (ref.read(artworkContentGateProvider(artwork)) !=
      ArtworkContentGate.sensitive) {
    return null;
  }
  final result = await showAppDialog<(bool, bool)>(
    context: context,
    useSafeArea: false,
    barrierColor: ArtworkActionTheme.scrim(context),
    builder: (_) => ArtworkActionTheme(
      child: SensitiveArtworkDialog(artwork: artwork, leaveLabel: leaveLabel),
    ),
  );
  if (!context.mounted ||
      scope != ref.read(sensitiveContentScopeProvider) ||
      result == null) {
    return null;
  }
  if (!result.$1) return false;
  return ref
      .read(contentControlsProvider.notifier)
      .confirmSensitive(artwork, forSession: result.$2);
}

class SensitiveArtworkDialog extends ConsumerStatefulWidget {
  const SensitiveArtworkDialog({
    required this.artwork,
    this.leaveLabel,
    super.key,
  });
  final Artwork artwork;
  final String? leaveLabel;
  @override
  ConsumerState<SensitiveArtworkDialog> createState() =>
      _SensitiveArtworkDialogState();
}

class _SensitiveArtworkDialogState
    extends ConsumerState<SensitiveArtworkDialog> {
  bool _forSession = false;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    ref.listen(artworkContentGateProvider(widget.artwork), (_, gate) {
      if (gate != ArtworkContentGate.sensitive) {
        closeContentActionRoute(context);
      }
    });
    return ContentActionScopeGuard(
      sensitive: true,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 330),
          child: AppFrostedModalSurface(
            key: const ValueKey('sensitive-dialog'),
            elevatedFrost: true,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      key: const ValueKey('sensitive-icon'),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.brightness == Brightness.light
                            ? const Color(0xFFFFF6E5)
                            : const Color(0xFF353024),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppGlyphIcon(
                          AppGlyph.eyeOffOutline,
                          size: 22,
                          color: colors.brightness == Brightness.light
                              ? const Color(0xFFB7791F)
                              : const Color(0xFFE6BC6D),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Semantics(
                      header: true,
                      child: Text(
                        l.contentSensitiveTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          height: 29 / 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      l.contentSensitiveBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 17 / 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Container(
                      key: const ValueKey('sensitive-info'),
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        children: [
                          AppGlyphIcon(
                            AppGlyph.shieldCheck,
                            size: 13,
                            color: AppColors.commentMutedIconFor(
                              colors.brightness,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l.contentSensitiveHint,
                              style: TextStyle(
                                fontSize: 10,
                                height: 14 / 10,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 9),
                    MergeSemantics(
                      child: InkWell(
                        key: const ValueKey('sensitive-session'),
                        onTap: () => setState(() => _forSession = !_forSession),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Checkbox(
                              activeColor: colors.primary,
                              checkColor: colors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              side: BorderSide(color: colors.outlineVariant),
                              value: _forSession,
                              onChanged: (v) =>
                                  setState(() => _forSession = v ?? false),
                            ),
                            Flexible(
                              child: Text(
                                l.contentSensitiveSession,
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 14 / 10,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    LayoutBuilder(
                      key: const ValueKey('sensitive-buttons'),
                      builder: (context, constraints) {
                        final leave = TextButton(
                          key: const ValueKey('sensitive-leave'),
                          style:
                              artworkSheetButtonStyle(
                                context,
                                secondary: true,
                              ).copyWith(
                                textStyle: const WidgetStatePropertyAll(
                                  TextStyle(
                                    fontFamily: 'Noto Sans SC',
                                    fontSize: 12,
                                    height: 17 / 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          onPressed: () =>
                              Navigator.pop(context, (false, false)),
                          child: Text(widget.leaveLabel ?? l.cancel),
                        );
                        final proceed = FilledButton.icon(
                          key: const ValueKey('sensitive-continue'),
                          style: artworkSheetButtonStyle(context),
                          onPressed: () =>
                              Navigator.pop(context, (true, _forSession)),
                          icon: const Icon(Icons.visibility_outlined, size: 14),
                          label: Text(l.contentSensitiveContinue),
                        );
                        // Leave room for four characters, the eye icon and button padding.
                        final labelWidth =
                            MediaQuery.textScalerOf(context).scale(12) * 4;
                        if ((constraints.maxWidth - 10) / 2 < labelWidth + 38) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              leave,
                              const SizedBox(height: 10),
                              proceed,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: leave),
                            const SizedBox(width: 10),
                            Expanded(child: proceed),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

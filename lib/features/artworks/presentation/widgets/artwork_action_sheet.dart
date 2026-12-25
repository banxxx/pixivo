import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_press.dart';
import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_sheet_close_button.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../content_control/application/content_control_providers.dart';
import '../../../content_control/application/official_content_actions_provider.dart';
import '../../../downloads/application/download_controller.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/artwork_actions_provider.dart';
import '../../application/artwork_providers.dart';
import '../../domain/artwork.dart';
import 'artwork_image.dart';

class ArtworkActionScopeGuard extends ConsumerWidget {
  const ArtworkActionScopeGuard({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      final route = ModalRoute.of(context), navigator = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) {
          navigator.removeRoute(route!);
        }
      });
    }

    ref.listen(artworkAccountScopeProvider, (_, _) => close());
    ref.listen(currentUserIdProvider, (_, _) => close());
    ref.listen(artworkRepositoryProvider, (_, _) => close());
    ref.listen(artworkLinkActionsProvider, (_, _) => close());
    ref.listen(artworkShareImageActionsProvider, (_, _) => close());
    ref.listen(officialContentActionsProvider, (_, _) => close());
    ref.listen(contentControlsRepositoryProvider, (_, _) => close());
    ref.listen(downloadManagerProvider, (_, _) => close());
    return child;
  }
}

class ArtworkActionSheet extends StatelessWidget {
  const ArtworkActionSheet({
    required this.title,
    required this.child,
    required this.footer,
    required this.sheetKey,
    this.subtitle,
    this.busy = false,
    this.onClose,
    this.headerAction,
    super.key,
  });
  final String title, sheetKey;
  final String? subtitle;
  final Widget child, footer;
  final Widget? headerAction;
  final bool busy;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return ArtworkActionScopeGuard(
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: AppFrostedModalSurface(
          key: ValueKey(sheetKey),
          sheet: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 22,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: subtitle == null ? 48 : 56,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontSize: 24,
                                        height: 35 / 24,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (subtitle != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          height: 16 / 11,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              ?headerAction,
                              AppSheetCloseButton(
                                key: ValueKey('$sheetKey-close'),
                                tooltip: context.l10n.close,
                                onPressed: busy
                                    ? null
                                    : onClose ?? () => Navigator.pop(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                      child,
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          subtitle == null ? 5 : 4,
                          16,
                          keyboard > 0
                              ? 14
                              : math.max(
                                  14,
                                  MediaQuery.viewPaddingOf(context).bottom,
                                ),
                        ),
                        child: footer,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ArtworkActionPreview extends ConsumerWidget {
  const ArtworkActionPreview({
    required this.artwork,
    this.metadata,
    this.coverHeight = 54,
    super.key,
  });
  final double coverHeight;
  final Artwork artwork;
  final String? metadata;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ConstrainedBox(
    key: const ValueKey('artwork-action-preview'),
    constraints: BoxConstraints(minHeight: coverHeight),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            width: 42,
            height: coverHeight,
            child: ref.watch(artworkContentGateProvider(artwork)) == null
                ? ArtworkImage(
                    artwork: artwork,
                    usage: ArtworkImageUsage.thumbnail,
                    fit: BoxFit.cover,
                  )
                : ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                  ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                artwork.title.isEmpty
                    ? context.l10n.untitledArtwork
                    : artwork.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 17 / 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                metadata ?? artwork.artist.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 14 / 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

ButtonStyle artworkSheetButtonStyle(
  BuildContext context, {
  bool secondary = false,
}) => TextButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  textStyle: TextStyle(
    fontWeight: secondary ? FontWeight.w400 : FontWeight.w600,
    fontFamily: 'Noto Sans SC',
    fontSize: 12,
    height: 17 / 12,
  ),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  backgroundColor: secondary
      ? Theme.of(context).colorScheme.surfaceContainerLow
      : null,
  foregroundColor: secondary
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : null,
).withoutPressOverlay();

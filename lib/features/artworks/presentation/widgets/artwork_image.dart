import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/application/app_preferences_provider.dart';
import '../../../settings/domain/app_preferences.dart';

import '../../domain/artwork.dart';
import '../../domain/artwork_page.dart';
import '../../application/artwork_account_scope.dart';
import '../artwork_image_source.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../content_control/presentation/artwork_content_guard.dart';

export '../artwork_image_source.dart' show ArtworkImageUsage;

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    required this.artwork,
    this.page,
    this.fit = BoxFit.cover,
    this.usage = ArtworkImageUsage.thumbnail,
    this.foreground,
    this.compactPlaceholder = false,
    this.minDecodeWidth = 1,
    this.stateBuilder,
    super.key,
  });

  final Artwork artwork;
  final ArtworkPage? page;
  final BoxFit fit;
  final ArtworkImageUsage usage;
  final Widget? foreground;
  final bool compactPlaceholder;
  final int minDecodeWidth;
  final AppImageStateBuilder? stateBuilder;

  @override
  Widget build(BuildContext context) => ArtworkContentGuard(
    artwork: artwork,
    compact: compactPlaceholder,
    child: _ResolvedArtworkImage(this),
  );
}

class _ResolvedArtworkImage extends ConsumerStatefulWidget {
  const _ResolvedArtworkImage(this.image);
  final ArtworkImage image;
  @override
  ConsumerState<_ResolvedArtworkImage> createState() => _ArtworkImageState();
}

class _ArtworkImageState extends ConsumerState<_ResolvedArtworkImage> {
  Object? _identity;
  Uri? _uri;

  @override
  Widget build(BuildContext context) {
    final input = widget.image;
    final images = input.page?.images ?? input.artwork.images;
    final size = input.page == null || input.page!.index == 0
        ? input.page?.size ?? input.artwork.size
        : input.page!.size;
    final preferences = ref.watch(appPreferencesProvider);
    final networkState = ref.watch(networkAccessProvider);
    final network = networkState.asData?.value;
    final identity = (
      input.artwork.id,
      input.page?.index,
      input.usage,
      images.medium,
      images.large,
      images.squareMedium,
      images.original,
      ref.watch(artworkAccountScopeProvider),
    );
    if (_identity != identity) {
      _uri = null;
      // A restored preference applies to the first request. Later preference
      // and network changes must not replace an already displayed image.
      if (!preferences.restoring &&
          (preferences.value.listQuality != ListImageQuality.adaptive ||
              !networkState.isLoading)) {
        final quality = preferences.value.listQuality;
        final large =
            quality == ListImageQuality.large ||
            quality == ListImageQuality.adaptive &&
                (network == NetworkAccess.wifi ||
                    network == NetworkAccess.other);
        _uri = selectArtworkImage(
          images,
          usage: input.usage == ArtworkImageUsage.original
              ? ArtworkImageUsage.original
              : large
              ? ArtworkImageUsage.detail
              : ArtworkImageUsage.thumbnail,
        );
        _identity = identity;
      }
    }
    return AppImage(
      uri: _uri,
      sourceWidth: size?.width,
      minDecodeWidth: input.minDecodeWidth,
      fit: input.fit,
      foreground: input.foreground,
      stateBuilder: input.stateBuilder,
    );
  }
}

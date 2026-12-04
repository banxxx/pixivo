import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/config/app_data_mode.dart';
import '../../application/artwork_providers.dart';
import '../../domain/artwork.dart';

/// Online reads display the server snapshot until S12 adds coordinated writes.
class ArtworkBookmarkControl extends ConsumerWidget {
  const ArtworkBookmarkControl({
    required this.artwork,
    this.compact = true,
    super.key,
  });

  final Artwork artwork;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    final saved = online
        ? artwork.isBookmarked
        : ref.watch(
            savedArtworkIdsProvider.select((ids) => ids.contains(artwork.id)),
          );
    final title = artwork.title.isEmpty ? '未命名作品' : artwork.title;
    final status = switch (saved) {
      true => '已收藏',
      false => '未收藏',
      null => '收藏状态未知',
    };
    final tooltip = online
        ? '$status $title，收藏操作准备中'
        : saved == true
        ? '取消收藏 $title'
        : '收藏 $title';
    final VoidCallback? onPressed = online
        ? null
        : () => ref.read(savedArtworkIdsProvider.notifier).toggle(artwork.id);
    final icon = saved == null
        ? Icons.help_outline_rounded
        : Icons.favorite_border_rounded;
    if (compact) {
      return IconButton(
        tooltip: tooltip,
        isSelected: saved,
        icon: Icon(icon, size: 18),
        selectedIcon: const Icon(
          Icons.favorite_rounded,
          size: 18,
          color: AppColors.accent,
        ),
        onPressed: onPressed,
      );
    }
    return Tooltip(
      message: tooltip,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(saved == true ? Icons.favorite_rounded : icon),
        label: Text(
          online
              ? status
              : saved == true
              ? '已收藏'
              : '收藏作品',
        ),
      ),
    );
  }
}

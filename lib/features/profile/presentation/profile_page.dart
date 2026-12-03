import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/artwork_grid.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedIds = ref.watch(savedArtworkIdsProvider);
    final feed = ref.watch(artworksProvider);
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey('profile-scroll'),
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: '我的',
              trailing: IconButton(
                tooltip: '设置',
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.accentSoft,
                    child: Icon(Icons.person_outline, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('访客', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          '本地预览模式\n收藏仅保留在本次会话',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '我的收藏',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text('${savedIds.length} 件作品'),
                ],
              ),
            ),
          ),
          ...feed.when(
            data: (artworks) {
              final saved = artworks
                  .where((art) => savedIds.contains(art.id))
                  .toList();
              return [
                if (saved.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: PageMessage(
                      title: '把喜欢的画留在这里',
                      message: '在作品下方点击书签即可收藏。',
                      icon: Icons.bookmark_border_rounded,
                      action: TextButton(
                        onPressed: () => context.go('/home'),
                        child: const Text('去看看作品'),
                      ),
                    ),
                  )
                else
                  ArtworkGrid(artworks: saved),
              ];
            },
            loading: () => const [
              SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, stackTrace) => [
              SliverFillRemaining(
                child: PageMessage(
                  title: '收藏加载失败',
                  action: TextButton(
                    onPressed: () => ref.invalidate(artworksProvider),
                    child: const Text('重试'),
                  ),
                ),
              ),
            ],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/config/app_data_mode.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/application/auth_state.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final savedIds = demo
        ? ref.watch(savedArtworkIdsProvider)
        : const <String>{};
    final feed = demo ? ref.watch(savedArtworksProvider) : null;
    final account = ref.watch(authStateProvider);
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
                        Text(
                          account.phase == AuthPhase.requiresLogin
                              ? '登录已失效'
                              : account.hasSession
                              ? '已登录'
                              : '访客',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          demo ? '本地预览模式\n收藏仅保留在本次会话' : '在线浏览模式',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton(
                          onPressed: () => context.push('/settings/account'),
                          child: Text(
                            account.hasSession
                                ? '账号与安全'
                                : account.phase == AuthPhase.requiresLogin
                                ? '重新登录'
                                : account.authorizationAvailable
                                ? '登录 Pixiv'
                                : '登录功能准备中',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (demo)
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
          if (!demo)
            SliverFillRemaining(
              hasScrollBody: false,
              child: account.hasSession
                  ? const PageMessage(
                      title: '收藏功能准备中',
                      icon: Icons.favorite_border_rounded,
                    )
                  : const ArtworkLoginMessage(),
            ),
          if (demo)
            ...feed!.when(
              data: (saved) {
                return [
                  if (saved.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: PageMessage(
                        title: '把喜欢的画留在这里',
                        message: '在作品下方点击爱心即可收藏。',
                        icon: Icons.favorite_border_rounded,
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
                      onPressed: () => ref.invalidate(savedArtworksProvider),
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

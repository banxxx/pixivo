import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/domain/artist_detail.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/domain/artist.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/application/auth_state.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _refresh(WidgetRef ref, String? userId) async {
    if (userId == null) return;
    ref.invalidate(artistDetailProvider(userId));
    try {
      await ref.read(artistDetailProvider(userId).future);
    } catch (_) {
      // The profile section keeps the retry action visible.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final account = ref.watch(authStateProvider);
    final userId = ref.watch(currentUserIdProvider);
    final canReadProfile = userId != null && (demo || account.hasSession);
    final profile = canReadProfile
        ? ref.watch(artistDetailProvider(userId))
        : null;
    final fallbackName = account.phase == AuthPhase.requiresLogin
        ? '登录已失效'
        : demo
        ? '本地预览'
        : account.hasSession
        ? '已登录'
        : '尚未登录';
    final routeId = userId == null ? null : Uri.encodeComponent(userId);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref, canReadProfile ? userId : null),
        child: CustomScrollView(
          key: const PageStorageKey('profile-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (profile != null)
                      profile.when(
                        data: (detail) => _ProfileIdentity(detail: detail),
                        loading: () => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ProfileIdentity(fallbackName: fallbackName),
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(
                              semanticsLabel: '正在加载个人资料',
                            ),
                          ],
                        ),
                        error: (error, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ProfileIdentity(fallbackName: fallbackName),
                            TextButton(
                              onPressed: () => _refresh(ref, userId),
                              child: const Text('资料加载失败，重试'),
                            ),
                          ],
                        ),
                      )
                    else
                      _ProfileIdentity(fallbackName: fallbackName),
                    if (demo) ...[
                      const SizedBox(height: 8),
                      Text(
                        '本地预览模式',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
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
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  ListTile(
                    key: const ValueKey('profile-bookmarks'),
                    leading: const Icon(Icons.favorite_border_rounded),
                    title: const Text('我的收藏'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/bookmarks'),
                  ),
                  ListTile(
                    key: const ValueKey('profile-private-bookmarks'),
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('私密收藏'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/bookmarks?visibility=private'),
                  ),
                  if (canReadProfile) ...[
                    ListTile(
                      leading: const Icon(Icons.people_outline),
                      title: const Text('关注作者'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/following'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.visibility_off_outlined),
                      title: const Text('私密关注'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        '/artists/$routeId/following?visibility=private',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: const Text('粉丝'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/followers'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.people_alt_outlined),
                      title: const Text('好 P 友'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/mypixiv'),
                    ),
                  ],
                  ListTile(
                    key: const ValueKey('profile-history'),
                    leading: const Icon(Icons.history),
                    title: const Text('浏览历史'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/history'),
                  ),
                  const ListTile(
                    enabled: false,
                    leading: Icon(Icons.download_outlined),
                    title: Text('下载管理'),
                    trailing: Text('开发中'),
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({this.detail, this.fallbackName = '已登录'});

  final ArtistDetail? detail;
  final String fallbackName;

  @override
  Widget build(BuildContext context) {
    final artist = detail?.artist ?? const Artist();
    final name = artist.name.trim().isEmpty ? fallbackName : artist.name;
    final illustrationCount = detail?.illustrationCount;
    final mangaCount = detail?.mangaCount;
    final workCount = illustrationCount != null && mangaCount != null
        ? illustrationCount + mangaCount
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ArtistAvatar(artist: artist, size: 64),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                name,
                style: Theme.of(context).textTheme.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (detail != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              if (workCount != null) Text('作品 $workCount'),
              if (detail!.publicBookmarkCount != null)
                Text('公开收藏 ${detail!.publicBookmarkCount}'),
              if (detail!.followingCount != null)
                Text('关注 ${detail!.followingCount}'),
            ],
          ),
        ],
      ],
    );
  }
}

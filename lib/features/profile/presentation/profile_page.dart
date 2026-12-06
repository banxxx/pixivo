import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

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
        ? context.l10n.artworkLoginMessageChildren
        : demo
        ? context.l10n.contentPreferencesPageTitle2
        : account.hasSession
        ? context.l10n.accountPageStatusTitle5
        : context.l10n.accountPageStatusTitle3;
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
                title: context.l10n.navigationProfile,
                trailing: IconButton(
                  tooltip: context.l10n.settings,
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
                            LinearProgressIndicator(
                              semanticsLabel:
                                  context.l10n.profilePageSemanticsLabel,
                            ),
                          ],
                        ),
                        error: (error, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ProfileIdentity(fallbackName: fallbackName),
                            TextButton(
                              onPressed: () => _refresh(ref, userId),
                              child: Text(context.l10n.profilePageChild),
                            ),
                          ],
                        ),
                      )
                    else
                      _ProfileIdentity(fallbackName: fallbackName),
                    if (demo) ...[
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.profilePageChildren,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    TextButton(
                      onPressed: () => context.push('/settings/account'),
                      child: Text(
                        account.hasSession
                            ? context.l10n.accountPageChildren
                            : account.phase == AuthPhase.requiresLogin
                            ? context.l10n.artworkLoginMessageChild
                            : account.authorizationAvailable
                            ? context.l10n.artistFailureMessageChild
                            : context.l10n.accountPageStatusTitle2,
                      ),
                    ),
                    if (canReadProfile)
                      TextButton(
                        onPressed: () => context.push('/profile/edit'),
                        child: Text(context.l10n.profileEditPageTitle),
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
                    title: Text(context.l10n.myBookmarks),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/bookmarks'),
                  ),
                  ListTile(
                    key: const ValueKey('profile-novel-bookmarks'),
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(context.l10n.novelBookmarksPageTitle2),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/novels/bookmarks'),
                  ),
                  ListTile(
                    key: const ValueKey('profile-private-bookmarks'),
                    leading: const Icon(Icons.lock_outline),
                    title: Text(context.l10n.bookmarkTagCreatePageLabel2),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/bookmarks?visibility=private'),
                  ),
                  if (canReadProfile) ...[
                    ListTile(
                      leading: const Icon(Icons.people_outline),
                      title: Text(context.l10n.followedArtists),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/following'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.visibility_off_outlined),
                      title: Text(context.l10n.privateFollowing),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        '/artists/$routeId/following?visibility=private',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(context.l10n.followers),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/followers'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.people_alt_outlined),
                      title: Text(context.l10n.friends),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artists/$routeId/mypixiv'),
                    ),
                  ],
                  ListTile(
                    key: const ValueKey('profile-history'),
                    leading: const Icon(Icons.history),
                    title: Text(context.l10n.historyPageTitle2),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/history'),
                  ),
                  ListTile(
                    key: const ValueKey('profile-downloads'),
                    leading: const Icon(Icons.download_outlined),
                    title: Text(context.l10n.downloads),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/downloads'),
                  ),
                  ListTile(
                    key: const ValueKey('profile-reading'),
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(context.l10n.profilePageTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/reading'),
                  ),
                  if (demo)
                    ListTile(
                      key: const ValueKey('profile-ugoira-demo'),
                      leading: const Icon(Icons.play_circle_outline),
                      title: Text(context.l10n.profilePageTitle2),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/artworks/demo-ugoira/ugoira'),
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
  const _ProfileIdentity({this.detail, this.fallbackName});

  final ArtistDetail? detail;
  final String? fallbackName;

  @override
  Widget build(BuildContext context) {
    final artist = detail?.artist ?? const Artist();
    final name = artist.name.trim().isEmpty
        ? fallbackName ?? context.l10n.signedIn
        : artist.name;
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
              if (workCount != null)
                Text(
                  context.l10n.mangaSeriesPageTitle3((workCount).toString()),
                ),
              if (detail!.publicBookmarkCount != null)
                Text(
                  context.l10n.profilePageChildren2(
                    (detail!.publicBookmarkCount).toString(),
                  ),
                ),
              if (detail!.followingCount != null)
                Text(
                  context.l10n.artistPageChild2(
                    (detail!.followingCount).toString(),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

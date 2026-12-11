import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/domain/artist_detail.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/presentation/account_status.dart';
import 'profile_components.dart';

bool _profileExpired(AuthState account) =>
    account.phase == AuthPhase.requiresLogin ||
    (!account.hasSession &&
        !account.isGuest &&
        account.accounts.any(
          (item) => item.id == account.selectedAccountId && item.requiresLogin,
        ));

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _refresh(WidgetRef ref, String? userId) async {
    if (userId == null) return;
    ref.invalidate(artistDetailProvider(userId));
    try {
      await ref.read(artistDetailProvider(userId).future);
    } catch (_) {
      // The inline failure keeps the retry action available.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(appDataModeProvider) == AppDataMode.demo;
    final account = ref.watch(authStateProvider);
    final expired = _profileExpired(account);
    final userId = ref.watch(currentUserIdProvider);
    final canReadProfile =
        userId != null && !account.isGuest && (demo || account.hasSession);
    final profile = canReadProfile
        ? ref.watch(artistDetailProvider(userId))
        : null;
    final routeId = userId == null ? null : Uri.encodeComponent(userId);
    void go(String path) => context.push(path);
    void openStat(String target) => go(switch (target) {
      'bookmarks' => '/bookmarks',
      'works' => '/artists/$routeId',
      _ => '/artists/$routeId/$target',
    });
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref, canReadProfile ? userId : null),
        child: CustomScrollView(
          key: const PageStorageKey('profile-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(left: 20, right: 7),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            key: const ValueKey('profile-heading'),
                            context.l10n.navigationProfile,
                            style: TextStyle(
                              fontSize: 17,
                              height: 25 / 17,
                              fontWeight: expired
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.settings,
                        onPressed: () => go('/settings'),
                        icon: const AppGlyphIcon(AppGlyph.settings, size: 22),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canReadProfile) ...[
                      _SignedInPanel(
                        detail: profile?.asData?.value,
                        onEdit: () => go('/profile/edit'),
                        onOpenStat: openStat,
                      ),
                      if (profile!.isLoading)
                        LinearProgressIndicator(
                          semanticsLabel:
                              context.l10n.profilePageSemanticsLabel,
                        ),
                      if (profile.hasError)
                        TextButton(
                          onPressed: () => _refresh(ref, userId),
                          child: Text(context.l10n.profilePageChild),
                        ),
                      ProfileSection(
                        title: context.l10n.profileCollectionSection,
                        children: [
                          ProfileEntry(
                            key: const ValueKey('profile-bookmarks'),
                            title: context.l10n.myBookmarks,
                            glyph: AppGlyph.heartFilled,
                            tone: AppIconTone.rose,
                            onTap: () => go('/bookmarks'),
                          ),
                          ProfileEntry(
                            key: const ValueKey('profile-private-bookmarks'),
                            title: context.l10n.bookmarkTagCreatePageLabel2,
                            glyph: AppGlyph.lock,
                            tone: AppIconTone.amber,
                            onTap: () => go('/bookmarks?visibility=private'),
                          ),
                          ProfileEntry(
                            key: const ValueKey('profile-following'),
                            title: context.l10n.profileFollowedArtists,
                            glyph: AppGlyph.users,
                            tone: AppIconTone.sage,
                            onTap: () => go('/artists/$routeId/following'),
                          ),
                          ProfileEntry(
                            key: const ValueKey('profile-private-following'),
                            title: context.l10n.profilePrivateFollowing,
                            glyph: AppGlyph.eyeOff,
                            tone: AppIconTone.sky,
                            onTap: () => go(
                              '/artists/$routeId/following?visibility=private',
                            ),
                          ),
                        ],
                      ),
                      ProfileSection(
                        title: context.l10n.profileReadingSection,
                        children: [
                          _history(context, go),
                          ProfileEntry(
                            key: const ValueKey('profile-reading'),
                            title: context.l10n.profileReadingShelf,
                            glyph: AppGlyph.book,
                            tone: AppIconTone.violet,
                            onTap: () => go('/reading'),
                          ),
                          _downloads(context, go),
                        ],
                      ),
                    ] else ...[
                      _SignedOutPanel(account: account),
                      ProfileSection(
                        title: context.l10n.profileLocalContent,
                        gap: 20,
                        children: [
                          _history(context, go, local: true, expired: expired),
                          _downloads(
                            context,
                            go,
                            local: true,
                            expired: expired,
                          ),
                        ],
                      ),
                      if (account.isGuest)
                        ProfileSection(
                          title: context.l10n.profileAccountFeatures,
                          gap: 20,
                          children: [
                            ProfileEntry(
                              title: context.l10n.profileCollectionSection,
                              subtitle: context
                                  .l10n
                                  .profileAccountFeaturesDescription,
                              glyph: AppGlyph.heartFilled,
                              tone: AppIconTone.rose,
                              onTap: () => go('/login'),
                            ),
                          ],
                        ),
                    ],
                    if (demo && !account.isGuest) ...[
                      const SizedBox(height: 28),
                      Text(
                        context.l10n.profilePageChildren,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton(
                        onPressed: () => go('/settings/account'),
                        child: Text(context.l10n.accountPageChildren),
                      ),
                      TextButton(
                        key: const ValueKey('profile-ugoira-demo'),
                        onPressed: () => go('/artworks/demo-ugoira/ugoira'),
                        child: Text(context.l10n.profilePageTitle2),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ProfileEntry _history(
    BuildContext context,
    void Function(String) go, {
    bool local = false,
    bool expired = false,
  }) => ProfileEntry(
    key: const ValueKey('profile-history'),
    title: context.l10n.historyPageTitle2,
    subtitle: local ? context.l10n.profileLocalHistoryDescription : null,
    titleWeight: expired ? FontWeight.w500 : FontWeight.w400,
    glyph: AppGlyph.history,
    tone: AppIconTone.accent,
    onTap: () => go('/history'),
  );

  ProfileEntry _downloads(
    BuildContext context,
    void Function(String) go, {
    bool local = false,
    bool expired = false,
  }) => ProfileEntry(
    key: const ValueKey('profile-downloads'),
    title: context.l10n.downloads,
    subtitle: local ? context.l10n.profileLocalDownloadsDescription : null,
    titleWeight: expired ? FontWeight.w500 : FontWeight.w400,
    glyph: AppGlyph.download,
    tone: AppIconTone.green,
    onTap: () => go('/downloads'),
  );
}

class _SignedInPanel extends StatelessWidget {
  const _SignedInPanel({
    required this.detail,
    required this.onEdit,
    required this.onOpenStat,
  });
  final ArtistDetail? detail;
  final VoidCallback onEdit;
  final void Function(String) onOpenStat;

  @override
  Widget build(BuildContext context) => AppSurface.frosted(
    key: const ValueKey('profile-identity-panel'),
    emphasized: true,
    child: Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 104),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 15, 12),
            child: ProfileIdentity(detail: detail, onEdit: onEdit),
          ),
        ),
        ProfileStats(detail: detail, onOpen: onOpenStat),
      ],
    ),
  );
}

class _SignedOutPanel extends ConsumerWidget {
  const _SignedOutPanel({required this.account});
  final AuthState account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final tint = AppIconPalette.of(context).tones[AppIconTone.sky]!;
    final neutral = AppIconPalette.of(context).tones[AppIconTone.neutral]!;
    final guest = account.isGuest;
    final expired = _profileExpired(account);
    final blocked =
        account.isBusy ||
        account.issue == AuthIssue.restore ||
        account.issue == AuthIssue.clear;
    void signIn() =>
        context.push(expired ? '/login?next=%2Fprofile' : '/login');
    final title = guest
        ? context.l10n.profileGuestTitle
        : expired
        ? context.l10n.profileExpiredTitle
        : context.l10n.accountPageStatusTitle3;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: tint.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.l10n.profileGuestBadge,
        style: TextStyle(
          fontSize: 10.5,
          height: 15 / 10.5,
          fontWeight: FontWeight.w400,
          color: tint.foreground,
        ),
      ),
    );
    return AppSurface.frosted(
      key: ValueKey(guest ? 'profile-guest-panel' : 'profile-signed-out-panel'),
      emphasized: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, guest ? 20 : 18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 290 ||
                MediaQuery.textScalerOf(context).scale(12) > 16;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      key: const ValueKey('profile-default-avatar'),
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: guest ? tint.background : neutral.background,
                      ),
                      child: AppGlyphIcon(
                        guest ? AppGlyph.compass : AppGlyph.userRound,
                        size: guest ? 26 : 27,
                        color: guest ? tint.foreground : neutral.foreground,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            key: const ValueKey('profile-signed-out-title'),
                            title,
                            style: TextStyle(
                              fontSize: 20,
                              height: 1.45,
                              fontWeight: expired
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            key: const ValueKey('profile-signed-out-subtitle'),
                            guest
                                ? context.l10n.profileGuestDescription
                                : expired
                                ? context.l10n.profileExpiredDescription
                                : context.l10n.profileSignInDescription,
                            style: TextStyle(
                              fontSize: 12,
                              height: 17 / 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (guest && !compact) ...[
                      const SizedBox(width: 10),
                      badge,
                    ],
                  ],
                ),
                if (guest && compact) ...[
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: badge),
                ],
                SizedBox(height: guest ? 16 : 18),
                if (guest)
                  compact
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              context.l10n.profileGuestSignInReason,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            AppButton(
                              onPressed: signIn,
                              child: Text(
                                context.l10n.profileGuestSignIn,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      context.l10n.profileGuestSignInReason,
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 17 / 12,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _GuestSignInButton(onTap: signIn),
                          ],
                        )
                else ...[
                  AppButton(
                    key: const ValueKey('profile-sign-in'),
                    onPressed: blocked ? null : signIn,
                    child: Text(
                      expired
                          ? context.l10n.artworkLoginMessageChild
                          : context.l10n.artistFailureMessageChild,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: expired ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('profile-enter-guest'),
                    style: expired
                        ? TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          )
                        : null,
                    onPressed: blocked
                        ? null
                        : () async {
                            await ref
                                .read(authStateProvider.notifier)
                                .useGuest();
                          },
                    child: Text(
                      context.l10n.profileEnterGuest,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: expired ? FontWeight.w500 : FontWeight.w400,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                if (account.isBusy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                if (account.issue != null && !account.isBusy) ...[
                  const SizedBox(height: 12),
                  Text(
                    key: const ValueKey('profile-auth-failure'),
                    account.issue == AuthIssue.select
                        ? context.l10n.profileGuestFailed
                        : accountFailureMessage(account),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  TextButton(
                    key: const ValueKey('profile-auth-retry'),
                    onPressed:
                        {
                          AuthIssue.select,
                          AuthIssue.clear,
                          AuthIssue.restore,
                        }.contains(account.issue)
                        ? ref.read(authStateProvider.notifier).retry
                        : signIn,
                    child: Text(accountRetryLabel(account.issue!)),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Q3 paints a 44px button at the bottom of a 48px accessible target.
class _GuestSignInButton extends StatelessWidget {
  const _GuestSignInButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = context.l10n.profileGuestSignIn;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 88,
              height: 48,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Ink(
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w400,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

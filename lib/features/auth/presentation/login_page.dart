import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/auth_providers.dart';
import 'account_status.dart';

/// P1 uses bundled, explicitly approved decorative artwork, never account data.
class LoginPage extends ConsumerWidget {
  const LoginPage({
    this.continueLocation = '/home',
    this.onSignIn,
    this.onRetry,
    this.blockNavigation = false,
    super.key,
  });
  final String continueLocation;
  final VoidCallback? onSignIn;
  final VoidCallback? onRetry;
  final bool blockNavigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authStateProvider);
    final controller = ref.read(authStateProvider.notifier);
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final available =
        account.authorizationAvailable &&
        !account.isBusy &&
        account.issue == null;
    ref.listen(authStateProvider, (old, next) {
      if ((next.hasSession || next.isGuest) &&
          !((old?.hasSession ?? false) || (old?.isGuest ?? false)) &&
          next.issue == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted &&
              (ref.read(authStateProvider).hasSession ||
                  ref.read(authStateProvider).isGuest) &&
              GoRouter.of(context)
                      .routerDelegate
                      .currentConfiguration
                      .last
                      .matchedLocation ==
                  '/login') {
            context.go(continueLocation);
          }
        });
      }
    });
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) {
            final large = MediaQuery.textScalerOf(context).scale(14) > 20;
            final bottom = math.max(30.0, MediaQuery.paddingOf(context).bottom);
            final minimum = math.max(0.0, viewport.maxHeight - 12 - 30);
            final spacing = math.max(20.0, (minimum - 597) / 4);
            return SingleChildScrollView(
              key: const ValueKey('login-scroll'),
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 38),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: AppGlyphIcon(
                            AppGlyph.aperture,
                            size: 21,
                            color: colors.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          flex: large ? 2 : 0,
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Pixivo',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 25,
                                height: 30 / 25,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            strings.loginUnofficial,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 15 / 10.5,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacing),
                  const _WelcomeGallery(),
                  SizedBox(height: spacing),
                  Semantics(
                    header: true,
                    child: Text(
                      strings.loginWelcome,
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.3,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    strings.loginDescription,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: spacing),
                  AppSurface.frosted(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            key: const ValueKey('welcome-sign-in'),
                            onPressed: account.hasSession
                                ? () => context.go(continueLocation)
                                : available
                                ? onSignIn ?? controller.signIn
                                : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AppGlyphIcon(
                                  AppGlyph.externalLink,
                                  size: 17,
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    account.hasSession
                                        ? strings.settingsSectionsChild
                                        : strings.loginWithPixiv,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 20 / 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            key: const ValueKey('welcome-guest'),
                            onPressed: account.isBusy || account.issue != null
                                ? null
                                : () async {
                                    await controller.useGuest();
                                    if (context.mounted &&
                                        ref.read(authStateProvider).isGuest &&
                                        ref.read(authStateProvider).issue ==
                                            null) {
                                      context.go(continueLocation);
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor:
                                  colors.brightness == Brightness.light
                                  ? const Color(0xFFF5F7FA)
                                  : colors.surfaceContainerHighest,
                              foregroundColor: colors.onSurface,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AppGlyphIcon(AppGlyph.compass, size: 17),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    strings.profileEnterGuest,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 20 / 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (account.isBusy ||
                              account.issue != null ||
                              !account.authorizationAvailable) ...[
                            const SizedBox(height: 12),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                account.issue != null
                                    ? accountFailureMessage(account)
                                    : accountStatusTitle(account),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            if (!account.authorizationAvailable)
                              Text(
                                accountStatusDescription(
                                  account,
                                  ref.watch(appDataModeProvider),
                                ),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (account.isBusy) const LinearProgressIndicator(),
                            if (account.canCancelAuthorization)
                              TextButton(
                                onPressed: controller.cancelSignIn,
                                child: Text(strings.accountPageChild),
                              ),
                            if (account.issue != null && !account.isBusy)
                              TextButton(
                                onPressed: onRetry ?? controller.retry,
                                child: Text(accountRetryLabel(account.issue!)),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: spacing),
                  Text(
                    strings.loginAgreement,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 15 / 10.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      for (final link in [
                        ('terms', strings.loginTerms),
                        ('privacy', strings.loginPrivacy),
                      ])
                        SizedBox(
                          height: large ? null : 48,
                          child: TextButton(
                            key: ValueKey('welcome-${link.$1}'),
                            onPressed: blockNavigation
                                ? null
                                : () => context.push('/settings/${link.$1}'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              alignment: Alignment.topCenter,
                              minimumSize: const Size(48, 48),
                            ),
                            child: Text(
                              link.$2,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 16 / 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeGallery extends StatelessWidget {
  const _WelcomeGallery();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(1.0, constraints.maxWidth / 350);
        Widget artwork(String asset, double width, double height) => Container(
          width: width,
          height: height,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xE6FFFFFF),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0629313D),
                offset: Offset(0, 7),
                blurRadius: 22,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/welcome/$asset.png', fit: BoxFit.cover),
          ),
        );
        return SizedBox(
          height: 282 * scale,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.center,
            child: SizedBox(
              width: 350,
              height: 282,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 4,
                    top: 65,
                    child: Transform.rotate(
                      angle: -math.pi / 30,
                      alignment: Alignment.topLeft,
                      child: artwork('silver', 126, 180),
                    ),
                  ),
                  Positioned(
                    left: 224,
                    top: 48,
                    child: Transform.rotate(
                      angle: math.pi / 30,
                      alignment: Alignment.topLeft,
                      child: artwork('lace', 122, 183),
                    ),
                  ),
                  Positioned(
                    left: 79,
                    top: 8,
                    child: artwork('window', 194, 260),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

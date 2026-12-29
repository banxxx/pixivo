import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../core/config/app_data_mode.dart';
import '../../../core/network/pixiv_hosts.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_surface_shadow.dart';
import '../../settings/application/service_probe_providers.dart';
import '../../settings/presentation/connection_diagnostics_dialog.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';
import 'account_status.dart';
import 'account_theme.dart';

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
    final connectionMode = ref.watch(serviceProbeProvider)?.mode;
    final invalidProxy = connectionMode == PixivConnectionMode.invalidProxy;
    final controller = ref.read(authStateProvider.notifier);
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final canAuthorize =
        !invalidProxy && account.authorizationAvailable && !account.isBusy;
    final retryAuthorization =
        canAuthorize &&
        !account.hasSession &&
        account.issue == AuthIssue.authorize;
    final VoidCallback? primaryAction;
    final String primaryLabel;
    if (account.hasSession) {
      primaryAction = () => context.go(continueLocation);
      primaryLabel = strings.settingsSectionsChild;
    } else if (retryAuthorization) {
      primaryAction = onRetry ?? controller.retry;
      primaryLabel = strings.retry;
    } else {
      primaryAction = canAuthorize && account.issue == null
          ? onSignIn ?? controller.signIn
          : null;
      primaryLabel = strings.loginWithPixiv;
    }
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
    final bottom = math.max(0.0, 30 - MediaQuery.paddingOf(context).bottom);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final large = MediaQuery.textScalerOf(context).scale(14) > 20;
            final minimum = math.max(0.0, viewport.maxHeight - 12 - bottom);
            // Share the available space between the five sections after text
            // and actions have laid out. Small screens can still scroll.
            final gap = EdgeInsets.symmetric(
              vertical: retryAuthorization ? 11 : 16,
            );
            return SingleChildScrollView(
              key: const ValueKey('login-scroll'),
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minimum),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    Padding(padding: gap, child: const _WelcomeGallery()),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            strings.loginWelcome,
                            style: const TextStyle(
                              fontSize: 30,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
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
                      ],
                    ),
                    Padding(
                      padding: gap,
                      child: _LoginPanel(
                        showRetry: retryAuthorization,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (retryAuthorization) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    accountFailureMessage(account),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: colors.error),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              FilledButton(
                                key: const ValueKey('welcome-sign-in'),
                                onPressed: primaryAction,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppGlyphIcon(
                                      retryAuthorization
                                          ? AppGlyph.refresh
                                          : AppGlyph.externalLink,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Text(
                                        primaryLabel,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 20 / 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              FilledButton(
                                key: const ValueKey('welcome-guest'),
                                onPressed:
                                    account.isBusy || account.issue != null
                                    ? null
                                    : () async {
                                        await controller.useGuest();
                                        if (context.mounted &&
                                            ref
                                                .read(authStateProvider)
                                                .isGuest &&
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
                                ).withoutPressOverlay(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const AppGlyphIcon(
                                      AppGlyph.compass,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Text(
                                        strings.profileEnterGuest,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 20 / 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (connectionMode != null) ...[
                                const SizedBox(height: 4),
                                TextButton.icon(
                                  key: const ValueKey(
                                    'welcome-network-diagnostics',
                                  ),
                                  onPressed: blockNavigation || account.isBusy
                                      ? null
                                      : () =>
                                            showConnectionDiagnostics(context),
                                  icon: const AppGlyphIcon(
                                    AppGlyph.wifi,
                                    size: 16,
                                  ),
                                  label: Text(
                                    strings.connectionDiagnosticsTitle,
                                  ),
                                ),
                              ],
                              if (invalidProxy ||
                                  account.isBusy ||
                                  (account.issue != null &&
                                      !retryAuthorization) ||
                                  !account.authorizationAvailable) ...[
                                const SizedBox(height: 12),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    account.issue != null
                                        ? accountFailureMessage(account)
                                        : accountStatusTitle(account),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                                if (!account.authorizationAvailable ||
                                    invalidProxy)
                                  Text(
                                    invalidProxy
                                        ? strings
                                              .connectionDiagnosticsInvalidProxy
                                        : accountStatusDescription(
                                            account,
                                            ref.watch(appDataModeProvider),
                                          ),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                if (account.isBusy) ...[
                                  const SizedBox(height: 8),
                                  const LinearProgressIndicator(),
                                ],
                                if (account.canCancelAuthorization)
                                  TextButton(
                                    onPressed: controller.cancelSignIn,
                                    child: Text(strings.accountPageChild),
                                  ),
                                if (account.issue != null && !account.isBusy)
                                  TextButton(
                                    onPressed: onRetry ?? controller.retry,
                                    child: Text(
                                      accountRetryLabel(account.issue!),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          strings.loginAgreement,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 15 / 10.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),

                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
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
                                      : () => context.push(
                                          '/settings/${link.$1}',
                                        ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    alignment: Alignment.center,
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
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginPanel extends StatefulWidget {
  const _LoginPanel({required this.showRetry, required this.child});
  final bool showRetry;
  final Widget child;

  @override
  State<_LoginPanel> createState() => _LoginPanelState();
}

class _LoginPanelState extends State<_LoginPanel> {
  @override
  void initState() {
    super.initState();
    if (widget.showRetry) _revealRetry();
  }

  @override
  void didUpdateWidget(_LoginPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showRetry && !oldWidget.showRetry) _revealRetry();
  }

  // A multiline error can push the action that was just tapped off screen.
  // Only adjust on entry to the failure state, never on an unrelated rebuild.
  void _revealRetry() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.showRetry) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
      // Prioritize the message and primary action if the panel is taller
      // than the viewport or the user scrolled down during authorization.
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  @override
  Widget build(BuildContext context) => AppSurface.frosted(child: widget.child);
}

class _WelcomeGallery extends StatelessWidget {
  const _WelcomeGallery();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(1.0, constraints.maxWidth / 350);
        final dark = Theme.of(context).brightness == Brightness.dark;
        final radius = BorderRadius.circular(16);
        Widget artwork(String asset, double width, double height) => Container(
          width: width,
          height: height,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: dark
                ? AccountTheme.raised.withAlpha(0xE6)
                : const Color(0xE6FFFFFF),
            borderRadius: radius,
          ),
          foregroundDecoration: AppSurfaceShadow.panel(
            borderRadius: radius,
            color: dark
                ? AppSurfaces.darkRaisedShadow
                : AppSurfaces.of(context).panelShadow,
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

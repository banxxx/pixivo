import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_data_mode.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/application/auth_state.dart';
import '../../features/settings/application/app_preferences_provider.dart';
import '../../features/settings/application/interaction_preferences_provider.dart';
import '../../features/settings/domain/interaction_preferences.dart';

/// An initial-only gate. Explicit platform routes bypass it in GoRouter.
class StartupPage extends ConsumerWidget {
  const StartupPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(appPreferencesProvider);
    final account = ref.watch(authStateProvider);
    final destination = preferences.value.interaction.startup;
    final last = destination == StartupDestination.lastHome
        ? ref.watch(lastHomeProvider)
        : null;
    if (!preferences.restoring &&
        account.phase != AuthPhase.initializing &&
        last?.isLoading != true) {
      final root = destination == StartupDestination.lastHome
          ? last?.asData?.value ?? StartupDestination.recommended
          : destination;
      final target = preferences.restoreFailed ? '/home' : root.location;
      final welcome =
          ref.watch(appDataModeProvider) == AppDataMode.online &&
          !account.hasSession &&
          !account.isGuest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final router = GoRouter.of(context);
        // A deep link or user navigation received while restoring always wins.
        if (router.routeInformationProvider.value.uri.path != '/startup') {
          return;
        }
        router.go(
          welcome
              ? Uri(
                  path: '/login',
                  queryParameters: {'next': target},
                ).toString()
              : target,
        );
      });
    }
    return const Scaffold(
      body: Center(
        child: SizedBox.square(
          dimension: 32,
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

String safeStartupContinuation(String? value) =>
    StartupDestination.fromRoot(Uri.tryParse(value ?? '') ?? Uri())?.location ??
    '/home';

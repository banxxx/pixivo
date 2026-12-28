import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../shared/theme/app_motion.dart';
import '../shared/theme/app_font_licenses.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import '../features/history/application/local_storage_providers.dart';
import '../features/downloads/application/download_controller.dart';
import '../features/settings/application/app_preferences_provider.dart';
import '../features/settings/domain/app_preferences.dart';
import '../features/settings/presentation/background_privacy_cover.dart';
import '../features/settings/presentation/interaction_feedback_host.dart';
import '../features/auth/presentation/login_recovery_feedback_host.dart';

class PixivoApp extends ConsumerWidget {
  const PixivoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppFontLicenses.register();
    ref.watch(localStorageSessionProvider);
    ref.watch(downloadControllerProvider);
    final preferences = ref.watch(appPreferencesProvider).value;
    final reduce =
        preferences.motion == MotionPreference.reduce ||
        (preferences.motion == MotionPreference.system &&
            WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures
                .disableAnimations);
    return MaterialApp.router(
      title: 'Pixivo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        brightness: Brightness.light,
        accent: preferences.theme.accentArgb == null
            ? null
            : Color(preferences.theme.accentArgb!),
      ),
      darkTheme: AppTheme.build(
        brightness: Brightness.dark,
        accent: preferences.theme.accentArgb == null
            ? null
            : Color(preferences.theme.accentArgb!),
      ),
      themeMode: switch (preferences.appearance) {
        AppAppearance.system => ThemeMode.system,
        AppAppearance.light => ThemeMode.light,
        AppAppearance.dark => ThemeMode.dark,
      },
      themeAnimationDuration: reduce ? Duration.zero : const AppMotion().theme,
      themeAnimationCurve: const AppMotion().curve,
      locale: preferences.followSystemLanguage
          ? null
          : const Locale('zh', 'CN'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations:
              preferences.motion == MotionPreference.reduce ||
              (preferences.motion == MotionPreference.system &&
                  MediaQuery.disableAnimationsOf(context)),
        ),
        child: InteractionFeedbackHost(
          isArtworkDetail: () {
            final routes = ref
                .read(appRouterProvider)
                .routerDelegate
                .currentConfiguration;
            return routes.isNotEmpty &&
                routes.last.route.path == artworkDetailPath;
          },
          child: LoginRecoveryFeedbackHost(
            location: () => ref
                .read(appRouterProvider)
                .routerDelegate
                .currentConfiguration
                .uri
                .path,
            child: BackgroundPrivacyCover(
              child: SafeArea(top: false, bottom: false, child: child!),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import '../features/history/application/local_storage_providers.dart';

class PixivoApp extends ConsumerWidget {
  const PixivoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localStorageSessionProvider);
    return MaterialApp.router(
      title: 'Pixivo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

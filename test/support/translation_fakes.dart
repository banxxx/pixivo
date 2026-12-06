import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';
import 'package:pixivo/features/translation/data/secure_translation_repository.dart';
import 'package:pixivo/features/translation/presentation/translation_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

TranslationVendor syntheticVendor({
  String id = 'synthetic-vendor',
  String name = '我的翻译服务',
  bool tested = true,
}) => TranslationVendor(
  id: id,
  name: name,
  baseUrl: 'https://api.example.com/v1',
  credentialRef: '$id-credential',
  selectedModel: 'translate-standard',
  models: const [
    TranslationModel('translate-standard'),
    TranslationModel('translate-fast'),
  ],
  testedModels: tested ? const ['translate-standard'] : const [],
);

class SyntheticTranslationGateway implements TranslationGateway {
  int tests = 0, discoveries = 0;
  TranslationFailure? failure;
  Completer<TranslationTestReply>? pendingTest;
  Completer<List<TranslationModel>>? pendingDiscovery;
  CancellationSignal? signal;
  TranslationVendor? last;
  String? lastKey;
  List<TranslationModel> found = const [
    TranslationModel('translate-discovered'),
  ];
  @override
  Future<TranslationTestReply> test(
    TranslationVendor v,
    String? key,
    CancellationSignal cancellation,
  ) async {
    tests++;
    last = v;
    lastKey = key;
    signal = cancellation;
    if (failure != null) throw TranslationException(failure!);
    return pendingTest?.future ??
        const TranslationTestReply('早上好。', Duration(milliseconds: 1200));
  }

  @override
  Future<List<TranslationModel>> discover(
    TranslationVendor v,
    String? key,
    CancellationSignal cancellation,
  ) async {
    discoveries++;
    last = v;
    lastKey = key;
    signal = cancellation;
    if (failure != null) throw TranslationException(failure!);
    return pendingDiscovery?.future ?? found;
  }
}

class TranslationFixture {
  TranslationFixture({Duration timeout = const Duration(seconds: 25)}) {
    repository = SecureTranslationRepository(
      read: () async {
        reads++;
        if (failRead) throw StateError('synthetic read');
        return raw;
      },
      write: (value) async {
        writes++;
        if (pendingWrite != null) await pendingWrite!.future;
        if (failWrite) throw StateError('synthetic write');
        raw = value;
        if (loseAck) throw StateError('synthetic acknowledgement');
      },
    );
    container = ProviderContainer(
      overrides: [
        translationRepositoryProvider.overrideWithValue(repository),
        translationGatewayProvider.overrideWithValue(gateway),
        translationTimeoutProvider.overrideWithValue(timeout),
      ],
    );
  }
  String? raw;
  bool failRead = false, failWrite = false, loseAck = false;
  int reads = 0, writes = 0;
  Completer<void>? pendingWrite;
  late final SecureTranslationRepository repository;
  final gateway = SyntheticTranslationGateway();
  late final ProviderContainer container;
  GoRouter? router;
  TranslationController get controller =>
      container.read(translationControllerProvider.notifier);
  TranslationState get state => container.read(translationControllerProvider);
  Future<void> seed({bool active = true, bool three = false}) async {
    final vendors = [
      syntheticVendor(),
      if (three) syntheticVendor(id: 'synthetic-backup', name: 'DeepSeek'),
      if (three)
        syntheticVendor(id: 'synthetic-third', name: '通义千问', tested: false),
    ];
    await repository.save(
      TranslationDirectory(
        vendors: vendors,
        active: active ? vendors.first : null,
      ),
      expectedRevision: 0,
      credentials: {
        for (final v in vendors) v.credentialRef!: 'DEMO-NOT-A-KEY',
      },
    );
  }

  Future<void> edit() async {
    await controller.load();
    controller.openVendor(state.directory.vendors.first);
  }

  Widget app({
    GlobalKey? boundary,
    bool dark = false,
    bool fromReader = false,
  }) {
    router ??= GoRouter(
      initialLocation: '/settings/translation',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Text('synthetic settings')),
          routes: [
            GoRoute(
              path: 'translation',
              builder: (_, _) =>
                  TranslationSettingsPage(fromReader: fromReader),
            ),
          ],
        ),
      ],
    );
    return UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: boundary,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: dark ? AppTheme.dark : AppTheme.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('zh', 'CN')],
        ),
      ),
    );
  }

  void dispose() {
    router?.dispose();
    container.dispose();
  }
}

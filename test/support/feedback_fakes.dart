import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/application/feedback_controller.dart';
import 'package:pixivo/features/settings/application/license_providers.dart';
import 'package:pixivo/features/settings/data/bundled_app_licenses.dart';
import 'package:pixivo/features/settings/domain/app_info.dart';
import 'package:pixivo/features/settings/domain/app_license.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';
import 'package:pixivo/features/settings/presentation/about_page.dart';
import 'package:pixivo/features/settings/presentation/feedback_page.dart';
import 'package:pixivo/features/settings/presentation/licenses_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

const syntheticFeedback = '切换图片来源后，部分缩略图没有加载出来。\n返回页面后重新进入，图片恢复显示。';

FeedbackAttachment syntheticAttachment([String id = 'synthetic-image']) =>
    FeedbackAttachment(
      id: id,
      mimeType: 'image/png',
      bytes: base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jXioAAAAASUVORK5CYII=',
      ),
    );

class SyntheticFeedbackRepository implements FeedbackRepository {
  int calls = 0;
  FeedbackFailure? failure;
  Completer<FeedbackReceipt>? pending;
  FeedbackSubmission? last;
  CancellationSignal? cancellation;
  String receipt = 'synthetic-receipt';
  @override
  Future<FeedbackReceipt> submit(
    FeedbackSubmission submission,
    CancellationSignal cancellation,
  ) async {
    calls++;
    last = submission;
    this.cancellation = cancellation;
    if (failure != null) throw FeedbackException(failure!);
    return pending?.future ?? FeedbackReceipt(receipt);
  }
}

class SyntheticFeedbackPicker implements FeedbackAttachmentPicker {
  List<FeedbackAttachment> selected = [];
  Completer<List<FeedbackAttachment>>? pending;
  int calls = 0, remaining = -1;
  CancellationSignal? cancellation;
  @override
  Future<List<FeedbackAttachment>> pick(
    int remaining,
    CancellationSignal cancellation,
  ) async {
    calls++;
    this.remaining = remaining;
    this.cancellation = cancellation;
    return pending?.future ?? selected;
  }
}

class SyntheticFeedbackEnvironment implements FeedbackEnvironmentReader {
  int calls = 0;
  bool fail = false;
  Completer<FeedbackEnvironment>? pending;
  @override
  Future<FeedbackEnvironment> read() async {
    calls++;
    if (fail) throw StateError('synthetic');
    return pending?.future ??
        const FeedbackEnvironment(
          appVersion: '1.0.0 (1)',
          systemVersion: 'Synthetic OS',
        );
  }
}

class SyntheticLicenses implements AppLicenseReader {
  bool fail = false;
  int calls = 0;
  Completer<List<AppLicense>>? pending;
  List<AppLicense> items = [
    for (final m in featuredLicenseMetadata)
      AppLicense(
        name: m.name,
        version: m.version,
        spdx: m.spdx,
        group: m.group,
        notices: ['Synthetic license notice for ${m.name}.'],
      ),
  ];
  @override
  Future<List<AppLicense>> read() async {
    calls++;
    if (fail) throw StateError('synthetic');
    return pending?.future ?? items;
  }
}

class FeedbackFixture {
  FeedbackFixture({
    this.configured = true,
    Duration timeout = const Duration(seconds: 20),
  }) {
    container = ProviderContainer(
      overrides: [
        feedbackRepositoryProvider.overrideWithValue(
          configured ? repository : null,
        ),
        feedbackAttachmentPickerProvider.overrideWithValue(
          configured ? picker : null,
        ),
        feedbackEnvironmentReaderProvider.overrideWithValue(environment),
        feedbackTimeoutProvider.overrideWithValue(timeout),
        appLicenseReaderProvider.overrideWithValue(licenses),
        appBuildInfoProvider.overrideWith(
          (_) async => const AppBuildInfo('1.0.0', '1'),
        ),
        externalLinkLauncherProvider.overrideWithValue((uri) async {
          links.add(uri);
          return launchResult;
        }),
      ],
    );
    container.listen(feedbackControllerProvider, (_, _) {});
  }
  final bool configured;
  final repository = SyntheticFeedbackRepository();
  final picker = SyntheticFeedbackPicker();
  final environment = SyntheticFeedbackEnvironment();
  final licenses = SyntheticLicenses();
  final links = <Uri>[];
  bool launchResult = true;
  late final ProviderContainer container;
  GoRouter? router;
  FeedbackController get controller =>
      container.read(feedbackControllerProvider.notifier);
  FeedbackState get state => container.read(feedbackControllerProvider);
  void fill() =>
      controller.update(FeedbackDraft(description: syntheticFeedback));
  Widget app({
    String path = '/settings/feedback',
    GlobalKey? boundary,
    bool dark = false,
  }) {
    router ??= GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Text('synthetic settings')),
          routes: [
            GoRoute(path: 'feedback', builder: (_, _) => const FeedbackPage()),
            GoRoute(path: 'about', builder: (_, _) => const AboutPage()),
            GoRoute(path: 'licenses', builder: (_, _) => const LicensesPage()),
            for (final kind in ['privacy', 'terms'])
              GoRoute(
                path: kind,
                builder: (_, _) => InformationPage(kind: kind),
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

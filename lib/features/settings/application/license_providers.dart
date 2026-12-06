import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_license.dart';

final appLicenseReaderProvider = Provider<AppLicenseReader>(
  (ref) => throw StateError('An app license reader must be injected.'),
);
final appLicensesProvider = FutureProvider.autoDispose<List<AppLicense>>(
  (ref) => ref.watch(appLicenseReaderProvider).read(),
  retry: (_, _) => null,
);

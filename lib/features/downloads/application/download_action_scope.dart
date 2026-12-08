import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import 'download_controller.dart';

/// Public lifecycle identities only; no account records or platform storage.
final downloadActionScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(downloadManagerProvider),
  ),
);

final downloadDisplayClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

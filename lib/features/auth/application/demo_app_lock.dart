import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';
import 'auth_providers.dart';

typedef DemoLockSettings = ({bool enabled, bool biometric});
final demoAppLockProvider = NotifierProvider<DemoAppLock, DemoLockSettings>(
  DemoAppLock.new,
);

/// A manual walkthrough. No platform authentication or persistent lock state.
class DemoAppLock extends Notifier<DemoLockSettings> {
  @override
  DemoLockSettings build() {
    ref.watch(demoInteractionsProvider);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    return (enabled: false, biometric: false);
  }

  void setEnabled(bool value) {
    if (ref.read(demoInteractionsProvider)) {
      state = (enabled: value, biometric: value && state.biometric);
    }
  }

  void setBiometric(bool value) {
    if (ref.read(demoInteractionsProvider) && state.enabled) {
      state = (enabled: true, biometric: value);
    }
  }
}

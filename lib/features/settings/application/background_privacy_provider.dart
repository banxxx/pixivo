import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/background_privacy.dart';
import 'app_preferences_provider.dart';

final backgroundPrivacyAdapterProvider = Provider<BackgroundPrivacyAdapter>(
  (ref) => MemoryBackgroundPrivacy(),
);

/// True means the native policy failed to apply; the Flutter cover remains.
final backgroundPrivacyProvider =
    NotifierProvider<BackgroundPrivacyController, bool>(
      BackgroundPrivacyController.new,
    );

class BackgroundPrivacyController extends Notifier<bool> {
  Future<void> _tail = Future.value();
  int _revision = 0;
  @override
  bool build() {
    ref.watch(backgroundPrivacyAdapterProvider);
    ref.listen(
      appPreferencesProvider.select((s) => s.value.backgroundPrivacy),
      (_, _) => retry(),
    );
    ref.onDispose(() => _revision++);
    scheduleMicrotask(retry);
    return false;
  }

  Future<void> retry() {
    if (!ref.mounted) return Future.value();
    final revision = ++_revision;
    final enabled = ref.read(appPreferencesProvider).value.backgroundPrivacy;
    final adapter = ref.read(backgroundPrivacyAdapterProvider);
    _tail = _tail.then((_) async {
      if (!ref.mounted || revision != _revision) return;
      try {
        await adapter.setEnabled(enabled);
        if (ref.mounted && revision == _revision) state = false;
      } catch (_) {
        if (ref.mounted && revision == _revision) state = true;
      }
    });
    return _tail;
  }
}
